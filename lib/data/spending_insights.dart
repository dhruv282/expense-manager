import 'package:expense_manager/data/expense_data.dart';

enum SpendingInsightType {
  transactionCount,
  medianPurchaseSize,
  leadingCategory,
  yearOverYearExpense,
}

class SpendingInsight {
  const SpendingInsight({
    required this.type,
    required this.currentMonth,
    required this.previousMonth,
    this.currentCount,
    this.previousCount,
    this.currentMedian,
    this.previousMedian,
    this.currentTotal,
    this.previousTotal,
    this.currentCategory,
    this.previousCategory,
  });

  final SpendingInsightType type;
  final DateTime currentMonth;
  final DateTime previousMonth;
  final int? currentCount;
  final int? previousCount;
  final double? currentMedian;
  final double? previousMedian;
  final double? currentTotal;
  final double? previousTotal;
  final String? currentCategory;
  final String? previousCategory;
}

class SpendingInsightsResult {
  const SpendingInsightsResult({
    required this.currentMonth,
    required this.previousMonth,
    required this.insights,
  });

  final DateTime? currentMonth;
  final DateTime? previousMonth;
  final List<SpendingInsight> insights;

  bool get hasComparison => currentMonth != null && previousMonth != null;
}

SpendingInsightsResult generateSpendingInsights({
  required List<ExpenseData> transactions,
  required List<ExpenseData> historicalTransactions,
  required Map<String, bool> categoryTypes,
  required DateTime rangeStart,
  required DateTime rangeEnd,
}) {
  final currentMonth = DateTime(rangeEnd.year, rangeEnd.month - 1);
  final previousMonth = DateTime(currentMonth.year, currentMonth.month - 1);

  if (rangeStart.isAfter(previousMonth) || !rangeEnd.isAfter(currentMonth)) {
    return const SpendingInsightsResult(
      currentMonth: null,
      previousMonth: null,
      insights: [],
    );
  }

  final currentTransactions = <ExpenseData>[];
  final previousTransactions = <ExpenseData>[];
  for (final transaction in transactions) {
    if (categoryTypes[transaction.category] != false) continue;

    final month = DateTime(transaction.date.year, transaction.date.month);
    if (month == currentMonth) {
      currentTransactions.add(transaction);
    } else if (month == previousMonth) {
      previousTransactions.add(transaction);
    }
  }

  final insights = <SpendingInsight>[];
  if (currentTransactions.length != previousTransactions.length) {
    insights.add(
      SpendingInsight(
        type: SpendingInsightType.transactionCount,
        currentMonth: currentMonth,
        previousMonth: previousMonth,
        currentCount: currentTransactions.length,
        previousCount: previousTransactions.length,
      ),
    );
  }

  final currentMedian = _median(currentTransactions);
  final previousMedian = _median(previousTransactions);
  if (currentTransactions.length >= 3 &&
      previousTransactions.length >= 3 &&
      currentMedian != null &&
      previousMedian != null &&
      _relativeDifference(currentMedian, previousMedian) >= 0.2) {
    insights.add(
      SpendingInsight(
        type: SpendingInsightType.medianPurchaseSize,
        currentMonth: currentMonth,
        previousMonth: previousMonth,
        currentMedian: currentMedian,
        previousMedian: previousMedian,
      ),
    );
  }

  final currentCategory = _leadingCategory(currentTransactions);
  final previousCategory = _leadingCategory(previousTransactions);
  if (currentCategory != null &&
      previousCategory != null &&
      currentCategory != previousCategory) {
    insights.add(
      SpendingInsight(
        type: SpendingInsightType.leadingCategory,
        currentMonth: currentMonth,
        previousMonth: previousMonth,
        currentCategory: currentCategory,
        previousCategory: previousCategory,
      ),
    );
  }

  final yearAgoMonth = DateTime(currentMonth.year - 1, currentMonth.month);
  final yearAgoTransactions = historicalTransactions.where((transaction) {
    if (categoryTypes[transaction.category] != false) return false;
    return transaction.date.year == yearAgoMonth.year &&
        transaction.date.month == yearAgoMonth.month;
  }).toList();
  final currentTotal = _total(currentTransactions);
  final yearAgoTotal = _total(yearAgoTransactions);
  if (yearAgoTransactions.isNotEmpty &&
      yearAgoTotal > 0 &&
      _relativeDifference(currentTotal, yearAgoTotal) >= 0.2) {
    insights.add(
      SpendingInsight(
        type: SpendingInsightType.yearOverYearExpense,
        currentMonth: currentMonth,
        previousMonth: yearAgoMonth,
        currentTotal: currentTotal,
        previousTotal: yearAgoTotal,
      ),
    );
  }

  return SpendingInsightsResult(
    currentMonth: currentMonth,
    previousMonth: previousMonth,
    insights: insights,
  );
}

double _total(List<ExpenseData> transactions) => transactions.fold(
    0, (total, transaction) => total + transaction.cost.abs());

double? _median(List<ExpenseData> transactions) {
  if (transactions.isEmpty) return null;

  final sortedCosts = transactions.map((e) => e.cost.abs()).toList()..sort();
  final middleIndex = sortedCosts.length ~/ 2;
  if (sortedCosts.length.isOdd) return sortedCosts[middleIndex];
  return (sortedCosts[middleIndex - 1] + sortedCosts[middleIndex]) / 2;
}

String? _leadingCategory(List<ExpenseData> transactions) {
  if (transactions.isEmpty) return null;

  final totals = <String, double>{};
  for (final transaction in transactions) {
    totals.update(
      transaction.category,
      (total) => total + transaction.cost.abs(),
      ifAbsent: () => transaction.cost.abs(),
    );
  }

  final categories = totals.keys.toList()..sort();
  return categories.reduce(
    (leading, category) =>
        totals[category]! > totals[leading]! ? category : leading,
  );
}

double _relativeDifference(double current, double previous) {
  if (previous == 0) return current == 0 ? 0 : double.infinity;
  return (current - previous).abs() / previous.abs();
}
