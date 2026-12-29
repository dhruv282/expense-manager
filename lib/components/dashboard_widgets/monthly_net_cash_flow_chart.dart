import 'package:expense_manager/components/dashboard_widgets/dashboard_widget.dart';
import 'package:expense_manager/data/monthly_cash_flow.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class MonthlyNetCashFlowChart extends DashboardWidget {
  @override
  Widget getWidget() => const _MonthlyNetCashFlowChartContent();
}

class _MonthlyNetCashFlowChartContent extends StatelessWidget {
  const _MonthlyNetCashFlowChartContent();

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final monthlyCashFlow = aggregateMonthlyCashFlow(
      expenseProvider.expenses,
      {
        for (final category in expenseProvider.categoryOptions)
          category: expenseProvider.isIncome(category)
      },
    );

    if (monthlyCashFlow.isEmpty) {
      return const Card(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child:
                Text('No transaction data available for the selected period'),
          ),
        ),
      );
    }

    final minAmount = monthlyCashFlow
        .map((month) => month.netAmount)
        .reduce((a, b) => a < b ? a : b);
    final maxAmount = monthlyCashFlow
        .map((month) => month.netAmount)
        .reduce((a, b) => a > b ? a : b);
    final valueRange = maxAmount - minAmount;
    final padding = valueRange == 0 ? maxAmount.abs() * 0.1 : valueRange * 0.1;
    final minY = minAmount < 0 ? minAmount - padding : 0.0;
    final maxY = maxAmount > 0 ? maxAmount + padding : 0.0;
    final interval = (monthlyCashFlow.length / 4).ceil().clamp(1, 1000000);
    final spansMultipleYears =
        monthlyCashFlow.first.month.year != monthlyCashFlow.last.month.year;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: LineChart(
          LineChartData(
            minY: minY,
            maxY: maxY <= minY ? minY + 1 : maxY,
            gridData: const FlGridData(
              show: true,
              drawVerticalLine: false,
            ),
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                HorizontalLine(
                  y: 0,
                  color: Theme.of(context).colorScheme.outline,
                  strokeWidth: 1.5,
                  dashArray: [6, 4],
                ),
              ],
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: interval.toDouble(),
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= monthlyCashFlow.length) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      space: 4,
                      child: Text(
                        DateFormat(spansMultipleYears ? 'MMM yy' : 'MMM')
                            .format(monthlyCashFlow[index].month),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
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
                  reservedSize: 48,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text(
                      currencyProvider.formatCompact(value),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var index = 0; index < monthlyCashFlow.length; index++)
                    FlSpot(
                      index.toDouble(),
                      monthlyCashFlow[index].netAmount,
                    ),
                ],
                color: Theme.of(context).colorScheme.primary,
                barWidth: 3,
                dotData: const FlDotData(show: true),
              ),
            ],
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) =>
                    Theme.of(context).colorScheme.secondaryContainer,
                getTooltipItems: (touchedSpots) => [
                  for (final spot in touchedSpots)
                    if (spot.x.toInt() >= 0 &&
                        spot.x.toInt() < monthlyCashFlow.length)
                      LineTooltipItem(
                        '${DateFormat('MMMM yyyy').format(monthlyCashFlow[spot.x.toInt()].month)}\n'
                        'Net cash flow: ${currencyProvider.format(spot.y)}',
                        TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    else
                      null,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
