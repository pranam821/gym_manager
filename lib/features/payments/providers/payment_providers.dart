import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/payment.dart';
import '../services/payment_service.dart';

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService();
});

final paymentsProvider = StreamProvider<List<Payment>>((ref) {
  final service = ref.watch(paymentServiceProvider);
  return service.streamPayments();
});

final paymentSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredPaymentsProvider = Provider<AsyncValue<List<Payment>>>((ref) {
  final paymentsAsync = ref.watch(paymentsProvider);
  final query = ref.watch(paymentSearchQueryProvider).trim().toLowerCase();

  return paymentsAsync.whenData((payments) {
    if (query.isEmpty) return payments;
    return payments.where((p) {
      return p.memberName.toLowerCase().contains(query) ||
          p.receiptNumber.toLowerCase().contains(query) ||
          p.memberId.toLowerCase().contains(query);
    }).toList();
  });
});