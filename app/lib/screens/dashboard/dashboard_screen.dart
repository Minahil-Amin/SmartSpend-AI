import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/expense.dart';
import '../../services/api_service.dart';
import '../../services/expense_service.dart';
import '../../widgets/category_pie_chart.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/expense_tile.dart';
import '../add_expense/add_expense_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final Stream<List<Expense>> _stream = expenseService.watchExpenses();

  void _openEdit(Expense e) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddExpenseScreen(existing: e)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: StreamBuilder<List<Expense>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data!;
          final now = DateTime.now();

          // Only this month's expenses
          final thisMonth = all
              .where((e) => e.date.year == now.year && e.date.month == now.month)
              .toList();

          final total = thisMonth.fold<double>(0, (sum, e) => sum + e.amount);
          final avgPerDay = total / now.day;

          // Add up spending per category
          final byCategory = <String, double>{};
          for (final e in thisMonth) {
            byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
          }

          // Money spent on each day so far: [day1, day2, ..., today]
          final dailyTotals = List<double>.filled(now.day, 0);
          for (final e in thisMonth) {
            if (e.date.day <= now.day) {
              dailyTotals[e.date.day - 1] += e.amount;
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(
                total: total,
                count: thisMonth.length,
                avgPerDay: avgPerDay,
                dailyTotals: dailyTotals,
              ),
              const SizedBox(height: 24),

              // Pie chart
              Text('Spending by category', style: text.titleMedium),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: byCategory.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Add an expense to see your chart.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : CategoryPieChart(totals: byCategory),
                ),
              ),
              const SizedBox(height: 24),

              // Recent expenses
              Text('Recent expenses', style: text.titleMedium),
              const SizedBox(height: 8),
              if (all.isEmpty)
                const EmptyState(
                  icon: Icons.savings_outlined,
                  title: 'No expenses yet',
                  message: 'Tap Add to record your first expense.',
                )
              else
                ...all.take(5).map(
                      (e) => ExpenseTile(expense: e, onTap: () => _openEdit(e)),
                    ),
            ],
          );
        },
      ),
    );
  }
}

/// The big gradient card at the top.
class _SummaryCard extends StatelessWidget {
  final double total;
  final int count;
  final double avgPerDay;
  final List<double> dailyTotals;

  const _SummaryCard({
    required this.total,
    required this.count,
    required this.avgPerDay,
    required this.dailyTotals,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final month = DateFormat('MMMM').format(DateTime.now());
    final onCard = colors.onPrimary;

    return Container(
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
          Text('Spent in $month',
              style: text.bodyMedium?.copyWith(color: onCard)),
          const SizedBox(height: 8),
          Text(
            formatMoney(total),
            style: text.headlineLarge?.copyWith(
              color: onCard,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _MiniStat(label: 'Transactions', value: '$count', color: onCard),
              const SizedBox(width: 24),
              _MiniStat(
                label: 'Avg / day',
                value: formatMoney(avgPerDay.roundToDouble()),
                color: onCard,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ForecastLine(dailyTotals: dailyTotals, color: onCard),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: text.bodySmall?.copyWith(color: color.withValues(alpha: 0.85))),
        Text(value,
            style: text.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

/// Asks our ML model for the month-end forecast.
/// Re-asks automatically whenever the spending changes.
class _ForecastLine extends StatefulWidget {
  final List<double> dailyTotals;
  final Color color;

  const _ForecastLine({required this.dailyTotals, required this.color});

  @override
  State<_ForecastLine> createState() => _ForecastLineState();
}

class _ForecastLineState extends State<_ForecastLine> {
  double? _predicted;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _ForecastLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only ask again if the numbers actually changed
    if (!listEquals(oldWidget.dailyTotals, widget.dailyTotals)) _load();
  }

  Future<void> _load() async {
    if (widget.dailyTotals.every((v) => v == 0)) {
      _predicted = null;
      _failed = false;
      return;
    }
    setState(() => _loading = true);
    try {
      final now = DateTime.now();
      final p = await apiService.forecast(
        widget.dailyTotals,
        now.year,
        now.month,
      );
      if (!mounted) return;
      setState(() {
        _predicted = p;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: widget.color.withValues(alpha: 0.9));

    final String message;
    if (_loading) {
      message = '🤖 AI is forecasting your month...';
    } else if (_failed) {
      message = '🤖 Forecast unavailable (server offline)';
    } else if (_predicted != null) {
      message =
          '🤖 AI forecast: ${formatMoney(_predicted!.roundToDouble())} by month end';
    } else {
      message = '🤖 Add expenses to see an AI forecast';
    }

    return Text(message, style: style);
  }
}