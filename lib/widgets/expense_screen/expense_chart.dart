import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/database_provider.dart';

class ExpenseChart extends StatelessWidget {
  final String category;

  const ExpenseChart(this.category, {super.key});

  static const _accentColors = <Color>[
    Color(0xff00c2d7),
    Color(0xff8b5cf6),
    Color(0xffffa62b),
    Color(0xff35d07f),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (_, db, __) {
        final now = DateTime.now();
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final records = db.expenses.where((e) => e.category == category);
        final amounts = List<double>.generate(daysInMonth, (index) {
          final day = index + 1;
          return records
              .where((e) =>
                  e.date.year == now.year &&
                  e.date.month == now.month &&
                  e.date.day == day)
              .fold<double>(0, (sum, e) => sum + e.amount);
        });
        final monthTotal = amounts.fold<double>(0, (sum, value) => sum + value);
        final maxAmount = amounts.fold<double>(
            0, (maximum, value) => math.max(maximum, value));
        final chartMax = maxAmount == 0 ? 100.0 : maxAmount * 1.25;
        final scheme = Theme.of(context).colorScheme;

        return LayoutBuilder(
          builder: (context, constraints) {
            final chartWidth =
                math.max(constraints.maxWidth, daysInMonth * 22.0);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat('MMMM yyyy').format(now),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${amounts.where((amount) => amount > 0).length} active days',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: chartWidth,
                      child: BarChart(
                        BarChartData(
                          minY: 0,
                          maxY: chartMax,
                          alignment: BarChartAlignment.spaceAround,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: chartMax / 4,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color:
                                  scheme.outlineVariant.withValues(alpha: .35),
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 42,
                                interval: chartMax / 4,
                                getTitlesWidget: (value, meta) => Text(
                                  _shortAmount(value),
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 26,
                                getTitlesWidget: (value, meta) {
                                  final day = value.toInt() + 1;
                                  if (day > daysInMonth ||
                                      (day != 1 &&
                                          day != daysInMonth &&
                                          day % 5 != 0)) {
                                    return const SizedBox.shrink();
                                  }
                                  return Text(
                                    '$day',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: amounts.asMap().entries.map((entry) {
                            final color =
                                _accentColors[entry.key % _accentColors.length];
                            return BarChartGroupData(
                              x: entry.key,
                              barRods: [
                                BarChartRodData(
                                  toY: entry.value,
                                  width: 10,
                                  borderRadius: BorderRadius.circular(6),
                                  color: color,
                                  backDrawRodData: BackgroundBarChartRodData(
                                    show: true,
                                    toY: chartMax,
                                    color: scheme.surfaceContainerHighest
                                        .withValues(alpha: .55),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'This month: ${NumberFormat.currency(locale: 'en_IN', symbol: 'Ksh ', decimalDigits: 0).format(monthTotal)}',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static String _shortAmount(double value) {
    if (value >= 1000000) return 'K${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return 'K${(value / 1000).toStringAsFixed(1)}k';
    return value.toStringAsFixed(0);
  }
}
