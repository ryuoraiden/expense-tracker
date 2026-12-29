import 'package:intl/intl.dart';

/// 12345600 paise -> "₹1,23,456". Paise are shown only when there are some.
String formatMoney(int paise) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: paise % 100 == 0 ? 0 : 2,
).format(paise / 100);

/// "1,234.5" -> 123450 paise. Returns null if the text isn't an amount above zero.
int? parseMoney(String text) {
  final clean = text.replaceAll(',', '').trim();
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(clean);
  if (match == null) return null;
  final rupees = int.parse(match.group(1)!);
  final paise = int.parse((match.group(2) ?? '').padRight(2, '0'));
  final total = rupees * 100 + paise;
  return total == 0 ? null : total;
}

/// The amount as it should appear in a text box: 25000 -> "250", 9950 -> "99.50".
String moneyForInput(int paise) =>
    (paise / 100).toStringAsFixed(paise % 100 == 0 ? 0 : 2);
