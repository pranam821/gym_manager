import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../members/models/member.dart';
import '../../members/providers/member_providers.dart';

final expiredMembersProvider = Provider<AsyncValue<List<Member>>>((ref) {
  final membersAsync = ref.watch(membersProvider);

  return membersAsync.whenData((members) {
    final expired = members.where((m) => !m.isActive).toList();
    expired.sort((a, b) => a.membershipEndDate.compareTo(b.membershipEndDate));
    return expired;
  });
});