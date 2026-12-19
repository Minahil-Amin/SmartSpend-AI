import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../widgets/empty_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Monthly summary card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [colors.primary, colors.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Spent this month',
                    style: text.bodyMedium?.copyWith(color: colors.onPrimary)),
                const SizedBox(height: 8),
                Text(
                  '${AppConstants.currency} 0',
                  style: text.headlineLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'AI forecast will appear here',
                  style: text.bodySmall?.copyWith(
                    color: colors.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Categories
          Text('Categories', style: text.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kCategories
                .map((c) => Chip(
                      avatar: Icon(c.icon, size: 18, color: c.color),
                      label: Text(c.name),
                    ))
                .toList(),
          ),
          const SizedBox(height: 24),

          // Recent expenses
          Text('Recent expenses', style: text.titleMedium),
          const EmptyState(
            icon: Icons.savings_outlined,
            title: 'No expenses yet',
            message: 'Tap Add to record your first expense.',
          ),
        ],
      ),
    );
  }
}