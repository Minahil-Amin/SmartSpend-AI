import 'package:flutter/material.dart';
import '../../core/formatters.dart';
import '../../models/expense.dart';
import '../../services/expense_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/expense_tile.dart';
import '../add_expense/add_expense_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  // Created once, so we don't reconnect to Firestore on every rebuild.
  late final Stream<List<Expense>> _stream = expenseService.watchExpenses();

  void _openEdit(Expense e) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddExpenseScreen(existing: e)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: StreamBuilder<List<Expense>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Error: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final expenses = snapshot.data!;
          if (expenses.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long,
              title: 'No expenses yet',
              message: 'Add your first expense from the Add tab.',
            );
          }

          final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${expenses.length} expenses • ${formatMoney(total)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...expenses.map(
                (e) => ExpenseTile(expense: e, onTap: () => _openEdit(e)),
              ),
            ],
          );
        },
      ),
    );
  }
}