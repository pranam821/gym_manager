import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/membership_plan.dart';
import '../services/membership_plan_service.dart';

final membershipPlanServiceProvider = Provider<MembershipPlanService>((ref) {
  return MembershipPlanService();
});

final membershipPlansProvider = StreamProvider<List<MembershipPlan>>((ref) {
  final service = ref.watch(membershipPlanServiceProvider);
  return service.streamPlans();
});