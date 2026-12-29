import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const paymentMethods = ['UPI', 'Cash', 'Card', 'Bank transfer'];
const _expenseCategories = [
  'Food',
  'Travel',
  'Shopping',
  'Entertainment',
  'Bills',
  'Other',
];
const _incomeCategories = ['Allowance', 'Salary', 'Refund', 'Other'];

/// All the app's data. Screens read from it and call its methods to change it.
/// Every change is saved to the phone, and the screens redraw.
class Store extends ChangeNotifier {
  static const _key = 'data';

  late final SharedPreferences _prefs;

  /// Newest first.
  List<Transaction> transactions = [];

  /// Found in bank messages, waiting for the user to check them.
  List<Transaction> pending = [];

  /// Unpaid first, then newest first.
  List<Loan> loans = [];

  /// The most the user wants to spend in a month, or null if there is no limit.
  int? budget;

  /// When the newest bank message seen so far arrived.
  DateTime? lastSms;

  /// Whether the user lets the app read SMS. Android remembers this, so it isn't saved.
  bool smsAllowed = false;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final text = _prefs.getString(_key);
    if (text != null) _read(text);
  }

  /// Everything as text. This is what gets saved, and what goes in a backup.
  String toJson() => jsonEncode({
    'transactions': transactions,
    'pending': pending,
    'loans': loans,
    'budget': budget,
    'lastSms': lastSms?.toIso8601String(),
  });

  /// Replaces everything with what [toJson] made. If the text is anything else,
  /// this throws before changing any data.
  void _read(String text) {
    final data = jsonDecode(text);
    final newTransactions = [
      for (final t in data['transactions']) Transaction.fromJson(t),
    ];
    final newPending = [
      for (final t in data['pending']) Transaction.fromJson(t),
    ];
    final newLoans = [for (final l in data['loans']) Loan.fromJson(l)];
    final int? newBudget = data['budget'];
    final newLastSms = DateTime.tryParse(data['lastSms'] ?? '');

    transactions = newTransactions;
    pending = newPending;
    loans = newLoans;
    budget = newBudget;
    lastSms = newLastSms;
  }

  /// Replaces everything with a backup. Returns false, and changes nothing, if
  /// the text isn't one.
  bool restore(String backup) {
    try {
      _read(backup);
    } catch (_) {
      return false;
    }
    _changed();
    return true;
  }

  void _changed() {
    transactions.sort(_newestFirst);
    pending.sort(_newestFirst);
    loans.sort((a, b) {
      if (a.isRepaid != b.isRepaid) return a.isRepaid ? 1 : -1;
      return b.date.compareTo(a.date);
    });
    notifyListeners();
    _prefs.setString(_key, toJson());
  }

  static int _newestFirst(Transaction a, Transaction b) =>
      b.date.compareTo(a.date);

  /// Adds a transaction, or replaces the one with the same id. If it came from a
  /// bank message, it's no longer waiting to be checked.
  void saveTransaction(Transaction transaction) {
    transactions.removeWhere((t) => t.id == transaction.id);
    transactions.add(transaction);
    pending.removeWhere((t) => t.id == transaction.id);
    _changed();
  }

  void deleteTransaction(Transaction transaction) {
    transactions.removeWhere((t) => t.id == transaction.id);
    _changed();
  }

  /// Adds what was found in bank messages. Two scans can overlap, so anything
  /// that isn't newer than [lastSms] has been added already.
  void addFromSms(List<Transaction> found) {
    final seen = lastSms;
    final fresh = [
      for (final t in found)
        if (seen == null || t.date.isAfter(seen)) t,
    ];
    if (fresh.isEmpty) return;
    pending.addAll(fresh);
    lastSms = fresh.map((t) => t.date).reduce((a, b) => a.isAfter(b) ? a : b);
    _changed();
  }

  void ignorePending(Transaction transaction) {
    pending.removeWhere((t) => t.id == transaction.id);
    _changed();
  }

  void undoIgnore(Transaction transaction) {
    pending.add(transaction);
    _changed();
  }

  void setSmsAllowed(bool allowed) {
    smsAllowed = allowed;
    notifyListeners();
  }

  void setBudget(int? amount) {
    budget = amount;
    _changed();
  }

  void saveLoan(Loan loan) {
    loans.removeWhere((l) => l.id == loan.id);
    loans.add(loan);
    _changed();
  }

  void deleteLoan(Loan loan) {
    loans.removeWhere((l) => l.id == loan.id);
    _changed();
  }

  /// The built-in categories plus any the user has made. A custom category isn't
  /// stored separately: it exists as long as a transaction uses it.
  List<String> categories({required bool income}) => {
    ...income ? _incomeCategories : _expenseCategories,
    for (final t in transactions)
      if (t.isIncome == income) t.category,
  }.toList();
}
