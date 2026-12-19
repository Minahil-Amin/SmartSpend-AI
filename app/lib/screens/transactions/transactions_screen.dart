import 'package:flutter/material.dart';
import '../../widgets/empty_state.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: const EmptyState(
        icon: Icons.receipt_long,
        title: 'No expenses yet',
        message: 'All your saved expenses will show up here.',
      ),
    );
  }
}