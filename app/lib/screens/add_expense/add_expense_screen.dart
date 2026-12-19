import 'package:flutter/material.dart';
import '../../widgets/empty_state.dart';

class AddExpenseScreen extends StatelessWidget {
  const AddExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: const EmptyState(
        icon: Icons.add_card,
        title: 'Add an expense',
        message: 'Manual entry, receipt scan and SMS import are coming soon.',
      ),
    );
  }
}