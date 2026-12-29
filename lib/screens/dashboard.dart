import 'dart:math';

import 'package:flutter/material.dart';

import '../money.dart';
import '../stats.dart';
import '../store.dart';
import '../widgets.dart';
import 'bank_messages.dart';
import 'budget_dialog.dart';
import 'history.dart';

class Dashboard extends StatelessWidget {
  const Dashboard(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final all = store.transactions;
    final waiting = store.pending.length;
    final now = DateTime.now();
    final thisMonth = between(
      all,
      DateTime(now.year, now.month),
      DateTime(now.year, now.month + 1),
    );
    final spent = totalOf(thisMonth, income: false);
    return ListView(
      // Leaves room so the Add button never covers the last row.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        _Totals(
          balance: totalOf(all, income: true) - totalOf(all, income: false),
          income: totalOf(thisMonth, income: true),
          spent: spent,
        ),
        _Budget(store, spent),
        if (waiting > 0)
          _TapCard(
            icon: const Icon(Icons.mark_chat_unread_outlined),
            title:
                '$waiting bank ${waiting == 1 ? 'message' : 'messages'} to check',
            onTap: () => openScreen(context, BankMessages(store)),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent', style: Theme.of(context).textTheme.titleMedium),
            if (all.isNotEmpty)
              TextButton(
                onPressed: () => openScreen(context, History(store)),
                child: const Text('See all'),
              ),
          ],
        ),
        if (all.isEmpty)
          const EmptyMessage(
            Icons.receipt_long,
            'No transactions yet. Add one below, or tap the message icon at the '
            'top to find them in your bank messages.',
          ),
        for (final t in all.take(5)) TransactionTile(store, t),
      ],
    );
  }
}

/// How this month compares to the budget. Tapping it sets or changes the budget.
class _Budget extends StatelessWidget {
  const _Budget(this.store, this.spent);

  final Store store;
  final int spent;

  @override
  Widget build(BuildContext context) {
    void edit() =>
        showDialog<void>(context: context, builder: (_) => BudgetDialog(store));

    final budget = store.budget;
    if (budget == null) {
      return _TapCard(
        icon: const Icon(Icons.speed),
        title: 'Set a monthly budget',
        onTap: edit,
      );
    }

    final state = budgetState(spent: spent, budget: budget);
    final red = Theme.of(context).colorScheme.error;
    final color = state == BudgetState.over ? red : null;
    final left = formatMoney((budget - spent).abs());
    return _TapCard(
      icon: Icon(
        state == BudgetState.fine ? Icons.speed : Icons.warning_amber,
        color: color,
      ),
      title: switch (state) {
        BudgetState.fine => '$left left this month',
        BudgetState.close => 'Only $left left this month',
        BudgetState.over => '$left over budget',
      },
      details: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text('${formatMoney(spent)} of ${formatMoney(budget)} spent'),
          LinearProgressIndicator(
            value: min(1, spent / budget),
            color: color,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
          ),
        ],
      ),
      onTap: edit,
    );
  }
}

class _TapCard extends StatelessWidget {
  const _TapCard({
    required this.icon,
    required this.title,
    required this.onTap,
    this.details,
  });

  final Widget icon;
  final String title;
  final Widget? details;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: const EdgeInsets.only(top: 12),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: icon,
      title: Text(title),
      subtitle: details,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class _Totals extends StatelessWidget {
  const _Totals({
    required this.balance,
    required this.income,
    required this.spent,
  });

  final int balance;
  final int income;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onPrimaryContainer;
    final text = Theme.of(
      context,
    ).textTheme.apply(bodyColor: color, displayColor: color);

    Widget amount(String label, int paise, TextStyle? style) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodyMedium),
        // Shrinks very large amounts instead of cutting them off.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(formatMoney(paise), style: style),
        ),
      ],
    );

    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            amount('Total balance', balance, text.displaySmall),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: amount('Income this month', income, text.titleLarge),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: amount('Spent this month', spent, text.titleLarge),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
