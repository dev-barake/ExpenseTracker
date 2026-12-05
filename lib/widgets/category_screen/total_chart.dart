import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/database_provider.dart';

class TotalChart extends StatelessWidget {
  const TotalChart({super.key});

  static const _chartColors = <Color>[
    Color(0xff00c2d7),
    Color(0xff8b5cf6),
    Color(0xffffa62b),
    Color(0xff35d07f),
    Color(0xffff5d8f),
    Color(0xff4f8cff),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (_, db, __) {
        final categories = db.categories.take(6).toList();
        final total = db.calculateTotalExpenses();
        final scheme = Theme.of(context).colorScheme;

        return LayoutBuilder(
          builder: (context, constraints) {
            final chartHeight = constraints.maxHeight > 0
                ? (constraints.maxHeight * .62).clamp(180.0, 220.0)
                : 170.0;

            return Column(
              children: [
                SizedBox(
                  height: chartHeight,
                  child: categories.isEmpty
                      ? Center(
                          child: Text(
                            'No expenses recorded yet',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        )
                      : Stack(
                          alignment: Alignment.center,
                          children: [
                            PieChart(
                              PieChartData(
                                centerSpaceRadius: 62,
                                sectionsSpace: 3,
                                sections: categories
                                    .asMap()
                                    .entries
                                    .map(
                                      (entry) => PieChartSectionData(
                                        value: total == 0
                                            ? 1
                                            : entry.value.totalAmount,
                                        color: _chartColors[
                                            entry.key % _chartColors.length],
                                        radius: 31,
                                        showTitle: false,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'TOTAL SPENT',
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: constraints.maxWidth * .72,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      NumberFormat.currency(
                                        locale: 'en_IN',
                                        symbol: 'Ksh ',
                                        decimalDigits: 0,
                                      ).format(total),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: categories.isEmpty
                      ? const SizedBox.shrink()
                      : GridView.builder(
                          padding: EdgeInsets.zero,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: categories.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 5,
                            mainAxisExtent: 30,
                          ),
                          itemBuilder: (_, index) {
                            final category = categories[index];
                            final percentage = total == 0
                                ? 0.0
                                : (category.totalAmount / total) * 100;
                            final color =
                                _chartColors[index % _chartColors.length];

                            return Row(
                              children: [
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withValues(alpha: .45),
                                        blurRadius: 7,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    category.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${percentage.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
