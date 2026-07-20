import 'package:cloud_firestore/cloud_firestore.dart';

class MembershipPlan {
  final String id;
  final String planName;
  final int durationDays;
  final double price;
  final String memberType; // "Student" | "Working Professional"
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  MembershipPlan({
    required this.id,
    required this.planName,
    required this.durationDays,
    required this.price,
    required this.memberType,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MembershipPlan.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MembershipPlan(
      id: doc.id,
      planName: data['planName'] ?? '',
      durationDays: (data['durationDays'] ?? 0) as int,
      price: (data['price'] ?? 0).toDouble(),
      memberType: data['memberType'] ?? '',
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'planName': planName,
      'durationDays': durationDays,
      'price': price,
      'memberType': memberType,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}