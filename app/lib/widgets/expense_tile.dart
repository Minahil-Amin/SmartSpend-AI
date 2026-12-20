import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/expense.dart';

/// One row in an expense list.
class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback? onTap;

  const ExpenseTile({super.key, required this.expense, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cat = categoryByName(expense.category);
    final text = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: cat.color.withValues(alpha: 0.15),
          child: Icon(cat.icon, color: cat.color),
        ),
        title: Text(
          expense.merchant.isEmpty ? cat.name : expense.merchant,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('${cat.name} • ${formatDate(expense.date)}'),
        trailing: Text(
          formatMoney(expense.amount),
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}