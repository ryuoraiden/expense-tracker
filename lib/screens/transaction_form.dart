import 'package:flutter/material.dart';

import '../models.dart';
import '../money.dart';
import '../store.dart';
import '../widgets.dart';

/// Adds a transaction, or edits [existing]. A transaction found in a bank message
/// also comes through here, so nothing is saved until the user has checked it.
class TransactionForm extends StatefulWidget {
  const TransactionForm(this.store, {this.existing, super.key});

  final Store store;
  final Transaction? existing;

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: existing == null ? '' : moneyForInput(existing!.amount),
  );
  late final _description = TextEditingController(text: existing?.description);
  late bool _isIncome = existing?.isIncome ?? false;
  late DateTime _date = existing?.date ?? DateTime.now();
  late String _method = existing?.paymentMethod ?? paymentMethods.first;
  late String _category = existing?.category ?? 'Other';

  Transaction? get existing => widget.existing;

  List<String> get _categories => widget.store.categories(income: _isIncome);

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  void _setIncome(bool isIncome) => setState(() {
    _isIncome = isIncome;
    if (!_categories.contains(_category)) _category = 'Other';
  });

  Future<void> _addCategory() async {
    var typed = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New category'),
        content: TextField(
          autofocus: true,
          maxLength: 20,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Name'),
          onChanged: (text) => typed = text,
          onSubmitted: (text) => Navigator.pop(context, text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, typed),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final clean = name?.trim() ?? '';
    if (clean.isEmpty || !mounted) return;
    // Typing "food" picks the existing "Food" instead of making a second one.
    setState(
      () => _category = _categories.firstWhere(
        (c) => c.toLowerCase() == clean.toLowerCase(),
        orElse: () => clean,
      ),
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final description = _description.text.trim();
    widget.store.saveTransaction(
      Transaction(
        id: existing?.id ?? newId(),
        isIncome: _isIncome,
        amount: parseMoney(_amount.text)!,
        date: _date,
        description: description.isEmpty ? _category : description,
        paymentMethod: _method,
        category: _category,
        sms: existing?.sms,
      ),
    );
    Navigator.pop(context);
  }

  void _delete() {
    final transaction = existing!;
    widget.store.deleteTransaction(transaction);
    showUndo(
      context,
      'Transaction deleted',
      () => widget.store.saveTransaction(transaction),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isWaiting = widget.store.pending.contains(existing);
    final sms = existing?.sms;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          existing == null
              ? 'Add transaction'
              : isWaiting
              ? 'Check transaction'
              : 'Edit transaction',
        ),
        actions: [
          if (existing != null && !isWaiting)
            IconButton(
              tooltip: 'Delete',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (sms != null)
                  Text(
                    'From this message: $sms',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                SegmentedButton(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Expense')),
                    ButtonSegment(value: true, label: Text('Income')),
                  ],
                  selected: {_isIncome},
                  onSelectionChanged: (choice) => _setIncome(choice.first),
                ),
                AmountField(_amount),
                TextFormField(
                  controller: _description,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    counterText: '',
                  ),
                ),
                DateField(
                  date: _date,
                  onChanged: (date) => setState(() => _date = date),
                ),
                _Choices(
                  label: 'Payment method',
                  options: paymentMethods,
                  selected: _method,
                  onSelected: (method) => setState(() => _method = method),
                ),
                _Choices(
                  label: 'Category',
                  // A category that was just made isn't in the store yet.
                  options: {..._categories, _category}.toList(),
                  selected: _category,
                  onSelected: (category) =>
                      setState(() => _category = category),
                  onAdd: _addCategory,
                ),
                FilledButton(onPressed: _save, child: const Text('Save')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A label and a row of options, of which one is picked.
class _Choices extends StatelessWidget {
  const _Choices({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.onAdd,
  });

  final String label;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          for (final option in options)
            ChoiceChip(
              label: Text(option),
              selected: option == selected,
              onSelected: (_) => onSelected(option),
            ),
          if (onAdd != null)
            ActionChip(
              avatar: const Icon(Icons.add),
              label: const Text('New'),
              onPressed: onAdd,
            ),
        ],
      ),
    ],
  );
}
