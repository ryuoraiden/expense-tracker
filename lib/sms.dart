import 'package:flutter/services.dart';

import 'models.dart';
import 'money.dart';
import 'store.dart';

// ---- Reading messages. Flutter can't read SMS by itself, so these calls go to
// ---- MainActivity.kt, which asks Android.

const _channel = MethodChannel('expense_tracker/sms');

/// Asks for permission to read SMS. Returns whether the user allowed it.
Future<bool> askSmsPermission() async =>
    await _channel.invokeMethod<bool>('askPermission') ?? false;

/// Runs [callback] whenever a message arrives while the app is open.
void onNewSms(void Function() callback) =>
    _channel.setMethodCallHandler((call) async => callback());

/// Looks for bank messages that arrived since the last scan. The first scan goes
/// back to the start of this month.
Future<void> scanMessages(Store store) async {
  final allowed = await _channel.invokeMethod<bool>('hasPermission') ?? false;
  store.setSmsAllowed(allowed);
  if (!allowed) return;

  final now = DateTime.now();
  final since = store.lastSms ?? DateTime(now.year, now.month);
  final messages = await _channel.invokeListMethod<Map>('read', {
    'since': since.millisecondsSinceEpoch,
  });

  final found = <Transaction>[];
  for (final message in messages ?? []) {
    final date = DateTime.fromMillisecondsSinceEpoch(message['date']);
    final transaction = parseSms(message['body'], date);
    if (transaction != null) found.add(transaction);
  }
  store.addFromSms(found);
}

// ---- Understanding messages.

RegExp _pattern(String source) => RegExp(source, caseSensitive: false);

/// "Not you? Call 1800..." and similar, which would only confuse the rest.
final _warning = _pattern(r'\b(?:if )?not (?:done by )?(?:you|u)\b');

/// Messages that mention money without any having moved yet.
final _notAPayment = _pattern(
  r'\b(?:otp|due|request(?:ed)?|declined|failed|will be)\b',
);

final _mentionsBank = _pattern(
  r'\b(?:a/c|ac|acct?|account|card|upi|bank|wallet)\b',
);

/// "Rs.250", "INR 1,250.00", "₹99", or the SBI style "debited by 40.0".
final _amount = _pattern(
  r'(?:(?:\b(?:rs|inr)\.?|₹)\s*|\b(?:debited|credited) (?:by|for|with) )'
  r'(\d[\d,]*(?:\.\d{1,2})?)',
);

/// Group 1 is money out, group 2 is money in.
final _direction = _pattern(
  r'\b(?:(debited|spent|paid|sent|withdrawn)'
  r'|(credited|received|deposited|refunded))\b',
);

/// The name after a word like "to": everything until a word like "on" or "ref".
RegExp _nameAfter(String words) => _pattern(
  '(?:$words)'
  r"\s+(?:vpa\s+)?([a-z][\w .&@'*/-]*?)"
  r'(?=\s+(?:on|ref\w*|upi|via|avl|for|in|credited)\b|[;,(\n]|\.(?:\s|$)|\s*$)',
);
final _paidTo = _nameAfter(r'\b(?:to|at)|;');
final _receivedFrom = _nameAfter(r'\bfrom');

/// Turns a bank message into a transaction for the user to check, or returns
/// null if it doesn't look like one.
Transaction? parseSms(String body, DateTime date) {
  final text = body.split(_warning).first;
  if (_notAPayment.hasMatch(text) || !_mentionsBank.hasMatch(text)) return null;

  final amountText = _amount.firstMatch(text)?.group(1);
  final amount = amountText == null ? null : parseMoney(amountText);
  // Some banks write "A/c 1 debited; SHOP credited", so the first word decides.
  final direction = _direction.firstMatch(text);
  if (amount == null || direction == null) return null;

  final isIncome = direction.group(2) != null;
  final name = (isIncome ? _receivedFrom : _paidTo).firstMatch(text)?.group(1);
  final lower = text.toLowerCase();

  return Transaction(
    id: 'sms-${date.millisecondsSinceEpoch}',
    isIncome: isIncome,
    amount: amount,
    date: date,
    description: name?.trim() ?? 'Bank transaction',
    paymentMethod: lower.contains('upi') || lower.contains('vpa')
        ? 'UPI'
        : lower.contains('card')
        ? 'Card'
        : 'Bank transfer',
    category: 'Other',
    sms: body,
  );
}
