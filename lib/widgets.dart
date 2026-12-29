import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models.dart';
import 'money.dart';
import 'screens/transaction_form.dart';
import 'store.dart';

void openScreen(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

String formatDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

/// A short message at the bottom of the screen, with an Undo button.
void showUndo(BuildContext context, String message, VoidCallback undo) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(label: 'Undo', onPressed: undo),
        ),
      );

const _icons = {
  'Food': Icons.restaurant,
  'Travel': Icons.directions_bus,
  'Shopping': Icons.shopping_bag_outlined,
  'Entertainment': Icons.movie_outlined,
  'Bills': Icons.receipt_long,
  'Allowance': Icons.savings_outlined,
  'Salary': Icons.work_outline,
  'Refund': Icons.undo,
};

/// One transaction in a list. Tapping it opens the form to edit it.
class TransactionTile extends StatelessWidget {
  const TransactionTile(this.store, this.transaction, {super.key});

  final Store store;
  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurfaceVariant,
        child: Icon(_icons[t.category] ?? Icons.label_outline, size: 20),
      ),
      title: Text(t.description, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${t.category} · ${t.paymentMethod} · ${DateFormat('d MMM').format(t.date)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${t.isIncome ? '+' : '−'}${formatMoney(t.amount)}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: t.isIncome ? colors.primary : colors.onSurface,
        ),
      ),
      onTap: () =>
          openScreen(context, TransactionForm(store, existing: transaction)),
    );
  }
}

/// An icon and a sentence, for lists with nothing in them.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}

class AmountField extends StatelessWidget {
  const AmountField(this.controller, {this.autofocus = false, super.key});

  final TextEditingController controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    autofocus: autofocus,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
    validator: (text) => parseMoney(text ?? '') == null
        ? 'Enter an amount, like 250 or 99.50'
        : null,
  );
}

/// Shows a date. Tapping it opens the calendar.
class DateField extends StatelessWidget {
  const DateField({required this.date, required this.onChanged, super.key});

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    // The calendar only gives a day, so keep the time that was there before.
    if (picked != null) {
      onChanged(
        picked.copyWith(
          hour: date.hour,
          minute: date.minute,
          second: date.second,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _pick(context),
    child: InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Date',
        suffixIcon: Icon(Icons.calendar_today_outlined),
      ),
      child: Text(formatDate(date)),
    ),
  );
}
