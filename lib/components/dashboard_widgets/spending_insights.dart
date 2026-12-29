import 'package:expense_manager/components/dashboard_widgets/dashboard_widget.dart';
import 'package:expense_manager/data/spending_insights.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class SpendingInsights extends DashboardWidget {
  @override
  Widget getWidget() => const _SpendingInsightsContent();
}

class _SpendingInsightsContent extends StatelessWidget {
  const _SpendingInsightsContent();

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final result = generateSpendingInsights(
      transactions: expenseProvider.expenses,
      historicalTransactions: expenseProvider.allExpenses,
      categoryTypes: {
        for (final category in expenseProvider.categoryOptions)
          category: expenseProvider.isIncome(category)
      },
      rangeStart: expenseProvider.selectedRangeStart,
      rangeEnd: expenseProvider.selectedRangeEnd,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!result.hasComparison)
              const Text(
                'Two complete months in the selected period are needed to '
                'show insights.',
              )
            else if (result.insights.isEmpty)
              Text(
                'No notable differences between '
                '${_monthLabel(result.previousMonth!)} and '
                '${_monthLabel(result.currentMonth!)}.',
              )
            else
              for (final insight in result.insights)
                _InsightRow(
                  insight: insight,
                  currencyProvider: currencyProvider,
                ),
          ],
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.insight,
    required this.currencyProvider,
  });

  final SpendingInsight insight;
  final CurrencyProvider currencyProvider;

  @override
  Widget build(BuildContext context) {
    final description = switch (insight.type) {
      SpendingInsightType.transactionCount =>
        'You recorded ${insight.currentCount} expense transactions in '
            '${_monthLabel(insight.currentMonth)}, compared with '
            '${insight.previousCount} in ${_monthLabel(insight.previousMonth)}.',
      SpendingInsightType.medianPurchaseSize => 'Median purchase size was '
          '${currencyProvider.format(insight.currentMedian!)} in '
          '${_monthLabel(insight.currentMonth)}, compared with '
          '${currencyProvider.format(insight.previousMedian!)} in '
          '${_monthLabel(insight.previousMonth)}.',
      SpendingInsightType.leadingCategory =>
        'Your largest expense category changed from '
            '${insight.previousCategory} in ${_monthLabel(insight.previousMonth)} '
            'to ${insight.currentCategory} in '
            '${_monthLabel(insight.currentMonth)}.',
      SpendingInsightType.yearOverYearExpense =>
        'Expenses were ${_yearOverYearChange(insight)} in '
            '${_monthLabel(insight.currentMonth)} compared with '
            '${_monthLabel(insight.previousMonth)} '
            '(${currencyProvider.format(insight.currentTotal!)} vs '
            '${currencyProvider.format(insight.previousTotal!)}).',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _iconFor(insight.type),
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(description)),
        ],
      ),
    );
  }

  IconData _iconFor(SpendingInsightType type) => switch (type) {
        SpendingInsightType.transactionCount => Icons.receipt_long,
        SpendingInsightType.medianPurchaseSize => Icons.shopping_bag_outlined,
        SpendingInsightType.leadingCategory => Icons.swap_horiz,
        SpendingInsightType.yearOverYearExpense => Icons.calendar_month,
      };
}

String _monthLabel(DateTime month) => DateFormat('MMMM yyyy').format(month);

String _yearOverYearChange(SpendingInsight insight) {
  final currentTotal = insight.currentTotal!;
  final previousTotal = insight.previousTotal!;
  final percentChange =
      ((currentTotal - previousTotal).abs() / previousTotal * 100).round();
  final direction = currentTotal > previousTotal ? 'higher' : 'lower';
  return '$percentChange% $direction';
}
