import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/category_colors.dart';
import '../../models/database_provider.dart';

class TotalChart extends StatefulWidget {
  const TotalChart({super.key});

  @override
  State<TotalChart> createState() => _TotalChartState();
}

class _TotalChartState extends State<TotalChart> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (_, db, __) {
        final categories = db.categories.toList();
        final chartColors = categoryChartColorsForCount(categories.length);
        final total = db.calculateTotalExpenses();
        final selectedIndex = categories.indexWhere(
            (category) => category.title == _selectedCategory);
        final selected = selectedIndex < 0 ? null : categories[selectedIndex];
        final centerTotal = selected?.totalAmount ?? total;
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
                                sectionsSpace: 0,
                                pieTouchData: PieTouchData(
                                  touchCallback: (event, response) {
                                    final index = response
                                            ?.touchedSection
                                            ?.touchedSectionIndex ??
                                        -1;
                                    final title = index >= 0 &&
                                            index < categories.length
                                        ? categories[index].title
                                        : null;
                                    if (title != null) {
                                      if (_selectedCategory != title &&
                                          mounted) {
                                        setState(
                                            () => _selectedCategory = title);
                                      }
                                    } else if ((event is FlTapUpEvent ||
                                            event is FlTapCancelEvent ||
                                            event is FlPointerExitEvent) &&
                                        _selectedCategory != null &&
                                        mounted) {
                                      setState(
                                          () => _selectedCategory = null);
                                    }
                                  },
                                ),
                                sections: categories
                                    .asMap()
                                    .entries
                                    .map(
                                      (entry) => PieChartSectionData(
                                        value: total == 0
                                            ? 1
                                            : entry.value.totalAmount,
                                        color: chartColors[entry.key],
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
                                SizedBox(
                                  width: constraints.maxWidth * .72,
                                  child: Text(
                                    selected?.title.toUpperCase() ??
                                        'TOTAL SPENT',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10,
                                      letterSpacing: 1.4,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurfaceVariant,
                                    ),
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
                                      ).format(centerTotal),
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
                          physics: const BouncingScrollPhysics(),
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
                            final color = chartColors[index];

                            return InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => setState(
                                  () => _selectedCategory = category.title),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                color.withValues(alpha: .45),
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
                                ),
                              ),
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
