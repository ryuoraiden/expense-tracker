import 'package:expense_tracker/sms.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final date = DateTime(2026, 12, 29, 13, 5);

  // These copy the layout of common bank messages, with made-up details.
  final payments = {
    'Dear UPI user A/C X1234 debited by 40.0 on date 29Dec26 trf to CAMPUS CANTEEN Refno 634512345678. If not u? call 1800111109. -SBI':
        (false, 4000, 'CAMPUS CANTEEN', 'UPI'),
    'Sent Rs.250.00\nFrom HDFC Bank A/C *1234\nTo ZOMATO\nOn 29/12/26\nRef 634512345678\nNot You?\nCall 18002586161/SMS BLOCK UPI to 7308080808':
        (false, 25000, 'ZOMATO', 'Bank transfer'),
    'ICICI Bank Acct XX123 debited for Rs 1,250.50 on 29-Dec-26; SWIGGY credited. UPI:634512345678. Call 18002662 for dispute.':
        (false, 125050, 'SWIGGY', 'UPI'),
    'Rs.499 spent on HDFC Bank Card x1234 at AMAZON on 2026-12-29:13:05:10. Not you? Call 18002586161':
        (false, 49900, 'AMAZON', 'Card'),
    'Rs.500.00 withdrawn from A/c XX1234 at ATM on 29-12-26. Avl bal Rs.9,500.00':
        (false, 50000, 'ATM', 'Bank transfer'),
    'Your a/c no. XX1234 is credited by Rs.2000.00 on 29-12-26 from RAHUL K (UPI Ref no 634512345678).':
        (true, 200000, 'RAHUL K', 'UPI'),
    'INR 15,000.00 credited to your account XX1234 on 29-12-26. Avl bal INR 24,500.00':
        (true, 1500000, 'Bank transaction', 'Bank transfer'),
  };

  payments.forEach((body, expected) {
    test('understands "${body.split('\n').first}"', () {
      final t = parseSms(body, date)!;
      expect((t.isIncome, t.amount, t.description, t.paymentMethod), expected);
      expect(t.date, date);
      expect(t.sms, body);
    });
  });

  test('ignores messages where no money has moved', () {
    for (final body in [
      '123456 is your OTP to pay Rs.500 using your card. Do not share it.',
      'Rs.899 will be debited from your a/c XX1234 on 01-01-27 for NETFLIX.',
      'Your card bill of Rs.2,300 is due on 05-01-27. Ignore if paid.',
      'RAHUL has requested Rs.200 from you on UPI.',
      'Payment of Rs.150 from A/c XX1234 declined due to low balance.',
      'I paid Rs 300 for the movie, send me your share',
      'Your account XX1234 statement for December is ready.',
      'Lunch at 1?',
      '',
    ]) {
      expect(parseSms(body, date), isNull, reason: body);
    }
  });
}
