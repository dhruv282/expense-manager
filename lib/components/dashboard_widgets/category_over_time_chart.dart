import 'package:expense_manager/components/dashboard_widgets/dashboard_widget.dart';
import 'package:expense_manager/data/monthly_category_totals.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CategoryOverTimeChart extends DashboardWidget {
  @override
  Widget getWidget() => const _CategoryOverTimeChartContent();
}

class _CategoryOverTimeChartContent extends StatefulWidget {
  const _CategoryOverTimeChartContent();

  @override
  State<_CategoryOverTimeChartContent> createState() =>
      _CategoryOverTimeChartContentState();
}

class _CategoryOverTimeChartContentState
    extends State<_CategoryOverTimeChartContent> {
  final Set<String> _hiddenCategories = {};

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final monthlyTotals = aggregateMonthlyExpenseTotals(
      expenseProvider.expenses,
      {
        for (final category in expenseProvider.categoryOptions)
          category: expenseProvider.isIncome(category)
      },
    );

    if (monthlyTotals.isEmpty) {
      return const Card(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('No expense data available for the selected period'),
          ),
        ),
      );
    }

    final categories = monthlyTotals.first.totals.keys.toList();
    final categoryColors = {
      for (var i = 0; i < categories.length; i++)
        categories[i]: Colors.primaries[i % Colors.primaries.length],
    };
    final visibleCategories = categories
        .where((category) => !_hiddenCategories.contains(category))
        .toList();
    final visibleCategorySet = visibleCategories.toSet();
    final largestNegativeTotal = monthlyTotals
        .map((month) => month.totals.entries
            .where((entry) =>
                visibleCategorySet.contains(entry.key) && entry.value < 0)
            .fold(0.0, (total, entry) => total + entry.value))
        .fold(0.0, (lowest, total) => total < lowest ? total : lowest);
    final interval = (monthlyTotals.length / 4).ceil().clamp(1, 1000000);
    final spansMultipleYears =
        monthlyTotals.first.month.year != monthlyTotals.last.month.year;
    final monthLabelFormat = spansMultipleYears ? 'MMM yy' : 'MMM';
    final tooltipBackgroundColor =
        Theme.of(context).colorScheme.secondaryContainer;
    final tooltipTextColor = Theme.of(context).colorScheme.onSecondaryContainer;
    final theme = Theme.of(context);
    final selectedAccent = theme.brightness == Brightness.dark
        ? Colors.lightGreenAccent
        : Colors.green.shade700;
    final checkColor =
        theme.brightness == Brightness.dark ? Colors.black87 : Colors.white;
    final tooltipCategoryColors = {
      for (final category in categories)
        category: _ensureTooltipContrast(
          categoryColors[category]!,
          tooltipBackgroundColor,
          tooltipTextColor,
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Expanded(
              child: visibleCategories.isEmpty
                  ? const Center(
                      child: Text('Select at least one category to display'),
                    )
                  : BarChart(
                      BarChartData(
                        minY: largestNegativeTotal < 0
                            ? largestNegativeTotal * 1.1
                            : 0,
                        gridData: const FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: interval.toDouble(),
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 ||
                                    index >= monthlyTotals.length) {
                                  return const SizedBox.shrink();
                                }
                                return SideTitleWidget(
                                  meta: meta,
                                  space: 4,
                                  child: Text(
                                    DateFormat(monthLabelFormat)
                                        .format(monthlyTotals[index].month),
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
                              reservedSize: 44,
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
                        barGroups: [
                          for (var monthIndex = 0;
                              monthIndex < monthlyTotals.length;
                              monthIndex++)
                            _buildMonthBar(
                              monthIndex,
                              monthlyTotals[monthIndex],
                              visibleCategories,
                              categoryColors,
                            ),
                        ],
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => tooltipBackgroundColor,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              if (groupIndex < 0 ||
                                  groupIndex >= monthlyTotals.length) {
                                return null;
                              }

                              final month = monthlyTotals[groupIndex];
                              final nonzeroTotals = month.totals.entries
                                  .where((entry) =>
                                      visibleCategorySet.contains(entry.key) &&
                                      entry.value != 0)
                                  .toList();
                              return BarTooltipItem(
                                '${DateFormat('MMMM yyyy').format(month.month)}\n',
                                TextStyle(
                                  color: tooltipTextColor,
                                  fontWeight: FontWeight.bold,
                                ),
                                children: [
                                  for (final entry in nonzeroTotals)
                                    TextSpan(
                                      text:
                                          '${entry.key}: ${currencyProvider.format(entry.value)}\n',
                                      style: TextStyle(
                                        color: tooltipCategoryColors[entry.key],
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (nonzeroTotals.isEmpty)
                                    const TextSpan(
                                      text: 'No recorded expenses',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final category in categories)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 5),
                      child: Builder(
                        builder: (context) {
                          final isSelected =
                              visibleCategorySet.contains(category);
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                height: 34,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? selectedAccent.withValues(alpha: 0.08)
                                      : theme.colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isSelected
                                        ? selectedAccent
                                        : theme.colorScheme.outlineVariant,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap: () {
                                      setState(() {
                                        if (isSelected) {
                                          _hiddenCategories.add(category);
                                        } else {
                                          _hiddenCategories.remove(category);
                                        }
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      child: Center(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            Opacity(
                                              opacity: isSelected ? 1 : 0.4,
                                              child: Container(
                                                width: 10,
                                                height: 10,
                                                decoration: BoxDecoration(
                                                  color:
                                                      categoryColors[category],
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              category,
                                              style: TextStyle(
                                                color: isSelected
                                                    ? theme
                                                        .colorScheme.onSurface
                                                    : theme.colorScheme
                                                        .onSurfaceVariant,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Positioned(
                                  top: -5,
                                  right: -5,
                                  child: Container(
                                    width: 17,
                                    height: 17,
                                    decoration: BoxDecoration(
                                      color: selectedAccent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.colorScheme.surface,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      size: 11,
                                      color: checkColor,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _buildMonthBar(
    int monthIndex,
    MonthlyCategoryTotals month,
    List<String> categories,
    Map<String, Color> categoryColors,
  ) {
    var positiveTotal = 0.0;
    var negativeTotal = 0.0;
    final stackItems = <BarChartRodStackItem>[];

    for (final category in categories) {
      final amount = month.totals[category] ?? 0;
      if (amount > 0) {
        final nextTotal = positiveTotal + amount;
        stackItems.add(
          BarChartRodStackItem(
            positiveTotal,
            nextTotal,
            categoryColors[category]!,
          ),
        );
        positiveTotal = nextTotal;
      } else if (amount < 0) {
        final nextTotal = negativeTotal + amount;
        stackItems.add(
          BarChartRodStackItem(
            negativeTotal,
            nextTotal,
            categoryColors[category]!,
          ),
        );
        negativeTotal = nextTotal;
      }
    }

    return BarChartGroupData(
      x: monthIndex,
      barRods: [
        BarChartRodData(
          fromY: negativeTotal,
          toY: positiveTotal,
          width: 16,
          borderRadius: BorderRadius.zero,
          rodStackItems: stackItems,
        ),
      ],
    );
  }
}

Color _ensureTooltipContrast(
  Color categoryColor,
  Color backgroundColor,
  Color readableColor,
) {
  if (_contrastRatio(categoryColor, backgroundColor) >= 4.5) {
    return categoryColor;
  }

  for (var step = 1; step <= 20; step++) {
    final candidate = Color.lerp(categoryColor, readableColor, step / 20)!;
    if (_contrastRatio(candidate, backgroundColor) >= 4.5) {
      return candidate;
    }
  }

  return readableColor;
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance
      ? foregroundLuminance
      : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance
      ? backgroundLuminance
      : foregroundLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}
