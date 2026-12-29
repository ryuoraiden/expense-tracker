import 'package:expense_tracker/models.dart';

/// A transaction with only the parts a test cares about filled in.
Transaction make({
  String id = '1',
  bool isIncome = false,
  int amount = 10000,
  DateTime? date,
  String category = 'Food',
}) => Transaction(
  id: id,
  isIncome: isIncome,
  amount: amount,
  date: date ?? DateTime(2026, 12, 29),
  description: 'Lunch',
  paymentMethod: 'UPI',
  category: category,
);
