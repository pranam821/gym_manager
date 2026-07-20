import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/member.dart';
import '../providers/member_providers.dart';
import 'add_edit_member_screen.dart';
import '../../renewal/screens/renew_membership_screen.dart';

class MemberProfileScreen extends ConsumerWidget {
  final String memberId;

  const MemberProfileScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(membersProvider);

    return membersAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Member Profile')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBar(title: const Text('Member Profile')),
        body: Center(child: Text('Error: $error')),
      ),
      data: (members) {
        final member = members.where((m) => m.memberId == memberId).firstOrNull;

        if (member == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Member Profile')),
            body: const Center(child: Text('Member not found')),
          );
        }

        return _ProfileContent(member: member);
      },
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  final Member member;

  const _ProfileContent({required this.member});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Member'),
        content: Text(
          'Are you sure you want to delete ${member.fullName}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ref.read(memberServiceProvider).deleteMember(member.memberId);
        if (context.mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Member deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete member: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = member.isActive;

    return Scaffold(
     appBar: AppBar(
  title: const Text('Member Profile'),
  actions: [
    IconButton(
      icon: const Icon(Icons.autorenew),
      tooltip: 'Renew Membership',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => RenewMembershipScreen(member: member),
          ),
        );
      },
    ),
    IconButton(
      icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => AddEditMemberScreen(existingMember: member),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    child: Text(
                      member.fullName.isNotEmpty
                          ? member.fullName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 32),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    member.fullName,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _InfoRow(label: 'Member ID', value: member.memberId),
            _InfoRow(label: 'Phone Number', value: member.phoneNumber),
            _InfoRow(label: 'Gender', value: member.gender),
            _InfoRow(label: 'Age', value: member.age.toString()),
            _InfoRow(label: 'Address', value: member.address),
            _InfoRow(label: 'Member Type', value: member.memberType),
            _InfoRow(label: 'Membership Plan', value: member.membershipPlanName),
            _InfoRow(label: 'Joining Date', value: _formatDate(member.joiningDate)),
            _InfoRow(label: 'Membership Start', value: _formatDate(member.membershipStartDate)),
            _InfoRow(label: 'Membership End', value: _formatDate(member.membershipEndDate)),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
  }
}