import 'package:flutter/material.dart';

import '../models.dart';
import '../money.dart';
import '../store.dart';
import '../widgets.dart';

/// Adds a loan, or edits [existing].
class LoanForm extends StatefulWidget {
  const LoanForm(this.store, {this.existing, super.key});

  final Store store;
  final Loan? existing;

  @override
  State<LoanForm> createState() => _LoanFormState();
}

class _LoanFormState extends State<LoanForm> {
  final _form = GlobalKey<FormState>();
  late final _person = TextEditingController(text: existing?.person);
  late final _amount = TextEditingController(
    text: existing == null ? '' : moneyForInput(existing!.amount),
  );
  late bool _isLent = existing?.isLent ?? true;
  late DateTime _date = existing?.date ?? DateTime.now();
  late bool _isRepaid = existing?.isRepaid ?? false;

  Loan? get existing => widget.existing;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    widget.store.saveLoan(
      Loan(
        id: existing?.id ?? newId(),
        isLent: _isLent,
        person: _person.text.trim(),
        amount: parseMoney(_amount.text)!,
        date: _date,
        isRepaid: _isRepaid,
      ),
    );
    Navigator.pop(context);
  }

  void _delete() {
    final loan = existing!;
    widget.store.deleteLoan(loan);
    showUndo(context, 'Loan deleted', () => widget.store.saveLoan(loan));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(existing == null ? 'Add loan' : 'Edit loan'),
      actions: [
        if (existing != null)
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
              SegmentedButton(
                segments: const [
                  ButtonSegment(value: true, label: Text('I lent')),
                  ButtonSegment(value: false, label: Text('I borrowed')),
                ],
                selected: {_isLent},
                onSelectionChanged: (choice) =>
                    setState(() => _isLent = choice.first),
              ),
              TextFormField(
                controller: _person,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: "Friend's name",
                  counterText: '',
                ),
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? 'Enter a name' : null,
              ),
              AmountField(_amount),
              DateField(
                date: _date,
                onChanged: (date) => setState(() => _date = date),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repaid'),
                value: _isRepaid,
                onChanged: (repaid) => setState(() => _isRepaid = repaid),
              ),
              FilledButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    ),
  );
}
