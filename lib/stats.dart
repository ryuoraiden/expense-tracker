import 'models.dart';

enum Range { day, week, month }

int totalOf(Iterable<Transaction> list, {required bool income}) =>
    list.where((t) => t.isIncome == income).fold(0, (sum, t) => sum + t.amount);

/// Transactions from [start] up to, but not including, [end].
List<Transaction> between(
  Iterable<Transaction> list,
  DateTime start,
  DateTime end,
) =>
    list.where((t) => !t.date.isBefore(start) && t.date.isBefore(end)).toList();

/// The dates that separate the last [count] days, weeks or months, oldest first.
///
/// There is one more date than there are periods: period i runs from edges[i] to
/// edges[i + 1]. DateTime handles overflow, so day 0 is the last day of the
/// month before, and month 0 is December of the year before.
List<DateTime> periodEdges(Range range, DateTime now, {int count = 7}) => [
  for (var ago = count - 1; ago >= -1; ago--)
    switch (range) {
      Range.day => DateTime(now.year, now.month, now.day - ago),
      // weekday is 1 on Monday, so this goes back to the Monday of that week.
      Range.week => DateTime(
        now.year,
        now.month,
        now.day - (now.weekday - 1) - 7 * ago,
      ),
      Range.month => DateTime(now.year, now.month - ago),
    },
];

/// How much was spent in each category, biggest first. Income is left out.
List<MapEntry<String, int>> spendingByCategory(Iterable<Transaction> list) {
  final totals = <String, int>{};
  for (final t in list.where((t) => !t.isIncome)) {
    totals[t.category] = (totals[t.category] ?? 0) + t.amount;
  }
  return totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

enum BudgetState { fine, close, over }

/// "Close" starts at 80% of the budget, which leaves some time to slow down.
BudgetState budgetState({required int spent, required int budget}) {
  if (spent > budget) return BudgetState.over;
  if (spent * 100 >= budget * 80) return BudgetState.close;
  return BudgetState.fine;
}
