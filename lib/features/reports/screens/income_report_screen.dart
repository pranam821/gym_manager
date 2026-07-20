import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../payments/models/payment.dart';
import '../providers/reports_providers.dart';

class IncomeReportScreen extends ConsumerWidget {
  const IncomeReportScreen({super.key});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ref.read(incomeReportCustomRangeProvider.notifier).state = picked;
      ref.read(incomeReportDateFilterProvider.notifier).state = QuickDateFilter.custom;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalAsync = ref.watch(totalIncomeProvider);
    final listAsync = ref.watch(filteredIncomeListProvider);
    final filter = ref.watch(incomeReportDateFilterProvider);
    final customRange = ref.watch(incomeReportCustomRangeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Income Report')),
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
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                children: [
                  const Text('Total Revenue', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  totalAsync.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (e, _) => Text('Error: $e'),
                    data: (total) => Text(
                      '₹${total.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: listAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (payments) {
                if (payments.isEmpty) {
                  return const Center(child: Text('No income recorded for this period.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: payments.length,
                  itemBuilder: (context, index) => _IncomeRow(payment: payments[index]),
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
        onSelected: (_) => ref.read(incomeReportDateFilterProvider.notifier).state = value,
      ),
    );
  }
}

class _IncomeRow extends StatelessWidget {
  final Payment payment;

  const _IncomeRow({required this.payment});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(payment.memberName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${_formatDate(payment.date)} • ${payment.paymentMode}'),
        trailing: Text('₹${payment.amount.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
      ),
    );
  }
}