import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../members/providers/member_providers.dart';
import '../../payments/providers/payment_providers.dart';
import '../../payments/models/payment.dart';
import '../../expenses/providers/expense_providers.dart';
import '../../expenses/models/expense.dart';
import '../models/membership_history.dart';

// ── Membership History (new stream, first use of this collection in UI) ──

final membershipHistoryProvider = StreamProvider<List<MembershipHistoryEntry>>((ref) {
  return FirebaseFirestore.instance
      .collection('membershipHistory')
      .orderBy('renewalDate', descending: true)
      .snapshots()
      .map((snapshot) =>
          snapshot.docs.map((doc) => MembershipHistoryEntry.fromFirestore(doc)).toList());
});

// ── Shared quick date-range filter (reused across Income/Expense/Payment/Membership reports) ──

enum QuickDateFilter { today, thisMonth, thisYear, custom }

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool matchesQuickFilter(DateTime date, QuickDateFilter filter, DateTimeRange? customRange) {
  final now = DateTime.now();
  switch (filter) {
    case QuickDateFilter.today:
      return _isSameDay(date, now);
    case QuickDateFilter.thisMonth:
      return date.year == now.year && date.month == now.month;
    case QuickDateFilter.thisYear:
      return date.year == now.year;
    case QuickDateFilter.custom:
      if (customRange == null) return true;
      final start = DateTime(customRange.start.year, customRange.start.month, customRange.start.day);
      final end = DateTime(customRange.end.year, customRange.end.month, customRange.end.day, 23, 59, 59);
      return !date.isBefore(start) && !date.isAfter(end);
  }
}

// ── Member Report ──

enum MemberReportFilter { all, active, expired, student, workingProfessional }

final memberReportFilterProvider =
    StateProvider<MemberReportFilter>((ref) => MemberReportFilter.all);

final memberReportSearchProvider = StateProvider<String>((ref) => '');

class MemberReportStats {
  final int total;
  final int active;
  final int expired;
  final int students;
  final int workingProfessionals;

  MemberReportStats({
    required this.total,
    required this.active,
    required this.expired,
    required this.students,
    required this.workingProfessionals,
  });
}

final memberReportStatsProvider = Provider<AsyncValue<MemberReportStats>>((ref) {
  final membersAsync = ref.watch(membersProvider);
  return membersAsync.whenData((members) {
    return MemberReportStats(
      total: members.length,
      active: members.where((m) => m.isActive).length,
      expired: members.where((m) => !m.isActive).length,
      students: members.where((m) => m.memberType == 'Student').length,
      workingProfessionals:
          members.where((m) => m.memberType == 'Working Professional').length,
    );
  });
});

final filteredMemberReportListProvider = Provider((ref) {
  final membersAsync = ref.watch(membersProvider);
  final filter = ref.watch(memberReportFilterProvider);
  final query = ref.watch(memberReportSearchProvider).trim().toLowerCase();

  return membersAsync.whenData((members) {
    var result = members.where((m) {
      switch (filter) {
        case MemberReportFilter.all:
          return true;
        case MemberReportFilter.active:
          return m.isActive;
        case MemberReportFilter.expired:
          return !m.isActive;
        case MemberReportFilter.student:
          return m.memberType == 'Student';
        case MemberReportFilter.workingProfessional:
          return m.memberType == 'Working Professional';
      }
    }).toList();

    if (query.isNotEmpty) {
      result = result.where((m) {
        return m.fullName.toLowerCase().contains(query) ||
            m.phoneNumber.contains(query) ||
            m.memberId.toLowerCase().contains(query);
      }).toList();
    }

    return result;
  });
});

// ── Membership Report ──

final membershipReportSearchProvider = StateProvider<String>((ref) => '');
final membershipReportDateFilterProvider = StateProvider<DateTimeRange?>((ref) => null);

final filteredMembershipHistoryProvider = Provider((ref) {
  final historyAsync = ref.watch(membershipHistoryProvider);
  final query = ref.watch(membershipReportSearchProvider).trim().toLowerCase();
  final range = ref.watch(membershipReportDateFilterProvider);

  return historyAsync.whenData((entries) {
    var result = entries;

    if (query.isNotEmpty) {
      result = result.where((e) {
        return e.memberName.toLowerCase().contains(query) ||
            e.memberId.toLowerCase().contains(query);
      }).toList();
    }

    if (range != null) {
      final start = DateTime(range.start.year, range.start.month, range.start.day);
      final end = DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59);
      result = result
          .where((e) => !e.renewalDate.isBefore(start) && !e.renewalDate.isAfter(end))
          .toList();
    }

    return result;
  });
});

// ── Payment Report ──

final paymentReportDateFilterProvider = StateProvider<QuickDateFilter>((ref) => QuickDateFilter.today);
final paymentReportCustomRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

class PaymentReportStats {
  final int totalTransactions;
  final double totalAmount;
  final Map<String, double> byMode;

  PaymentReportStats({
    required this.totalTransactions,
    required this.totalAmount,
    required this.byMode,
  });
}

final filteredPaymentReportListProvider = Provider<AsyncValue<List<Payment>>>((ref) {
  final paymentsAsync = ref.watch(paymentsProvider);
  final filter = ref.watch(paymentReportDateFilterProvider);
  final customRange = ref.watch(paymentReportCustomRangeProvider);

  return paymentsAsync.whenData((payments) {
    return payments.where((p) => matchesQuickFilter(p.date, filter, customRange)).toList();
  });
});

final paymentReportStatsProvider = Provider<AsyncValue<PaymentReportStats>>((ref) {
  final filteredAsync = ref.watch(filteredPaymentReportListProvider);
  return filteredAsync.whenData((payments) {
    final byMode = <String, double>{'Cash': 0, 'UPI': 0, 'Card': 0};
    double total = 0;
    for (final p in payments) {
      total += p.amount;
      byMode[p.paymentMode] = (byMode[p.paymentMode] ?? 0) + p.amount;
    }
    return PaymentReportStats(
      totalTransactions: payments.length,
      totalAmount: total,
      byMode: byMode,
    );
  });
});

// ── Income Report ──

final incomeReportDateFilterProvider = StateProvider<QuickDateFilter>((ref) => QuickDateFilter.today);
final incomeReportCustomRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

final filteredIncomeListProvider = Provider<AsyncValue<List<Payment>>>((ref) {
  final paymentsAsync = ref.watch(paymentsProvider);
  final filter = ref.watch(incomeReportDateFilterProvider);
  final customRange = ref.watch(incomeReportCustomRangeProvider);

  return paymentsAsync.whenData((payments) {
    return payments.where((p) => matchesQuickFilter(p.date, filter, customRange)).toList();
  });
});

final totalIncomeProvider = Provider<AsyncValue<double>>((ref) {
  final filteredAsync = ref.watch(filteredIncomeListProvider);
  return filteredAsync.whenData((payments) => payments.fold<double>(0, (sum, p) => sum + p.amount));
});

// ── Expense Report ──

final expenseReportDateFilterProvider = StateProvider<QuickDateFilter>((ref) => QuickDateFilter.today);
final expenseReportCustomRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

final filteredExpenseReportListProvider = Provider<AsyncValue<List<Expense>>>((ref) {
  final expensesAsync = ref.watch(expensesProvider);
  final filter = ref.watch(expenseReportDateFilterProvider);
  final customRange = ref.watch(expenseReportCustomRangeProvider);

  return expensesAsync.whenData((expenses) {
    return expenses.where((e) => matchesQuickFilter(e.date, filter, customRange)).toList();
  });
});

final totalExpenseReportProvider = Provider<AsyncValue<double>>((ref) {
  final filteredAsync = ref.watch(filteredExpenseReportListProvider);
  return filteredAsync.whenData((expenses) => expenses.fold<double>(0, (sum, e) => sum + e.amount));
});

final expenseCategoryBreakdownProvider = Provider<AsyncValue<Map<String, double>>>((ref) {
  final filteredAsync = ref.watch(filteredExpenseReportListProvider);
  return filteredAsync.whenData((expenses) {
    final breakdown = <String, double>{};
    for (final e in expenses) {
      breakdown[e.category] = (breakdown[e.category] ?? 0) + e.amount;
    }
    return breakdown;
  });
});

// ── Profit / Loss Summary (Reports Hub) ──

final profitLossDateFilterProvider = StateProvider<QuickDateFilter>((ref) => QuickDateFilter.thisMonth);
final profitLossCustomRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

class ProfitLossSummary {
  final double income;
  final double expense;
  double get profit => income - expense;

  ProfitLossSummary({required this.income, required this.expense});
}

final profitLossProvider = Provider<AsyncValue<ProfitLossSummary>>((ref) {
  final paymentsAsync = ref.watch(paymentsProvider);
  final expensesAsync = ref.watch(expensesProvider);
  final filter = ref.watch(profitLossDateFilterProvider);
  final customRange = ref.watch(profitLossCustomRangeProvider);

  if (paymentsAsync is! AsyncData || expensesAsync is! AsyncData) {
    if (paymentsAsync is AsyncError) {
      return AsyncError(paymentsAsync.error!, paymentsAsync.stackTrace!);
    }
    if (expensesAsync is AsyncError) {
      return AsyncError(expensesAsync.error!, expensesAsync.stackTrace!);
    }
    return const AsyncLoading();
  }

  final payments = paymentsAsync.value!;
  final expenses = expensesAsync.value!;

  final income = payments
      .where((p) => matchesQuickFilter(p.date, filter, customRange))
      .fold<double>(0, (sum, p) => sum + p.amount);
  final expense = expenses
      .where((e) => matchesQuickFilter(e.date, filter, customRange))
      .fold<double>(0, (sum, e) => sum + e.amount);

  return AsyncData(ProfitLossSummary(income: income, expense: expense));
});