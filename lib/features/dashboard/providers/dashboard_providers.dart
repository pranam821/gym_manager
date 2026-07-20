import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_providers.dart';
import '../../members/providers/member_providers.dart';

class DashboardStats {
  final int totalMembers;
  final int activeMembers;
  final int expiredMembers;
  final int expiringSoon;

  DashboardStats({
    required this.totalMembers,
    required this.activeMembers,
    required this.expiredMembers,
    required this.expiringSoon,
  });
}

/// Number of days within which an active membership counts as "expiring soon".
const int kExpiringSoonWindowDays = 3;

final dashboardStatsProvider = Provider<AsyncValue<DashboardStats>>((ref) {
  final membersAsync = ref.watch(membersProvider);

  return membersAsync.whenData((members) {
    final now = DateTime.now();
    final soonThreshold = now.add(const Duration(days: kExpiringSoonWindowDays));

    final total = members.length;
    final active = members.where((m) => m.isActive).length;
    final expired = total - active;
    final expiringSoon = members.where((m) {
      return m.isActive && m.membershipEndDate.isBefore(soonThreshold);
    }).length;

    return DashboardStats(
      totalMembers: total,
      activeMembers: active,
      expiredMembers: expired,
      expiringSoon: expiringSoon,
    );
  });
});

/// Fetches the admin's gym name / owner name from the admin Firestore document.
final adminProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final authService = ref.watch(authServiceProvider);
  final uid = authService.currentUser?.uid;
  if (uid == null) return null;

  final doc = await FirebaseFirestore.instance.collection('admin').doc(uid).get();
  return doc.data();
});