import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/formatters.dart';

/// Donut chart + legend showing spending per category.
class CategoryPieChart extends StatelessWidget {
  final Map<String, double> totals; // e.g. {"Food": 1200, "Transport": 800}

  const CategoryPieChart({super.key, required this.totals});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final grandTotal = totals.values.fold<double>(0, (a, b) => a + b);

    // Biggest category first
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 45,
              sections: entries.map((e) {
                final cat = categoryByName(e.key);
                final percent = e.value / grandTotal * 100;
                return PieChartSectionData(
                  value: e.value,
                  color: cat.color,
                  radius: 55,
                  // Hide labels on very small slices
                  title: percent >= 8 ? '${percent.toStringAsFixed(0)}%' : '',
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Legend
        ...entries.map((e) {
          final cat = categoryByName(e.key);
          final percent = e.value / grandTotal * 100;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(cat.icon, size: 18, color: cat.color),
                const SizedBox(width: 8),
                Expanded(child: Text(cat.name)),
                Text(
               percent > 0 && percent < 1 ? '<1%' : '${percent.toStringAsFixed(0)}%',
                style: text.bodySmall,
                  ),
                const SizedBox(width: 12),
                Text(
                  formatMoney(e.value),
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}