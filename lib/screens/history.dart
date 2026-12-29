import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

enum _Show { all, income, expenses }

/// Every transaction, with search and a filter.
class History extends StatefulWidget {
  const History(this.store, {super.key});

  final Store store;

  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  String _search = '';
  _Show _show = _Show.all;

  bool _matches(Transaction t) {
    if (_show == _Show.income && !t.isIncome) return false;
    if (_show == _Show.expenses && t.isIncome) return false;
    return '${t.description} ${t.category} ${t.paymentMethod}'
        .toLowerCase()
        .contains(_search.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('All transactions')),
    body: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final found = widget.store.transactions.where(_matches).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Search',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (text) => setState(() => _search = text),
              ),
            ),
            SegmentedButton(
              segments: const [
                ButtonSegment(value: _Show.all, label: Text('All')),
                ButtonSegment(value: _Show.income, label: Text('Income')),
                ButtonSegment(value: _Show.expenses, label: Text('Expenses')),
              ],
              selected: {_show},
              onSelectionChanged: (choice) =>
                  setState(() => _show = choice.first),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: found.isEmpty
                  ? const EmptyMessage(
                      Icons.search_off,
                      'No transactions match.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: found.length,
                      itemBuilder: (context, i) =>
                          TransactionTile(widget.store, found[i]),
                    ),
            ),
          ],
        );
      },
    ),
  );
}
