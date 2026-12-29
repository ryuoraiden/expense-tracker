/// One income or expense.
///
/// Amounts are whole paise (100 paise = 1 rupee). Decimal numbers such as 0.1
/// can't be stored exactly, so adding many of them slowly drifts off.
class Transaction {
  const Transaction({
    required this.id,
    required this.isIncome,
    required this.amount,
    required this.date,
    required this.description,
    required this.paymentMethod,
    required this.category,
    this.sms,
  });

  final String id;
  final bool isIncome;
  final int amount;
  final DateTime date;
  final String description;
  final String paymentMethod;
  final String category;

  /// The bank message this came from, or null if it was typed in.
  final String? sms;

  Transaction.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      isIncome = json['isIncome'],
      amount = json['amount'],
      date = DateTime.parse(json['date']),
      description = json['description'],
      paymentMethod = json['paymentMethod'],
      category = json['category'],
      sms = json['sms'];

  Map<String, dynamic> toJson() => {
    'id': id,
    'isIncome': isIncome,
    'amount': amount,
    'date': date.toIso8601String(),
    'description': description,
    'paymentMethod': paymentMethod,
    'category': category,
    'sms': sms,
  };
}

/// Money lent to a friend, or borrowed from one.
class Loan {
  const Loan({
    required this.id,
    required this.isLent,
    required this.person,
    required this.amount,
    required this.date,
    required this.isRepaid,
  });

  final String id;
  final bool isLent;
  final String person;
  final int amount;
  final DateTime date;
  final bool isRepaid;

  Loan withRepaid(bool repaid) => Loan(
    id: id,
    isLent: isLent,
    person: person,
    amount: amount,
    date: date,
    isRepaid: repaid,
  );

  Loan.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      isLent = json['isLent'],
      person = json['person'],
      amount = json['amount'],
      date = DateTime.parse(json['date']),
      isRepaid = json['isRepaid'];

  Map<String, dynamic> toJson() => {
    'id': id,
    'isLent': isLent,
    'person': person,
    'amount': amount,
    'date': date.toIso8601String(),
    'isRepaid': isRepaid,
  };
}

/// A new id. The clock never gives the same microsecond twice in practice.
String newId() => DateTime.now().microsecondsSinceEpoch.toString();
