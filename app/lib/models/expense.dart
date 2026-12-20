import 'package:cloud_firestore/cloud_firestore.dart';

/// One expense, and how it is stored in Firestore.
class Expense {
  final String? id;
  final double amount;
  final String category;
  final String merchant;
  final DateTime date;
  final String note;
  final String source; // "manual", "receipt" or "sms"

  const Expense({
    this.id,
    required this.amount,
    required this.category,
    required this.merchant,
    required this.date,
    this.note = '',
    this.source = 'manual',
  });

  /// Dart object -> Firestore data
  Map<String, dynamic> toMap() => {
        'amount': amount,
        'category': category,
        'merchant': merchant,
        'date': Timestamp.fromDate(date),
        'note': note,
        'source': source,
      };

  /// Firestore data -> Dart object
  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Expense(
      id: doc.id,
      amount: (d['amount'] as num?)?.toDouble() ?? 0,
      category: d['category'] as String? ?? 'Other',
      merchant: d['merchant'] as String? ?? '',
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      note: d['note'] as String? ?? '',
      source: d['source'] as String? ?? 'manual',
    );
  }
}