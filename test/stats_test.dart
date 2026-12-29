import 'package:expense_tracker/stats.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('adds up income and spending separately', () {
    final list = [
      make(isIncome: true, amount: 500),
      make(amount: 200),
      make(amount: 50),
    ];
    expect(totalOf(list, income: true), 500);
    expect(totalOf(list, income: false), 250);
  });

  test('a period includes its start and leaves out its end', () {
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2027, 1, 1);
    final list = [
      make(id: 'before', date: DateTime(2026, 11, 30, 23, 59)),
      make(id: 'start', date: start),
      make(id: 'last', date: DateTime(2026, 12, 31, 23, 59)),
      make(id: 'end', date: end),
    ];
    expect(between(list, start, end).map((t) => t.id), ['start', 'last']);
  });

  test('days cross into the month before', () {
    expect(periodEdges(Range.day, DateTime(2026, 3, 1, 15), count: 2), [
      DateTime(2026, 2, 28),
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 2),
    ]);
  });

  test('weeks start on Monday, including when today is Sunday', () {
    // 27 December 2026 is a Sunday.
    expect(periodEdges(Range.week, DateTime(2026, 12, 27), count: 1), [
      DateTime(2026, 12, 21),
      DateTime(2026, 12, 28),
    ]);
    expect(
      periodEdges(Range.week, DateTime(2026, 12, 28), count: 1).first,
      DateTime(2026, 12, 28),
    );
  });

  test('months cross into the year before', () {
    expect(periodEdges(Range.month, DateTime(2026, 1, 31), count: 2), [
      DateTime(2025, 12),
      DateTime(2026, 1),
      DateTime(2026, 2),
    ]);
  });

  test('the budget warning starts at 80% and turns to over past 100%', () {
    BudgetState at(int spent) => budgetState(spent: spent, budget: 1000);
    expect(at(0), BudgetState.fine);
    expect(at(799), BudgetState.fine);
    expect(at(800), BudgetState.close);
    expect(at(1000), BudgetState.close);
    expect(at(1001), BudgetState.over);
  });

  test('groups spending by category, biggest first, without income', () {
    final result = spendingByCategory([
      make(category: 'Food', amount: 100),
      make(category: 'Travel', amount: 250),
      make(category: 'Food', amount: 50),
      make(category: 'Salary', amount: 9999, isIncome: true),
    ]);
    expect(result.map((e) => '${e.key} ${e.value}'), [
      'Travel 250',
      'Food 150',
    ]);
  });
}
