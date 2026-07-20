import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/membership_history.dart';
import '../providers/reports_providers.dart';

class MembershipReportScreen extends ConsumerWidget {
  const MembershipReportScreen({super.key});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: ref.read(membershipReportDateFilterProvider),
    );
    if (picked != null) {
      ref.read(membershipReportDateFilterProvider.notifier).state = picked;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(memberReportStatsProvider);
    final historyAsync = ref.watch(filteredMembershipHistoryProvider);
    final range = ref.watch(membershipReportDateFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Membership Report')),
      body: Column(
        children: [
          membersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: Text('Error: $e')),
            data: (stats) => Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: _StatCard('Active Memberships', stats.active, Colors.green)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatCard('Expired Memberships', stats.expired, Colors.red)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by member name or ID',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) =>
                  ref.read(membershipReportSearchProvider.notifier).state = value,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickRange(context, ref),
                    icon: const Icon(Icons.date_range_outlined, size: 18),
                    label: Text(
                      range == null
                          ? 'Filter by Date Range'
                          : '${_formatDate(range.start)} - ${_formatDate(range.end)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (range != null)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () =>
                        ref.read(membershipReportDateFilterProvider.notifier).state = null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Renewal History',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (entries) {
                if (entries.isEmpty) {
                  return const Center(child: Text('No renewal history found.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: entries.length,
                  itemBuilder: (context, index) => _HistoryRow(entry: entries[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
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
            Text(value.toString(),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final MembershipHistoryEntry entry;

  const _HistoryRow({required this.entry});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.memberName, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${entry.planName} • Renewed: ${_formatDate(entry.renewalDate)}'),
            const SizedBox(height: 4),
            Text('${_formatDate(entry.previousEndDate)} → ${_formatDate(entry.newEndDate)}',
                style: TextStyle(color: Colors.grey[600], fontSize: 13)),
            const SizedBox(height: 4),
            Text('₹${entry.amountPaid.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}