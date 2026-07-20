import 'package:cloud_firestore/cloud_firestore.dart';

class MembershipHistoryEntry {
  final String id;
  final String memberId;
  final String memberName;
  final String planId;
  final String planName;
  final DateTime renewalDate;
  final DateTime previousEndDate;
  final DateTime newStartDate;
  final DateTime newEndDate;
  final double amountPaid;
  final String paymentId;
  final DateTime createdAt;

  MembershipHistoryEntry({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.planId,
    required this.planName,
    required this.renewalDate,
    required this.previousEndDate,
    required this.newStartDate,
    required this.newEndDate,
    required this.amountPaid,
    required this.paymentId,
    required this.createdAt,
  });

  factory MembershipHistoryEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MembershipHistoryEntry(
      id: doc.id,
      memberId: data['memberId'] ?? '',
      memberName: data['memberName'] ?? '',
      planId: data['planId'] ?? '',
      planName: data['planName'] ?? '',
      renewalDate: (data['renewalDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      previousEndDate: (data['previousEndDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      newStartDate: (data['newStartDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      newEndDate: (data['newEndDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      amountPaid: (data['amountPaid'] ?? 0).toDouble(),
      paymentId: data['paymentId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}