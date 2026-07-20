import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../expenses/models/expense.dart';
import '../../expenses/screens/expenses_list_screen.dart' show categoryIcon;
import '../providers/reports_providers.dart';

class ExpenseReportScreen extends ConsumerWidget {
  const ExpenseReportScreen({super.key});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ref.read(expenseReportCustomRangeProvider.notifier).state = picked;
      ref.read(expenseReportDateFilterProvider.notifier).state = QuickDateFilter.custom;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalAsync = ref.watch(totalExpenseReportProvider);
    final breakdownAsync = ref.watch(expenseCategoryBreakdownProvider);
    final listAsync = ref.watch(filteredExpenseReportListProvider);
    final filter = ref.watch(expenseReportDateFilterProvider);
    final customRange = ref.watch(expenseReportCustomRangeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Expense Report')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _chip(ref, 'Today', QuickDateFilter.today, filter),
                  _chip(ref, 'This Month', QuickDateFilter.thisMonth, filter),
                  _chip(ref, 'This Year', QuickDateFilter.thisYear, filter),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: FilterChip(
                      label: Text(
                        filter == QuickDateFilter.custom && customRange != null
                            ? '${_formatDate(customRange.start)} - ${_formatDate(customRange.end)}'
                            : 'Custom Range',
                      ),
                      avatar: const Icon(Icons.date_range_outlined, size: 16),
                      selected: filter == QuickDateFilter.custom,
                      showCheckmark: false,
                      onSelected: (_) => _pickCustomRange(context, ref),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                children: [
                  const Text('Total Expenses', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  totalAsync.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (e, _) => Text('Error: $e'),
                    data: (total) => Text(
                      '₹${total.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.bold, color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
          ),
          breakdownAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (e, _) => const SizedBox.shrink(),
            data: (breakdown) {
              if (breakdown.isEmpty) return const SizedBox.shrink();
              final sortedEntries = breakdown.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Category-wise Breakdown',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...sortedEntries.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Icon(categoryIcon(e.key), size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text(e.key)),
                              Text('₹${e.value.toStringAsFixed(0)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )),
                    const SizedBox(height: 8),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: listAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (expenses) {
                if (expenses.isEmpty) {
                  return const Center(child: Text('No expenses recorded for this period.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: expenses.length,
                  itemBuilder: (context, index) => _ExpenseRow(expense: expenses[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(WidgetRef ref, String label, QuickDateFilter value, QuickDateFilter selected) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected == value,
        showCheckmark: false,
        onSelected: (_) => ref.read(expenseReportDateFilterProvider.notifier).state = value,
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Expense expense;

  const _ExpenseRow({required this.expense});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(categoryIcon(expense.category)),
        title: Text(expense.category, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(_formatDate(expense.date)),
        trailing: Text('₹${expense.amount.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
      ),
    );
  }
}