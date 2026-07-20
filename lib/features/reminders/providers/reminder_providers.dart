import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../members/models/member.dart';
import '../../members/providers/member_providers.dart';

enum ReminderFilter { all, expiresToday, expired, reminderSent }

final reminderFilterProvider =
    StateProvider<ReminderFilter>((ref) => ReminderFilter.all);

class ReminderGroups {
  final List<Member> expiresToday;
  final List<Member> expired;
  final List<Member> reminderSent;

  ReminderGroups({
    required this.expiresToday,
    required this.expired,
    required this.reminderSent,
  });

  List<Member> get all => [...expiresToday, ...expired, ...reminderSent];
}

bool _isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

final reminderGroupsProvider = Provider<AsyncValue<ReminderGroups>>((ref) {
  final membersAsync = ref.watch(membersProvider);

  return membersAsync.whenData((members) {
    final now = DateTime.now();

    final expiresToday = <Member>[];
    final expired = <Member>[];
    final reminderSent = <Member>[];

    for (final member in members) {
      final endDate = member.membershipEndDate;
      final hasBeenReminded = member.lastReminderSentAt != null;
      final isDueOrPast = endDate.isBefore(now) || _isSameDay(endDate, now);

      if (!isDueOrPast) continue; // Active with time remaining — excluded.

      if (hasBeenReminded) {
        reminderSent.add(member);
      } else if (_isSameDay(endDate, now)) {
        expiresToday.add(member);
      } else {
        expired.add(member);
      }
    }

    return ReminderGroups(
      expiresToday: expiresToday,
      expired: expired,
      reminderSent: reminderSent,
    );
  });
});

final filteredReminderMembersProvider = Provider<AsyncValue<List<Member>>>((ref) {
  final groupsAsync = ref.watch(reminderGroupsProvider);
  final filter = ref.watch(reminderFilterProvider);

  return groupsAsync.whenData((groups) {
    switch (filter) {
      case ReminderFilter.all:
        return groups.all;
      case ReminderFilter.expiresToday:
        return groups.expiresToday;
      case ReminderFilter.expired:
        return groups.expired;
      case ReminderFilter.reminderSent:
        return groups.reminderSent;
    }
  });
});