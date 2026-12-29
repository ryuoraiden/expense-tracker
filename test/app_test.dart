import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Starts the app with a pretend phone that has [messages] in its inbox.
Future<Store> startApp(
  WidgetTester tester, {
  List<String> messages = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('expense_tracker/sms'),
    (call) async => switch (call.method) {
      'read' => [
        for (final body in messages)
          {'body': body, 'date': DateTime.now().millisecondsSinceEpoch},
      ],
      _ => messages.isNotEmpty,
    },
  );
  final store = Store();
  await store.load();
  await tester.pumpWidget(ExpenseApp(store));
  await tester.pumpAndSettle();
  return store;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('add, edit, delete and undo', (tester) async {
    final store = await startApp(tester);
    await tapText(tester, 'Add transaction');
    await tapText(tester, 'Save');
    expect(find.text('Enter an amount, like 250 or 99.50'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '250');
    await tester.enterText(find.byType(TextFormField).last, 'Bus ticket');
    await tapText(tester, 'Travel');
    await tapText(tester, 'Save');
    expect(find.text('Bus ticket'), findsOneWidget);
    expect(find.text('-₹250'), findsOneWidget);

    await tapText(tester, 'Bus ticket');
    await tester.enterText(find.byType(TextFormField).first, '300');
    await tapText(tester, 'Save');
    expect(store.transactions.single.amount, 30000);
    expect(store.transactions.single.category, 'Travel');

    await tapText(tester, 'Bus ticket');
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(store.transactions, isEmpty);
    await tapText(tester, 'Undo');
    expect(find.text('Bus ticket'), findsOneWidget);
  });

  testWidgets('a new category can be made, without duplicates', (tester) async {
    final store = await startApp(tester);
    await tapText(tester, 'Add transaction');
    await tester.enterText(find.byType(TextFormField).first, '99.50');
    await tapText(tester, 'New');
    await tester.enterText(find.byType(TextField).last, 'food');
    await tapText(tester, 'Add');
    expect(find.text('food'), findsNothing);
    await tapText(tester, 'New');
    await tester.enterText(find.byType(TextField).last, 'Gym');
    await tapText(tester, 'Add');
    await tapText(tester, 'Save');
    expect(store.transactions.single.category, 'Gym');
    expect(store.transactions.single.amount, 9950);
  });

  testWidgets('a bank message is added only after it is checked', (
    tester,
  ) async {
    final store = await startApp(
      tester,
      messages: ['Rs.499 spent on HDFC Bank Card x1234 at AMAZON on 29-12-26'],
    );
    expect(store.transactions, isEmpty);
    await tapText(tester, '1 bank message to check');
    await tapText(tester, 'Check and add');
    await tapText(tester, 'Shopping');
    await tapText(tester, 'Save');
    expect(store.pending, isEmpty);
    expect(store.transactions.single.description, 'AMAZON');
    expect(store.transactions.single.category, 'Shopping');
    expect(find.textContaining('Nothing to check'), findsOneWidget);
  });

  testWidgets('analysis shows the tapped period', (tester) async {
    final store = await startApp(tester);
    final now = DateTime.now();
    store.saveTransaction(make(id: 'now', amount: 20000, date: now));
    store.saveTransaction(
      make(
        id: 'before',
        amount: 70000,
        category: 'Bills',
        date: DateTime(now.year, now.month - 1, 10),
      ),
    );
    await tapText(tester, 'Analysis');
    expect(find.text('₹200 spent'), findsOneWidget);
    expect(find.text('₹200 · 100%'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('₹700')));
    await tester.pumpAndSettle();
    expect(find.text('₹700 spent'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    await tapText(tester, 'Daily');
    expect(find.text('₹200 spent'), findsOneWidget);
  });

  testWidgets('the budget can be set, warns, and can be removed', (
    tester,
  ) async {
    final store = await startApp(tester);
    store.saveTransaction(make(amount: 80000, date: DateTime.now()));
    await tester.pumpAndSettle();
    await tapText(tester, 'Set a monthly budget');
    await tapText(tester, 'Save');
    expect(find.text('Enter an amount, like 250 or 99.50'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '2000');
    await tapText(tester, 'Save');
    expect(find.text('₹1,200 left this month'), findsOneWidget);
    expect(find.text('₹800 of ₹2,000 spent'), findsOneWidget);

    store.saveTransaction(make(id: '2', amount: 100000, date: DateTime.now()));
    await tester.pumpAndSettle();
    expect(find.text('Only ₹200 left this month'), findsOneWidget);

    store.saveTransaction(make(id: '3', amount: 50000, date: DateTime.now()));
    await tester.pumpAndSettle();
    await tapText(tester, '₹300 over budget');
    await tapText(tester, 'Remove');
    expect(store.budget, isNull);
    expect(find.text('Set a monthly budget'), findsOneWidget);
  });

  testWidgets('restoring asks first', (tester) async {
    await startApp(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Restore a backup');
    expect(find.textContaining('replaces everything'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Restore a backup?'), findsNothing);
  });

  testWidgets('a loan can be added and ticked off', (tester) async {
    final store = await startApp(tester);
    await tapText(tester, 'Friends');
    await tapText(tester, 'Add loan');
    await tester.enterText(find.byType(TextFormField).first, 'Asha');
    await tester.enterText(find.byType(TextFormField).last, '500');
    await tapText(tester, 'Save');
    expect(find.text('₹500'), findsNWidgets(2)); // The total and the loan.
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(store.loans.single.isRepaid, isTrue);
    expect(find.textContaining('Repaid'), findsOneWidget);
  });
}
