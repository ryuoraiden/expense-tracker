import 'package:flutter/material.dart';

import '../models.dart';
import '../money.dart';
import '../sms.dart';
import '../store.dart';
import '../widgets.dart';
import 'transaction_form.dart';

/// Transactions found in bank messages. Each one is added only if the user says so.
class BankMessages extends StatelessWidget {
  const BankMessages(this.store, {super.key});

  final Store store;

  Future<void> _allow(BuildContext context) async {
    if (await askSmsPermission()) {
      await scanMessages(store);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "SMS access is off. You can turn it on in your phone's settings, "
            'under Apps, Expense Tracker, Permissions.',
          ),
        ),
      );
    }
  }

  void _ignore(BuildContext context, Transaction transaction) {
    store.ignorePending(transaction);
    showUndo(context, 'Message ignored', () => store.undoIgnore(transaction));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bank messages')),
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!store.smsAllowed) ...[
            const EmptyMessage(
              Icons.sms_outlined,
              'Expense Tracker can read your bank messages and suggest '
              'transactions. You check each one before it is added. Messages '
              'never leave your phone.',
            ),
            Center(
              child: FilledButton(
                onPressed: () => _allow(context),
                child: const Text('Allow SMS access'),
              ),
            ),
            const SizedBox(height: 24),
          ] else if (store.pending.isEmpty)
            const EmptyMessage(
              Icons.done_all,
              'Nothing to check. New bank messages will appear here.',
            ),
          for (final t in store.pending)
            _MessageCard(
              t,
              onIgnore: () => _ignore(context, t),
              onCheck: () =>
                  openScreen(context, TransactionForm(store, existing: t)),
            ),
        ],
      ),
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard(
    this.transaction, {
    required this.onIgnore,
    required this.onCheck,
  });

  final Transaction transaction;
  final VoidCallback onIgnore;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final text = Theme.of(context).textTheme;
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${formatMoney(t.amount)} ${t.isIncome ? 'received' : 'spent'}',
              style: text.titleMedium,
            ),
            Text('${t.description} · ${formatDate(t.date)}'),
            const SizedBox(height: 8),
            Text(t.sms ?? '', style: text.bodySmall),
            // Puts the buttons under each other if large text leaves no room.
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              children: [
                TextButton(onPressed: onIgnore, child: const Text('Ignore')),
                FilledButton.tonal(
                  onPressed: onCheck,
                  child: const Text('Check and add'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
