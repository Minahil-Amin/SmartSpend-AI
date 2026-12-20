import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense.dart';

/// One shared instance used by the whole app.
final expenseService = ExpenseService();

class ExpenseService {
  final _db = FirebaseFirestore.instance;

  /// users/{uid}/expenses : each user has their own drawer.
  CollectionReference<Map<String, dynamic>> get _col {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _db.collection('users').doc(uid).collection('expenses');
  }

  /// Live list of expenses, newest first. Updates automatically.
  Stream<List<Expense>> watchExpenses() {
    return _col
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Expense.fromDoc).toList());
  }

  Future<void> add(Expense e) {
    return _col.add({...e.toMap(), 'createdAt': FieldValue.serverTimestamp()});
  }

  Future<void> update(Expense e) => _col.doc(e.id).update(e.toMap());

  Future<void> delete(String id) => _col.doc(id).delete();
}