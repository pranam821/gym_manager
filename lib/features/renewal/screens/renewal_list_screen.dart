import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../members/models/member.dart';
import '../providers/renewal_list_providers.dart';
import 'renew_membership_screen.dart';

class RenewalListScreen extends ConsumerWidget {
  const RenewalListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expiredMembersAsync = ref.watch(expiredMembersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Renewal')),
      body: expiredMembersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text('Error loading members: $error')),
        data: (members) {
          if (members.isEmpty) {
            return const Center(
              child: Text(
                'No expired memberships.\nEveryone is up to date!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: members.length,
            itemBuilder: (context, index) {
              return _ExpiredMemberCard(member: members[index]);
            },
          );
        },
      ),
    );
  }
}

class _ExpiredMemberCard extends StatelessWidget {
  final Member member;

  const _ExpiredMemberCard({required this.member});

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  int _daysExpired() {
    final now = DateTime.now();
    final end = member.membershipEndDate;
    final today = DateTime(now.year, now.month, now.day);
    final endDay = DateTime(end.year, end.month, end.day);
    return today.difference(endDay).inDays;
  }

  @override
  Widget build(BuildContext context) {
    final daysExpired = _daysExpired();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.fullName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text('ID: ${member.memberId}  •  ${member.phoneNumber}'),
                  const SizedBox(height: 6),
                  Text('Ended: ${_formatDate(member.membershipEndDate)}'),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red),
                    ),
                    child: Text(
                      daysExpired == 0
                          ? 'Expired today'
                          : 'Expired $daysExpired day${daysExpired == 1 ? '' : 's'} ago',
                      style: TextStyle(
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
           FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 40),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => RenewMembershipScreen(member: member),
                  ),
                );
              },
              child: const Text('Renew'),
            ),
          ],
        ),
      ),
    );
  }
}