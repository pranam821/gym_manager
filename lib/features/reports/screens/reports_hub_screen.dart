import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/reports_providers.dart';
import 'member_report_screen.dart';
import 'membership_report_screen.dart';
import 'payment_report_screen.dart';
import 'income_report_screen.dart';
import 'expense_report_screen.dart';

class ReportsHubScreen extends ConsumerWidget {
  const ReportsHubScreen({super.key});

  Widget _quickFilterChip(WidgetRef ref, String label, QuickDateFilter value, QuickDateFilter selected) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected == value,
        showCheckmark: false,
        onSelected: (_) => ref.read(profitLossDateFilterProvider.notifier).state = value,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plAsync = ref.watch(profitLossProvider);
    final plFilter = ref.watch(profitLossDateFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Profit / Loss Summary',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _quickFilterChip(ref, 'Today', QuickDateFilter.today, plFilter),
                _quickFilterChip(ref, 'This Month', QuickDateFilter.thisMonth, plFilter),
                _quickFilterChip(ref, 'This Year', QuickDateFilter.thisYear, plFilter),
              ],
            ),
          ),
          const SizedBox(height: 12),
          plAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (pl) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _plStat('Income', pl.income, Colors.green),
                        _plStat('Expense', pl.expense, Colors.red),
                        _plStat(pl.profit >= 0 ? 'Profit' : 'Loss', pl.profit.abs(),
                            pl.profit >= 0 ? Colors.blue : Colors.orange),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Reports',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _ReportTile(
            icon: Icons.people_outline,
            label: 'Member Report',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const MemberReportScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _ReportTile(
            icon: Icons.card_membership_outlined,
            label: 'Membership Report',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const MembershipReportScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _ReportTile(
            icon: Icons.receipt_long_outlined,
            label: 'Payment Report',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const PaymentReportScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _ReportTile(
            icon: Icons.trending_up,
            label: 'Income Report',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const IncomeReportScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _ReportTile(
            icon: Icons.trending_down,
            label: 'Expense Report',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const ExpenseReportScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _plStat(String label, double value, Color color) {
    return Column(
      children: [
        Text('₹${value.toStringAsFixed(0)}',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }
}

class _ReportTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ReportTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}