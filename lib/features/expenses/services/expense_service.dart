import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/expense.dart';

class ExpenseService {
  final FirebaseFirestore _firestore;

  ExpenseService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _expensesRef => _firestore.collection('expenses');

  Stream<List<Expense>> streamExpenses() {
    return _expensesRef.orderBy('date', descending: true).snapshots().map(
          (snapshot) =>
              snapshot.docs.map((doc) => Expense.fromFirestore(doc)).toList(),
        );
  }

  Future<void> addExpense({
    required String category,
    required double amount,
    required DateTime date,
    required String description,
  }) async {
    final now = DateTime.now();
    await _expensesRef.add({
      'category': category,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'description': description,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
  }

  Future<void> updateExpense({
    required String expenseId,
    required String category,
    required double amount,
    required DateTime date,
    required String description,
  }) async {
    await _expensesRef.doc(expenseId).update({
      'category': category,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'description': description,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> deleteExpense(String expenseId) async {
    await _expensesRef.doc(expenseId).delete();
  }
}