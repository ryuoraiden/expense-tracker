import 'package:flutter/material.dart';

import '../money.dart';
import '../store.dart';
import '../widgets.dart';
import 'loan_form.dart';

/// Money lent to friends and borrowed from them. This is kept apart from the
/// balance, because it isn't income or spending.
class Loans extends StatelessWidget {
  const Loans(this.store, {super.key});

  final Store store;

  int _unpaid({required bool lent}) => store.loans
      .where((l) => l.isLent == lent && !l.isRepaid)
      .fold(0, (sum, l) => sum + l.amount);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget total(String label, int amount) => Expanded(
      child: Card.filled(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(formatMoney(amount), style: text.titleLarge),
              ),
            ],
          ),
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          spacing: 12,
          children: [
            total('Friends owe you', _unpaid(lent: true)),
            total('You owe friends', _unpaid(lent: false)),
          ],
        ),
        const SizedBox(height: 16),
        if (store.loans.isEmpty)
          const EmptyMessage(
            Icons.people_outline,
            'Nothing here yet. Add money you lent or borrowed, and tick it off '
            'when it is paid back.',
          ),
        for (final loan in store.loans)
          ListTile(
            contentPadding: const EdgeInsets.only(right: 8),
            leading: Checkbox(
              semanticLabel: 'Repaid',
              value: loan.isRepaid,
              onChanged: (repaid) => store.saveLoan(loan.withRepaid(repaid!)),
            ),
            title: Text(
              loan.person,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${loan.isLent ? 'You lent' : 'You borrowed'} · '
              '${formatDate(loan.date)}'
              '${loan.isRepaid ? ' · Repaid' : ''}',
            ),
            trailing: Text(formatMoney(loan.amount), style: text.titleMedium),
            onTap: () => openScreen(context, LoanForm(store, existing: loan)),
          ),
      ],
    );
  }
}
