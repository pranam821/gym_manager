import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/renewal_service.dart';

final renewalServiceProvider = Provider<RenewalService>((ref) {
  return RenewalService();
});