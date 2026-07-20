import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../payments/models/payment.dart';
import '../providers/reports_providers.dart';

class PaymentReportScreen extends ConsumerWidget {
  const PaymentReportScreen({super.key});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ref.read(paymentReportCustomRangeProvider.notifier).state = picked;
      ref.read(paymentReportDateFilterProvider.notifier).state = QuickDateFilter.custom;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(paymentReportStatsProvider);
    final listAsync = ref.watch(filteredPaymentReportListProvider);
    final filter = ref.watch(paymentReportDateFilterProvider);
    final customRange = ref.watch(paymentReportCustomRangeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Report')),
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
          statsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: Text('Error: $e')),
            data: (stats) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard('Total Payments', stats.totalTransactions.toString(),
                            Colors.deepPurple),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                            'Amount Collected', '₹${stats.totalAmount.toStringAsFixed(0)}', Colors.green),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: stats.byMode.entries.map((e) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                children: [
                                  Text('₹${e.value.toStringAsFixed(0)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 2),
                                  Text(e.key, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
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
                  return const Center(child: Text('No payments found for this period.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: payments.length,
                  itemBuilder: (context, index) => _PaymentRow(payment: payments[index]),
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
        onSelected: (_) => ref.read(paymentReportDateFilterProvider.notifier).state = value,
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final Payment payment;

  const _PaymentRow({required this.payment});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(payment.memberName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${payment.receiptNumber} • ${_formatDate(payment.date)} • ${payment.paymentMode}'),
        trailing: Text('₹${payment.amount.toStringAsFixed(0)}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}