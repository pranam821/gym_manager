import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/membership_plan.dart';

class MembershipPlanService {
  final FirebaseFirestore _firestore;

  MembershipPlanService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _plansRef =>
      _firestore.collection('membershipPlans');

  Stream<List<MembershipPlan>> streamPlans() {
    return _plansRef.orderBy('createdAt', descending: true).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => MembershipPlan.fromFirestore(doc))
              .toList(),
        );
  }

  Future<void> addPlan({
    required String planName,
    required int durationDays,
    required double price,
    required String memberType,
    required bool isActive,
  }) async {
    final now = DateTime.now();
    await _plansRef.add({
      'planName': planName,
      'durationDays': durationDays,
      'price': price,
      'memberType': memberType,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
  }

  Future<void> updatePlan({
    required String planId,
    required String planName,
    required int durationDays,
    required double price,
    required String memberType,
    required bool isActive,
  }) async {
    await _plansRef.doc(planId).update({
      'planName': planName,
      'durationDays': durationDays,
      'price': price,
      'memberType': memberType,
      'isActive': isActive,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> toggleActiveStatus(String planId, bool newStatus) async {
    await _plansRef.doc(planId).update({
      'isActive': newStatus,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }
}