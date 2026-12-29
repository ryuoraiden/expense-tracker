import 'package:expense_tracker/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows rupees with Indian commas, and paise only when needed', () {
    expect(formatMoney(0), '₹0');
    expect(formatMoney(12345600), '₹1,23,456');
    expect(formatMoney(9950), '₹99.50');
    expect(formatMoney(-50000), '-₹500');
  });

  test('reads typed amounts as paise', () {
    expect(parseMoney('250'), 25000);
    expect(parseMoney(' 1,234.5 '), 123450);
    expect(parseMoney('0.07'), 7);
  });

  test('rejects text that is not an amount above zero', () {
    for (final text in ['', '0', '0.00', 'abc', '-5', '1.234', '5.', '1e5']) {
      expect(parseMoney(text), isNull, reason: text);
    }
  });

  test('an amount survives a trip through the text box', () {
    for (final paise in [1, 50, 9950, 25000, 12345678999]) {
      expect(parseMoney(moneyForInput(paise)), paise);
    }
  });
}
