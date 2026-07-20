import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/expense.dart';
import '../providers/expense_providers.dart';
import 'add_edit_expense_screen.dart';

IconData categoryIcon(String category) {
  switch (category) {
    case 'Rent':
      return Icons.home_outlined;
    case 'Electricity':
      return Icons.bolt_outlined;
    case 'Salary':
      return Icons.payments_outlined;
    case 'Maintenance':
      return Icons.build_outlined;
    case 'Equipment':
      return Icons.fitness_center_outlined;
    case 'Cleaning':
      return Icons.cleaning_services_outlined;
    case 'Internet':
      return Icons.wifi_outlined;
    case 'Water':
      return Icons.water_drop_outlined;
    default:
      return Icons.receipt_long_outlined;
  }
}

class ExpensesListScreen extends ConsumerWidget {
  const ExpensesListScreen({super.key});

  String _rangeLabel(DateTimeRange range) {
    String fmt(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    return '${fmt(range.start)} - ${fmt(range.end)}';
  }

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: ref.read(customDateRangeProvider),
    );
    if (picked != null) {
      ref.read(customDateRangeProvider.notifier).state = picked;
      ref.read(dateRangeFilterProvider.notifier).state = DateRangeFilter.custom;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredExpensesAsync = ref.watch(filteredExpensesProvider);
    final selectedCategory = ref.watch(expenseCategoryFilterProvider);
    final selectedDateFilter = ref.watch(dateRangeFilterProvider);
    final customRange = ref.watch(customDateRangeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      body: Column(
        children: [
          // Date range filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChipButton(
                    label: 'All Time',
                    selected: selectedDateFilter == DateRangeFilter.allTime,
                    onTap: () => ref.read(dateRangeFilterProvider.notifier).state =
                        DateRangeFilter.allTime,
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: 'This Month',
                    selected: selectedDateFilter == DateRangeFilter.thisMonth,
                    onTap: () => ref.read(dateRangeFilterProvider.notifier).state =
                        DateRangeFilter.thisMonth,
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: 'This Year',
                    selected: selectedDateFilter == DateRangeFilter.thisYear,
                    onTap: () => ref.read(dateRangeFilterProvider.notifier).state =
                        DateRangeFilter.thisYear,
                  ),
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: selectedDateFilter == DateRangeFilter.custom &&
                            customRange != null
                        ? _rangeLabel(customRange)
                        : 'Custom Range',
                    selected: selectedDateFilter == DateRangeFilter.custom,
                    icon: Icons.date_range_outlined,
                    onTap: () => _pickCustomRange(context, ref),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Category filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChipButton(
                    label: 'All Categories',
                    selected: selectedCategory == null,
                    onTap: () =>
                        ref.read(expenseCategoryFilterProvider.notifier).state = null,
                  ),
                  ...kExpenseCategories.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterChipButton(
                        label: c,
                        selected: selectedCategory == c,
                        onTap: () => ref
                            .read(expenseCategoryFilterProvider.notifier)
                            .state = c,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: filteredExpensesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) =>
                  Center(child: Text('Error loading expenses: $error')),
              data: (expenses) {
                if (expenses.isEmpty) {
                  return const Center(
                    child: Text(
                      'No expenses found for this filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  );
                }

                final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);

                return Column(
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            '₹${total.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        itemCount: expenses.length,
                        itemBuilder: (context, index) {
                          return _ExpenseCard(expense: expenses[index]);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const AddEditExpenseScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      avatar: icon != null ? Icon(icon, size: 16) : null,
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
    );
  }
}

class _ExpenseCard extends ConsumerWidget {
  final Expense expense;

  const _ExpenseCard({required this.expense});

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text(
          'Are you sure you want to delete this ${expense.category} expense of ₹${expense.amount.toStringAsFixed(0)}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              minimumSize: const Size(64, 40),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(expenseServiceProvider).deleteExpense(expense.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Expense deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AddEditExpenseScreen(existingExpense: expense),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(categoryIcon(expense.category)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.category,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(_formatDate(expense.date)),
                    if (expense.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        expense.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${expense.amount.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _confirmDelete(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}