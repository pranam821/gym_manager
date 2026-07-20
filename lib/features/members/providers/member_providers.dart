import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/member.dart';
import '../services/member_service.dart';
import 'package:flutter_riverpod/legacy.dart';

final memberServiceProvider = Provider<MemberService>((ref) {
  return MemberService();
});

final membersProvider = StreamProvider<List<Member>>((ref) {
  final service = ref.watch(memberServiceProvider);
  return service.streamMembers();
});

final memberSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredMembersProvider = Provider<AsyncValue<List<Member>>>((ref) {
  final membersAsync = ref.watch(membersProvider);
  final query = ref.watch(memberSearchQueryProvider).trim().toLowerCase();

  return membersAsync.whenData((members) {
    if (query.isEmpty) return members;
    return members.where((m) {
      return m.fullName.toLowerCase().contains(query) ||
          m.phoneNumber.contains(query) ||
          m.memberId.toLowerCase().contains(query);
    }).toList();
  });
});