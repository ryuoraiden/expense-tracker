import 'package:flutter/material.dart';

import '../money.dart';
import '../stats.dart';
import '../store.dart';
import '../widgets.dart';
import 'bank_messages.dart';
import 'history.dart';

class Dashboard extends StatelessWidget {
  const Dashboard(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final all = store.transactions;
    final waiting = store.pending.length;
    return ListView(
      // Leaves room so the Add button never covers the last row.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        _Totals(store),
        if (waiting > 0) ...[
          const SizedBox(height: 12),
          Card.outlined(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.mark_chat_unread_outlined),
              title: Text(
                '$waiting bank ${waiting == 1 ? 'message' : 'messages'} to check',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openScreen(context, BankMessages(store)),
            ),
          ),
        ],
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

class _Totals extends StatelessWidget {
  const _Totals(this.store);

  final Store store;

  @override
  Widget build(BuildContext context) {
    final all = store.transactions;
    final now = DateTime.now();
    final thisMonth = between(
      all,
      DateTime(now.year, now.month),
      DateTime(now.year, now.month + 1),
    );
    final balance = totalOf(all, income: true) - totalOf(all, income: false);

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
                  child: amount(
                    'Income this month',
                    totalOf(thisMonth, income: true),
                    text.titleLarge,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: amount(
                    'Spent this month',
                    totalOf(thisMonth, income: false),
                    text.titleLarge,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
