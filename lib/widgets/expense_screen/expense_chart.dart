import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/database_provider.dart';
import '../../models/expense.dart';

enum _ExpenseChartType { bar, line }

enum _ChartPeriod { week, month, year }

class ExpenseChart extends StatefulWidget {
  final String category;

  const ExpenseChart(this.category, {super.key});

  @override
  State<ExpenseChart> createState() => _ExpenseChartState();
}

class _ExpenseChartState extends State<ExpenseChart> {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: 'Ksh ',
    decimalDigits: 0,
  );

  late DateTime _anchorDate;
  _ExpenseChartType _chartType = _ExpenseChartType.bar;
  _ChartPeriod _period = _ChartPeriod.week;

  @override
  void initState() {
    super.initState();
    _anchorDate = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (_, db, __) {
        final rangeStart = _periodStart(_anchorDate, _period);
        final amounts = _amountsForPeriod(db.expenses, rangeStart, _period);
        final total = amounts.fold<double>(0, (sum, value) => sum + value);
        final maxAmount = amounts.fold<double>(
            0, (maximum, value) => math.max(maximum, value));
        final chartMax = _chartUpperBound(maxAmount);
        final scheme = Theme.of(context).colorScheme;
        final currentPeriodStart = _periodStart(DateTime.now(), _period);
        final canGoForward = rangeStart.isBefore(currentPeriodStart);

        return LayoutBuilder(
          builder: (context, constraints) {
            final titles = _buildTitles(context, chartMax, amounts.length);
            final chart = _chartType == _ExpenseChartType.bar
                ? BarChart(
                    _buildBarChartData(
                      amounts,
                      chartMax,
                      titles,
                      scheme,
                    ),
                  )
                : LineChart(
                    _buildLineChartData(
                      amounts,
                      chartMax,
                      titles,
                      scheme,
                    ),
                  );
            final activePeriods = amounts.where((amount) => amount > 0).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous ${_period.name}',
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints.tightFor(width: 32, height: 32),
                      padding: EdgeInsets.zero,
                      onPressed: () => _changePeriod(-1),
                      icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    ),
                    Expanded(
                      child: Text(
                        _periodTitle(rangeStart),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '$activePeriods/${amounts.length} active',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next ${_period.name}',
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints.tightFor(width: 32, height: 32),
                      padding: EdgeInsets.zero,
                      onPressed: canGoForward ? () => _changePeriod(1) : null,
                      icon: const Icon(Icons.chevron_right_rounded, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildPeriodSelector(scheme),
                    _buildChartTypeSelector(scheme),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_periodUnitLabel spend (Ksh)',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _horizontalAxisLabel,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: chart,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$_periodTotalLabel: ${_currencyFormat.format(total)}',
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

  String get _periodUnitLabel => switch (_period) {
        _ChartPeriod.week => 'Daily',
        _ChartPeriod.month => 'Weekly',
        _ChartPeriod.year => 'Monthly',
      };

  String get _horizontalAxisLabel => switch (_period) {
        _ChartPeriod.week => 'Day of week',
        _ChartPeriod.month => 'Week of month',
        _ChartPeriod.year => 'Month',
      };

  String get _periodTotalLabel => switch (_period) {
        _ChartPeriod.week => 'Weekly total',
        _ChartPeriod.month => 'Monthly total',
        _ChartPeriod.year => 'Yearly total',
      };

  Widget _buildPeriodSelector(ColorScheme scheme) {
    return Container(
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .55),
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _ChartPeriod.values.map((period) {
          final selected = _period == period;
          return InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _period = period),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    selected ? scheme.secondaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                switch (period) {
                  _ChartPeriod.week => 'Week',
                  _ChartPeriod.month => 'Month',
                  _ChartPeriod.year => 'Year',
                },
                style: TextStyle(
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChartTypeSelector(ColorScheme scheme) {
    return Container(
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .55),
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildChartTypeButton(
            scheme,
            type: _ExpenseChartType.bar,
            icon: Icons.bar_chart_rounded,
            tooltip: 'Bar chart',
          ),
          _buildChartTypeButton(
            scheme,
            type: _ExpenseChartType.line,
            icon: Icons.show_chart_rounded,
            tooltip: 'Line chart',
          ),
        ],
      ),
    );
  }

  Widget _buildChartTypeButton(
    ColorScheme scheme, {
    required _ExpenseChartType type,
    required IconData icon,
    required String tooltip,
  }) {
    final selected = _chartType == type;
    return Semantics(
      button: true,
      selected: selected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _chartType = type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 30,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? scheme.secondaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 18,
              color: selected
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  void _changePeriod(int amount) {
    setState(() {
      switch (_period) {
        case _ChartPeriod.week:
          _anchorDate = _anchorDate.add(Duration(days: 7 * amount));
        case _ChartPeriod.month:
          _anchorDate = _shiftMonths(_anchorDate, amount);
        case _ChartPeriod.year:
          _anchorDate = _shiftMonths(_anchorDate, 12 * amount);
      }
    });
  }

  List<double> _amountsForPeriod(
    Iterable<Expense> expenses,
    DateTime rangeStart,
    _ChartPeriod period,
  ) {
    final categoryExpenses = expenses
        .where((expense) => expense.category == widget.category)
        .toList();

    switch (period) {
      case _ChartPeriod.week:
        return List<double>.generate(7, (index) {
          final day = rangeStart.add(Duration(days: index));
          return categoryExpenses
              .where((expense) =>
                  expense.date.year == day.year &&
                  expense.date.month == day.month &&
                  expense.date.day == day.day)
              .fold<double>(0, (sum, expense) => sum + expense.amount);
        });
      case _ChartPeriod.month:
        final weeklyTotals = List<double>.filled(4, 0);
        for (final expense in categoryExpenses) {
          if (expense.date.year != rangeStart.year ||
              expense.date.month != rangeStart.month) {
            continue;
          }

          // Keep the month in four buckets; days 22 through month-end share
          // the final bucket, including day 30 or 31.
          final weekIndex = math.min((expense.date.day - 1) ~/ 7, 3);
          weeklyTotals[weekIndex] += expense.amount;
        }
        return weeklyTotals;
      case _ChartPeriod.year:
        final monthlyTotals = List<double>.filled(12, 0);
        for (final expense in categoryExpenses) {
          if (expense.date.year == rangeStart.year) {
            monthlyTotals[expense.date.month - 1] += expense.amount;
          }
        }
        return monthlyTotals;
    }
  }

  FlTitlesData _buildTitles(
    BuildContext context,
    double chartMax,
    int periodCount,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final interval = chartMax / 4;
    return FlTitlesData(
      topTitles: const AxisTitles(
        sideTitles: SideTitles(showTitles: false),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 42,
          interval: interval,
          getTitlesWidget: (value, meta) => Text(
            _shortAmount(value, interval),
            style: TextStyle(
              fontSize: 9,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      rightTitles: const AxisTitles(
        sideTitles: SideTitles(showTitles: false),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 26,
          getTitlesWidget: (value, meta) {
            if ((value - value.round()).abs() > 0.01 ||
                value < 0 ||
                value >= periodCount) {
              return const SizedBox.shrink();
            }
            return Text(
              _periodTickLabel(value.toInt()),
              style: TextStyle(
                fontSize: _period == _ChartPeriod.year ? 9 : 10,
                color: scheme.onSurfaceVariant,
              ),
            );
          },
        ),
      ),
    );
  }

  String _periodTickLabel(int index) {
    return switch (_period) {
      _ChartPeriod.week => DateFormat('E').format(
          _periodStart(_anchorDate, _ChartPeriod.week)
              .add(Duration(days: index))),
      _ChartPeriod.month => 'W${index + 1}',
      _ChartPeriod.year =>
        DateFormat('MMM').format(DateTime(_anchorDate.year, index + 1)),
    };
  }

  String _periodTitle(DateTime rangeStart) {
    return switch (_period) {
      _ChartPeriod.week => '${DateFormat('d MMM').format(rangeStart)} – '
          '${DateFormat('d MMM').format(rangeStart.add(const Duration(days: 6)))}',
      _ChartPeriod.month => DateFormat('MMMM yyyy').format(rangeStart),
      _ChartPeriod.year => rangeStart.year.toString(),
    };
  }

  BarChartData _buildBarChartData(
    List<double> amounts,
    double chartMax,
    FlTitlesData titles,
    ColorScheme scheme,
  ) {
    final accentColor = scheme.secondary;
    return BarChartData(
      minY: 0,
      maxY: chartMax,
      alignment: BarChartAlignment.spaceAround,
      gridData: _buildGridData(chartMax, scheme),
      borderData: FlBorderData(show: false),
      titlesData: titles,
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          tooltipMargin: 8,
          tooltipBorderRadius: BorderRadius.circular(10),
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            return BarTooltipItem(
              '${_tooltipPeriodLabel(group.x)}\n'
              '${_currencyFormat.format(rod.toY)}',
              TextStyle(
                color: scheme.onSecondary,
                fontWeight: FontWeight.w700,
              ),
            );
          },
        ),
      ),
      barGroups: amounts.asMap().entries.map((entry) {
        return BarChartGroupData(
          x: entry.key,
          barRods: [
            BarChartRodData(
              toY: entry.value,
              width: _barWidth,
              borderRadius: BorderRadius.circular(6),
              color: accentColor,
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: chartMax,
                color: scheme.surfaceContainerHighest.withValues(alpha: .55),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  LineChartData _buildLineChartData(
    List<double> amounts,
    double chartMax,
    FlTitlesData titles,
    ColorScheme scheme,
  ) {
    final accentColor = scheme.secondary;
    return LineChartData(
      minX: 0,
      maxX: (amounts.length - 1).toDouble(),
      minY: 0,
      maxY: chartMax,
      gridData: _buildGridData(chartMax, scheme),
      borderData: FlBorderData(show: false),
      titlesData: titles,
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          tooltipMargin: 8,
          tooltipBorderRadius: BorderRadius.circular(10),
          getTooltipItems: (spots) => spots.map((spot) {
            return LineTooltipItem(
              '${_tooltipPeriodLabel(spot.x.toInt())}\n'
              '${_currencyFormat.format(spot.y)}',
              TextStyle(
                color: scheme.onSecondary,
                fontWeight: FontWeight.w700,
              ),
            );
          }).toList(),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: amounts.asMap().entries.map((entry) {
            return FlSpot(entry.key.toDouble(), entry.value);
          }).toList(),
          isCurved: true,
          curveSmoothness: 0.25,
          preventCurveOverShooting: true,
          color: accentColor,
          barWidth: 3,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            color: accentColor.withValues(alpha: .12),
          ),
        ),
      ],
    );
  }

  String _tooltipPeriodLabel(int index) {
    switch (_period) {
      case _ChartPeriod.week:
        final date = _periodStart(_anchorDate, _ChartPeriod.week)
            .add(Duration(days: index));
        return DateFormat('EEE, d MMM').format(date);
      case _ChartPeriod.month:
        final rangeStart = _periodStart(_anchorDate, _ChartPeriod.month);
        final daysInMonth =
            DateTime(rangeStart.year, rangeStart.month + 1, 0).day;
        final firstDay = index * 7 + 1;
        final lastDay =
            index == 3 ? daysInMonth : math.min(firstDay + 6, daysInMonth);
        final first = DateTime(rangeStart.year, rangeStart.month, firstDay);
        final last = DateTime(rangeStart.year, rangeStart.month, lastDay);
        return 'Week ${index + 1}, ${DateFormat('d').format(first)}–'
            '${DateFormat('d MMM').format(last)}';
      case _ChartPeriod.year:
        return DateFormat('MMMM yyyy')
            .format(DateTime(_anchorDate.year, index + 1));
    }
  }

  double get _barWidth => switch (_period) {
        _ChartPeriod.week => 14,
        _ChartPeriod.month => 24,
        _ChartPeriod.year => 10,
      };

  FlGridData _buildGridData(double chartMax, ColorScheme scheme) {
    return FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: chartMax / 4,
      getDrawingHorizontalLine: (_) => FlLine(
        color: scheme.outlineVariant.withValues(alpha: .35),
        strokeWidth: 1,
      ),
    );
  }

  static DateTime _periodStart(DateTime date, _ChartPeriod period) {
    return switch (period) {
      _ChartPeriod.week =>
        DateTime(date.year, date.month, date.day - date.weekday + 1),
      _ChartPeriod.month => DateTime(date.year, date.month),
      _ChartPeriod.year => DateTime(date.year),
    };
  }

  static DateTime _shiftMonths(DateTime date, int months) {
    final monthStart = DateTime(date.year, date.month + months);
    final lastDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    return DateTime(
      monthStart.year,
      monthStart.month,
      math.min(date.day, lastDay),
    );
  }

  static double _chartUpperBound(double maxAmount) {
    if (maxAmount <= 0) return 100;

    final magnitude =
        math.pow(10, (math.log(maxAmount) / math.ln10).floor()).toDouble();
    final scaled = maxAmount / magnitude;
    final niceStep = scaled <= 1
        ? 1
        : scaled <= 2
            ? 2
            : scaled <= 5
                ? 5
                : 10;
    return niceStep * magnitude;
  }

  static String _shortAmount(double value, double interval) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}m';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
    final decimalPlaces = interval >= 1
        ? 0
        : interval >= 0.1
            ? 1
            : 2;
    return value.toStringAsFixed(decimalPlaces);
  }
}
