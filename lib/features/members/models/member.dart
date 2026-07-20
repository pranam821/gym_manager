import 'package:cloud_firestore/cloud_firestore.dart';

class Member {
  final String memberId;
  final String fullName;
  final String phoneNumber;
  final String gender;
  final int age;
  final String address;
  final String memberType;
  final String membershipPlanId;
  final String membershipPlanName;
  final DateTime joiningDate;
  final DateTime membershipStartDate;
  final DateTime membershipEndDate;
  final DateTime? lastReminderSentAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Member({
    required this.memberId,
    required this.fullName,
    required this.phoneNumber,
    required this.gender,
    required this.age,
    required this.address,
    required this.memberType,
    required this.membershipPlanId,
    required this.membershipPlanName,
    required this.joiningDate,
    required this.membershipStartDate,
    required this.membershipEndDate,
    this.lastReminderSentAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Computed dynamically — never stored in Firestore.
  bool get isActive => membershipEndDate.isAfter(DateTime.now());

  String get status => isActive ? 'Active' : 'Expired';

  factory Member.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Member(
      memberId: data['memberId'] ?? doc.id,
      fullName: data['fullName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      gender: data['gender'] ?? '',
      age: (data['age'] ?? 0) as int,
      address: data['address'] ?? '',
      memberType: data['memberType'] ?? '',
      membershipPlanId: data['membershipPlanId'] ?? '',
      membershipPlanName: data['membershipPlanName'] ?? '',
      joiningDate:
          (data['joiningDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      membershipStartDate:
          (data['membershipStartDate'] as Timestamp?)?.toDate() ??
              DateTime.now(),
      membershipEndDate:
          (data['membershipEndDate'] as Timestamp?)?.toDate() ??
              DateTime.now(),
      lastReminderSentAt: (data['lastReminderSentAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'memberId': memberId,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'gender': gender,
      'age': age,
      'address': address,
      'memberType': memberType,
      'membershipPlanId': membershipPlanId,
      'membershipPlanName': membershipPlanName,
      'joiningDate': Timestamp.fromDate(joiningDate),
      'membershipStartDate': Timestamp.fromDate(membershipStartDate),
      'membershipEndDate': Timestamp.fromDate(membershipEndDate),
      'lastReminderSentAt': lastReminderSentAt != null
          ? Timestamp.fromDate(lastReminderSentAt!)
          : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}