import 'package:flutter/material.dart';

import '../money.dart';
import '../store.dart';
import '../widgets.dart';

/// Sets, changes or removes the monthly budget.
class BudgetDialog extends StatefulWidget {
  const BudgetDialog(this.store, {super.key});

  final Store store;

  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: _current == null ? '' : moneyForInput(_current!),
  );

  int? get _current => widget.store.budget;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _set(int? budget) {
    widget.store.setBudget(budget);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Monthly budget'),
    content: Form(key: _form, child: AmountField(_amount, autofocus: true)),
    actions: [
      if (_current != null)
        TextButton(onPressed: () => _set(null), child: const Text('Remove')),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) _set(parseMoney(_amount.text));
        },
        child: const Text('Save'),
      ),
    ],
  );
}
