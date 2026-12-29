import 'package:expense_tracker/models.dart';
import 'package:expense_tracker/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<Store> openStore() async {
  final store = Store();
  await store.load();
  return store;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('everything is still there after the app is closed', () async {
    final store = await openStore();
    store.saveTransaction(make(id: 'a', category: 'Gym', amount: 1234));
    store.addFromSms([make(id: 'b', date: DateTime(2026, 12, 28))]);
    store.saveLoan(
      Loan(
        id: 'c',
        isLent: true,
        person: 'Asha',
        amount: 500,
        date: DateTime(2026, 12, 1),
        isRepaid: false,
      ),
    );

    final reopened = await openStore();
    expect(
      reopened.transactions.single.toJson(),
      store.transactions.single.toJson(),
    );
    expect(reopened.pending.single.id, 'b');
    expect(reopened.loans.single.person, 'Asha');
    expect(reopened.lastSms, DateTime(2026, 12, 28));
  });

  test('a backup brings everything back, and can be undone', () async {
    final store = await openStore();
    store.saveTransaction(make(id: 'old', amount: 700));
    store.addFromSms([make(id: 'sms', date: DateTime(2026, 12, 28))]);
    store.setBudget(500000);
    final backup = store.toJson();

    store.deleteTransaction(store.transactions.single);
    store.saveTransaction(make(id: 'new'));
    store.setBudget(null);
    final before = store.toJson();

    expect(store.restore(backup), isTrue);
    expect(store.toJson(), backup);
    expect((await openStore()).toJson(), backup);
    expect(store.restore(before), isTrue);
    expect(store.toJson(), before);
  });

  test('a file that is not a backup changes nothing', () async {
    final store = await openStore();
    store.saveTransaction(make());
    store.setBudget(500000);
    final before = store.toJson();
    for (final text in [
      '',
      'hello',
      '5',
      '{}',
      '[]',
      '{"transactions": [], "pending": [], "loans": [{}]}',
      '{"transactions": [], "pending": [], "loans": [], "budget": "a"}',
      before.substring(0, before.length - 5),
    ]) {
      expect(store.restore(text), isFalse, reason: text);
      expect(store.toJson(), before, reason: text);
    }
  });

  test('data saved before budgets existed still opens', () async {
    SharedPreferences.setMockInitialValues({
      'data': '{"transactions":[],"pending":[],"loans":[],"lastSms":null}',
    });
    final store = await openStore();
    expect(store.budget, isNull);
  });

  test('saving with the same id edits instead of adding', () async {
    final store = await openStore();
    store.saveTransaction(make(amount: 100));
    store.saveTransaction(make(amount: 300));
    expect(store.transactions.single.amount, 300);
  });

  test('the newest transaction comes first', () async {
    final store = await openStore();
    store.saveTransaction(make(id: 'new', date: DateTime(2026, 12, 29)));
    store.saveTransaction(make(id: 'old', date: DateTime(2026, 12, 1)));
    expect(store.transactions.map((t) => t.id), ['new', 'old']);
  });

  test(
    'a message is suggested once, even after it is added or ignored',
    () async {
      final store = await openStore();
      final first = make(id: 'first', date: DateTime(2026, 12, 28));
      final second = make(id: 'second', date: DateTime(2026, 12, 29));
      store.addFromSms([first, second]);
      store.addFromSms([first, second]);
      expect(store.pending.length, 2);

      store.saveTransaction(first);
      store.ignorePending(second);
      store.addFromSms([first, second]);
      expect(store.pending, isEmpty);
      expect(store.transactions.single.id, 'first');
    },
  );

  test('a custom category is offered while something uses it', () async {
    final store = await openStore();
    final gym = make(category: 'Gym');
    store.saveTransaction(gym);
    expect(store.categories(income: false), contains('Gym'));
    expect(store.categories(income: true), isNot(contains('Gym')));
    store.deleteTransaction(gym);
    expect(store.categories(income: false), isNot(contains('Gym')));
  });

  test('repaid loans move to the bottom', () async {
    final store = await openStore();
    Loan loan(String id, int day) => Loan(
      id: id,
      isLent: true,
      person: id,
      amount: 100,
      date: DateTime(2026, 12, day),
      isRepaid: false,
    );
    store.saveLoan(loan('older', 1));
    store.saveLoan(loan('newer', 2));
    store.saveLoan(store.loans.first.withRepaid(true));
    expect(store.loans.map((l) => l.id), ['older', 'newer']);
  });
}
