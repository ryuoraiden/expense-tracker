import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../money.dart';
import '../stats.dart';
import '../store.dart';
import '../widgets.dart';

/// Spending per day, week or month. Tapping a bar shows where that money went.
class Analysis extends StatefulWidget {
  const Analysis(this.store, {super.key});

  final Store store;

  @override
  State<Analysis> createState() => _AnalysisState();
}

class _AnalysisState extends State<Analysis> {
  static const _bars = 7;

  Range _range = Range.month;
  int _selected = _bars - 1;

  /// The label under a bar, for example "Mon", "22 Dec" or "Dec".
  String _shortLabel(DateTime start) => DateFormat(switch (_range) {
    Range.day => 'E',
    Range.week => 'd MMM',
    Range.month => 'MMM',
  }).format(start);

  String _longLabel(DateTime start) => switch (_range) {
    Range.day => DateFormat('EEEE, d MMMM').format(start),
    Range.week => 'Week from ${DateFormat('d MMMM').format(start)}',
    Range.month => DateFormat('MMMM yyyy').format(start),
  };

  @override
  Widget build(BuildContext context) {
    final edges = periodEdges(_range, DateTime.now(), count: _bars);
    final periods = [
      for (var i = 0; i < _bars; i++)
        between(widget.store.transactions, edges[i], edges[i + 1]),
    ];
    final totals = [for (final p in periods) totalOf(p, income: false)];
    final categories = spendingByCategory(periods[_selected]);
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton(
          segments: const [
            ButtonSegment(value: Range.day, label: Text('Daily')),
            ButtonSegment(value: Range.week, label: Text('Weekly')),
            ButtonSegment(value: Range.month, label: Text('Monthly')),
          ],
          selected: {_range},
          onSelectionChanged: (choice) => setState(() {
            _range = choice.first;
            _selected = _bars - 1;
          }),
        ),
        const SizedBox(height: 24),
        Text(_longLabel(edges[_selected])),
        Text(
          '${formatMoney(totals[_selected])} spent',
          style: text.headlineSmall,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: _BarChart(
            values: totals,
            labels: [for (var i = 0; i < _bars; i++) _shortLabel(edges[i])],
            selected: _selected,
            onSelected: (i) => setState(() => _selected = i),
          ),
        ),
        const SizedBox(height: 32),
        Text('Where it went', style: text.titleMedium),
        if (categories.isEmpty)
          const EmptyMessage(Icons.savings_outlined, 'Nothing spent here.'),
        for (final MapEntry(key: name, value: amount) in categories)
          _CategoryRow(name, amount, amount / totals[_selected]),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<int> values;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // The tallest bar fills the chart. At least 1, so we never divide by zero.
    final highest = max(1, values.reduce(max));

    Widget bar(int i) => Semantics(
      button: true,
      selected: i == selected,
      label: '${labels[i]}, ${formatMoney(values[i])}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onSelected(i),
        child: Column(
          children: [
            Expanded(
              child: FractionallySizedBox(
                alignment: Alignment.bottomCenter,
                heightFactor: values[i] / highest,
                child: Container(
                  width: 24,
                  decoration: BoxDecoration(
                    color: i == selected
                        ? colors.primary
                        : colors.primary.withValues(alpha: 0.4),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                labels[i],
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: i == selected ? FontWeight.bold : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        for (var i = 0; i < values.length; i++) Expanded(child: bar(i)),
      ],
    );
  }
}

/// A category with its share of the spending, for example 0.25 for a quarter.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow(this.name, this.amount, this.share);

  final String name;
  final int amount;
  final double share;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(child: Text(name)),
            Text('${formatMoney(amount)} · ${(share * 100).round()}%'),
          ],
        ),
        LinearProgressIndicator(
          value: share,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
          backgroundColor: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest,
        ),
      ],
    ),
  );
}
