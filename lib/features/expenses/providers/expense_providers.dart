import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/expense.dart';
import '../services/expense_service.dart';
import 'package:flutter/material.dart';

final expenseServiceProvider = Provider<ExpenseService>((ref) {
  return ExpenseService();
});

final expensesProvider = StreamProvider<List<Expense>>((ref) {
  final service = ref.watch(expenseServiceProvider);
  return service.streamExpenses();
});

/// null means "All categories".
final expenseCategoryFilterProvider = StateProvider<String?>((ref) => null);

enum DateRangeFilter { allTime, thisMonth, thisYear, custom }

final dateRangeFilterProvider =
    StateProvider<DateRangeFilter>((ref) => DateRangeFilter.allTime);

/// Only used when dateRangeFilterProvider == custom.
final customDateRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

final filteredExpensesProvider = Provider<AsyncValue<List<Expense>>>((ref) {
  final expensesAsync = ref.watch(expensesProvider);
  final categoryFilter = ref.watch(expenseCategoryFilterProvider);
  final dateFilter = ref.watch(dateRangeFilterProvider);
  final customRange = ref.watch(customDateRangeProvider);

  return expensesAsync.whenData((expenses) {
    var result = expenses;

    if (categoryFilter != null) {
      result = result.where((e) => e.category == categoryFilter).toList();
    }

    final now = DateTime.now();

    switch (dateFilter) {
      case DateRangeFilter.allTime:
        break;
      case DateRangeFilter.thisMonth:
        result = result
            .where((e) => e.date.year == now.year && e.date.month == now.month)
            .toList();
        break;
      case DateRangeFilter.thisYear:
        result = result.where((e) => e.date.year == now.year).toList();
        break;
      case DateRangeFilter.custom:
        if (customRange != null) {
          final start = DateTime(
              customRange.start.year, customRange.start.month, customRange.start.day);
          final end = DateTime(
              customRange.end.year, customRange.end.month, customRange.end.day, 23, 59, 59);
          result = result
              .where((e) => e.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
                  e.date.isBefore(end.add(const Duration(seconds: 1))))
              .toList();
        }
        break;
    }

    return result;
  });
});