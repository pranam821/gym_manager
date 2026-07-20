import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../members/models/member.dart';
import '../../members/providers/member_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/reminder_providers.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredAsync = ref.watch(filteredReminderMembersProvider);
    final selectedFilter = ref.watch(reminderFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: selectedFilter == ReminderFilter.all,
                    onTap: () => ref.read(reminderFilterProvider.notifier).state =
                        ReminderFilter.all,
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Expires Today',
                    selected: selectedFilter == ReminderFilter.expiresToday,
                    onTap: () => ref.read(reminderFilterProvider.notifier).state =
                        ReminderFilter.expiresToday,
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Expired',
                    selected: selectedFilter == ReminderFilter.expired,
                    onTap: () => ref.read(reminderFilterProvider.notifier).state =
                        ReminderFilter.expired,
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Reminder Sent',
                    selected: selectedFilter == ReminderFilter.reminderSent,
                    onTap: () => ref.read(reminderFilterProvider.notifier).state =
                        ReminderFilter.reminderSent,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: filteredAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) =>
                  Center(child: Text('Error loading reminders: $error')),
              data: (members) {
                if (members.isEmpty) {
                  return const Center(
                    child: Text(
                      'No members need a reminder right now.',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: members.length,
                  itemBuilder: (context, index) {
                    return _ReminderCard(member: members[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _ReminderCard extends ConsumerStatefulWidget {
  final Member member;

  const _ReminderCard({required this.member});

  @override
  ConsumerState<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends ConsumerState<_ReminderCard> {
  bool _isSending = false;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    final h = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final period = date.hour >= 12 ? 'PM' : 'AM';
    final minute = date.minute.toString().padLeft(2, '0');
    return '${_formatDate(date)}, $h:$minute $period';
  }

  Future<void> _handleReminderTap() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Reminder'),
        content: const Text('Open WhatsApp to send this reminder?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Open WhatsApp'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final member = widget.member;
    setState(() => _isSending = true);

    try {
      final adminProfile = await ref.read(adminProfileProvider.future);
      final gymName = adminProfile?['gymName'] ?? 'our gym';

      // final message =
      //     'Hi ${member.fullName}, your gym membership expired on '
      //     '${_formatDate(member.membershipEndDate)}. Please renew soon to '
      //     'continue enjoying our services. - $gymName';
      final message =
    'Dear ${member.fullName}, 🔴\n\n'
    'This is a friendly reminder that your membership has expired.\n\n'
    'We would love to have you continue with us. Please visit our reception for renewal. Kindly disregard this message if you have already made the payment.\n\n'
    'Thank you,\n'
    'Team $gymName 🦅';

      final phoneWithCountryCode = '91${member.phoneNumber}';
      final encodedMessage = Uri.encodeComponent(message);
      final url =
          Uri.parse('https://wa.me/$phoneWithCountryCode?text=$encodedMessage');

      final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw Exception('Could not launch WhatsApp');
      }

      // Admin-only app — choosing "Open WhatsApp" is treated as intent sent.
      await ref.read(memberServiceProvider).markReminderSent(member.memberId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reminder marked as sent'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp is not installed on this device'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final isActive = member.isActive;
    final hasBeenReminded = member.lastReminderSentAt != null;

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
                  Text('Ends: ${_formatDate(member.membershipEndDate)}'),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (hasBeenReminded) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Last reminded: ${_formatDateTime(member.lastReminderSentAt!)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.green),
              icon: _isSending
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.chat, color: Colors.white),
              onPressed: _isSending ? null : _handleReminderTap,
            ),
          ],
        ),
      ),
    );
  }
}