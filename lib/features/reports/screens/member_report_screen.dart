import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../members/models/member.dart';
import '../providers/reports_providers.dart';

class MemberReportScreen extends ConsumerWidget {
  const MemberReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(memberReportStatsProvider);
    final listAsync = ref.watch(filteredMemberReportListProvider);
    final filter = ref.watch(memberReportFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Member Report')),
      body: Column(
        children: [
          statsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: Text('Error: $e')),
            data: (stats) => Padding(
              padding: const EdgeInsets.all(16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.8,
                children: [
                  _StatCard('Total Members', stats.total, Colors.deepPurple),
                  _StatCard('Active', stats.active, Colors.green),
                  _StatCard('Expired', stats.expired, Colors.red),
                  _StatCard('Students', stats.students, Colors.blue),
                  _StatCard('Working Professionals', stats.workingProfessionals, Colors.orange),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name, phone, or member ID',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) =>
                  ref.read(memberReportSearchProvider.notifier).state = value,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _chip(ref, 'All', MemberReportFilter.all, filter),
                  _chip(ref, 'Active', MemberReportFilter.active, filter),
                  _chip(ref, 'Expired', MemberReportFilter.expired, filter),
                  _chip(ref, 'Student', MemberReportFilter.student, filter),
                  _chip(ref, 'Working Professional', MemberReportFilter.workingProfessional, filter),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: listAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (members) {
                if (members.isEmpty) {
                  return const Center(child: Text('No members found.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: members.length,
                  itemBuilder: (context, index) => _MemberRow(member: members[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(WidgetRef ref, String label, MemberReportFilter value, MemberReportFilter selected) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected == value,
        showCheckmark: false,
        onSelected: (_) => ref.read(memberReportFilterProvider.notifier).state = value,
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
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value.toString(),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  final Member member;

  const _MemberRow({required this.member});

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final isActive = member.isActive;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            'ID: ${member.memberId}  •  ${member.memberType}\nEnds: ${_formatDate(member.membershipEndDate)}'),
        isThreeLine: true,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? Colors.green.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isActive ? Colors.green : Colors.red),
          ),
          child: Text(
            member.status,
            style: TextStyle(
              color: isActive ? Colors.green.shade800 : Colors.red.shade800,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}