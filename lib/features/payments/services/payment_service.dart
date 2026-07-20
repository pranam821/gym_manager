import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment.dart';

class PaymentService {
  final FirebaseFirestore _firestore;

  PaymentService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _paymentsRef => _firestore.collection('payments');

  Stream<List<Payment>> streamPayments() {
    return _paymentsRef.orderBy('date', descending: true).snapshots().map(
          (snapshot) =>
              snapshot.docs.map((doc) => Payment.fromFirestore(doc)).toList(),
        );
  }

  /// Only the Payment Mode can be corrected — amount, date, and
  /// renewal-linked fields remain locked to preserve data integrity.
  Future<void> updatePaymentMode(String paymentId, String newMode) async {
    await _paymentsRef.doc(paymentId).update({
      'paymentMode': newMode,
    });
  }
}