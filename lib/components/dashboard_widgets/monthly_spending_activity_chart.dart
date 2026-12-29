import 'package:expense_manager/components/dashboard_widgets/dashboard_widget.dart';
import 'package:expense_manager/data/monthly_spending_activity.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class MonthlySpendingActivityChart extends DashboardWidget {
  @override
  Widget getWidget() => const _MonthlySpendingActivityChartContent();
}

class _MonthlySpendingActivityChartContent extends StatelessWidget {
  const _MonthlySpendingActivityChartContent();

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final monthlyActivity = aggregateMonthlySpendingActivity(
      expenseProvider.expenses,
      {
        for (final category in expenseProvider.categoryOptions)
          category: expenseProvider.isIncome(category)
      },
    );

    if (monthlyActivity.isEmpty) {
      return const Card(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('No expense data available for the selected period'),
          ),
        ),
      );
    }

    final spansMultipleYears =
        monthlyActivity.first.month.year != monthlyActivity.last.month.year;
    final monthLabelFormat = spansMultipleYears ? 'MMM yy' : 'MMM';
    final monthInterval = (monthlyActivity.length / 4).ceil().clamp(1, 1000000);
    final maxPurchaseCount = monthlyActivity
        .map((month) => month.purchaseCount)
        .reduce((a, b) => a > b ? a : b);
    final maxMedianSize = monthlyActivity
        .map((month) => month.medianPurchaseSize ?? 0)
        .reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Expanded(
              child: _MonthlyMetricChart(
                title: 'Expense transactions',
                months: monthlyActivity,
                monthLabelFormat: monthLabelFormat,
                monthInterval: monthInterval,
                maxValue: maxPurchaseCount.toDouble(),
                yAxisInterval: (maxPurchaseCount / 3).ceil().toDouble(),
                valueForMonth: (month) => month.purchaseCount.toDouble(),
                formatValue: (value) => value.toInt().toString(),
                formatTooltipValue: (month) =>
                    '${month.purchaseCount} transactions',
              ),
            ),
            const Divider(height: 12),
            Expanded(
              child: _MonthlyMetricChart(
                title: 'Median purchase size',
                months: monthlyActivity,
                monthLabelFormat: monthLabelFormat,
                monthInterval: monthInterval,
                maxValue: maxMedianSize,
                yAxisInterval: maxMedianSize == 0 ? 1 : maxMedianSize / 3,
                valueForMonth: (month) => month.medianPurchaseSize ?? 0,
                formatValue: currencyProvider.formatCompact,
                formatTooltipValue: (month) => month.medianPurchaseSize == null
                    ? 'No purchases'
                    : currencyProvider.format(month.medianPurchaseSize!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyMetricChart extends StatelessWidget {
  const _MonthlyMetricChart({
    required this.title,
    required this.months,
    required this.monthLabelFormat,
    required this.monthInterval,
    required this.maxValue,
    required this.yAxisInterval,
    required this.valueForMonth,
    required this.formatValue,
    required this.formatTooltipValue,
  });

  final String title;
  final List<MonthlySpendingActivity> months;
  final String monthLabelFormat;
  final int monthInterval;
  final double maxValue;
  final double yAxisInterval;
  final double Function(MonthlySpendingActivity) valueForMonth;
  final String Function(double) formatValue;
  final String Function(MonthlySpendingActivity) formatTooltipValue;

  @override
  Widget build(BuildContext context) {
    final maxY = maxValue == 0 ? 1.0 : maxValue * 1.15;
    final tooltipBackgroundColor =
        Theme.of(context).colorScheme.secondaryContainer;
    final tooltipTextColor = Theme.of(context).colorScheme.onSecondaryContainer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        Expanded(
          child: BarChart(
            BarChartData(
              minY: 0,
              maxY: maxY,
              gridData: const FlGridData(
                show: true,
                drawVerticalLine: false,
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: monthInterval.toDouble(),
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= months.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        space: 4,
                        child: Text(
                          DateFormat(monthLabelFormat)
                              .format(months[index].month),
                          style: const TextStyle(fontSize: 9),
                        ),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: yAxisInterval,
                    reservedSize: 48,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        formatValue(value),
                        style: const TextStyle(fontSize: 9),
                      ),
                    ),
                  ),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              barGroups: [
                for (var index = 0; index < months.length; index++)
                  BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: valueForMonth(months[index]),
                        color: Theme.of(context).colorScheme.primary,
                        width: 10,
                        borderRadius: BorderRadius.zero,
                      ),
                    ],
                  ),
              ],
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => tooltipBackgroundColor,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    if (groupIndex < 0 || groupIndex >= months.length) {
                      return null;
                    }
                    final month = months[groupIndex];
                    return BarTooltipItem(
                      '${DateFormat('MMMM yyyy').format(month.month)}\n'
                      '${formatTooltipValue(month)}',
                      TextStyle(
                        color: tooltipTextColor,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
