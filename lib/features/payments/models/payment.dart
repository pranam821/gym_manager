import 'package:cloud_firestore/cloud_firestore.dart';

class Payment {
  final String id;
  final String receiptNumber;
  final String memberId;
  final String memberName;
  final DateTime date;
  final String membershipPlanId;
  final String membershipPlanName;
  final double amount;
  final String paymentMode;
  final DateTime createdAt;

  Payment({
    required this.id,
    required this.receiptNumber,
    required this.memberId,
    required this.memberName,
    required this.date,
    required this.membershipPlanId,
    required this.membershipPlanName,
    required this.amount,
    required this.paymentMode,
    required this.createdAt,
  });

  factory Payment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Payment(
      id: doc.id,
      receiptNumber: data['receiptNumber'] ?? '',
      memberId: data['memberId'] ?? '',
      memberName: data['memberName'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      membershipPlanId: data['membershipPlanId'] ?? '',
      membershipPlanName: data['membershipPlanName'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      paymentMode: data['paymentMode'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}