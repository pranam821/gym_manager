import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class RenewalService {
  final FirebaseFirestore _firestore;

  RenewalService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Generates a receipt number based on the renewal date, formatted as
  /// RCPT-YYYYMMDD-NN, where NN is the sequential count of payments
  /// already recorded for that specific date.
  Future<String> _generateReceiptNumber(DateTime date) async {
    final dateStr = DateFormat('yyyyMMdd').format(date);
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final existing = await _firestore
        .collection('payments')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .get();

    final sequence = (existing.docs.length + 1).toString().padLeft(2, '0');
    return 'RCPT-$dateStr-$sequence';
  }

  /// Calculates the new membership start date based on locked-in renewal logic:
  /// - If currently active (current end date is today or in the future),
  ///   extend from the current end date.
  /// - If expired, start fresh from the renewal date.
  DateTime calculateNewStartDate({
    required DateTime currentEndDate,
    required DateTime renewalDate,
  }) {
    final isCurrentlyActive = currentEndDate.isAfter(renewalDate) ||
        _isSameDay(currentEndDate, renewalDate);

    if (isCurrentlyActive) {
      return currentEndDate.add(const Duration(days: 1));
    } else {
      return renewalDate;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Performs the full renewal as an atomic batch write:
  /// updates the member doc, creates a membershipHistory record,
  /// and creates a payments record.
  Future<void> renewMembership({
    required String memberId,
    required String memberName,
    required String planId,
    required String planName,
    required int planDurationDays,
    required double amount,
    required String paymentMode,
    required DateTime renewalDate,
    required DateTime previousEndDate,
  }) async {
    final newStartDate = calculateNewStartDate(
      currentEndDate: previousEndDate,
      renewalDate: renewalDate,
    );
    final newEndDate = newStartDate.add(Duration(days: planDurationDays));
    final receiptNumber = await _generateReceiptNumber(renewalDate);
    final now = DateTime.now();

    final batch = _firestore.batch();

   
   // 1. Update member document
    final memberRef = _firestore.collection('members').doc(memberId);
    batch.update(memberRef, {
      'membershipPlanId': planId,
      'membershipPlanName': planName,
      'membershipStartDate': Timestamp.fromDate(newStartDate),
      'membershipEndDate': Timestamp.fromDate(newEndDate),
      'lastReminderSentAt': null,
      'updatedAt': Timestamp.fromDate(now),
    });

    // 2. Create payment record
    final paymentRef = _firestore.collection('payments').doc();
    batch.set(paymentRef, {
      'receiptNumber': receiptNumber,
      'memberId': memberId,
      'memberName': memberName,
      'date': Timestamp.fromDate(renewalDate),
      'membershipPlanId': planId,
      'membershipPlanName': planName,
      'amount': amount,
      'paymentMode': paymentMode,
      'createdAt': Timestamp.fromDate(now),
    });

    // 3. Create membership history record
    final historyRef = _firestore.collection('membershipHistory').doc();
    batch.set(historyRef, {
      'memberId': memberId,
      'memberName': memberName,
      'planId': planId,
      'planName': planName,
      'renewalDate': Timestamp.fromDate(renewalDate),
      'previousEndDate': Timestamp.fromDate(previousEndDate),
      'newStartDate': Timestamp.fromDate(newStartDate),
      'newEndDate': Timestamp.fromDate(newEndDate),
      'amountPaid': amount,
      'paymentId': paymentRef.id,
      'createdAt': Timestamp.fromDate(now),
    });

    await batch.commit();
  }
}