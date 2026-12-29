import 'package:expense_manager/data/expense_data.dart';

class MonthlySpendingActivity {
  const MonthlySpendingActivity({
    required this.month,
    required this.purchaseCount,
    required this.medianPurchaseSize,
  });

  final DateTime month;
  final int purchaseCount;
  final double? medianPurchaseSize;
}

List<MonthlySpendingActivity> aggregateMonthlySpendingActivity(
  List<ExpenseData> transactions,
  Map<String, bool> categoryTypes,
) {
  final monthlyPurchases = <DateTime, List<double>>{};

  for (final transaction in transactions) {
    if (categoryTypes[transaction.category] != false) continue;

    final month = DateTime(transaction.date.year, transaction.date.month);
    monthlyPurchases
        .putIfAbsent(month, () => <double>[])
        .add(transaction.cost.abs());
  }

  if (monthlyPurchases.isEmpty) return [];

  final months = monthlyPurchases.keys.toList()..sort();
  final firstMonth = months.first;
  final lastMonth = months.last;
  final result = <MonthlySpendingActivity>[];

  for (var month = firstMonth;
      !month.isAfter(lastMonth);
      month = DateTime(month.year, month.month + 1)) {
    final purchaseSizes = monthlyPurchases[month] ?? const <double>[];
    final sortedSizes = purchaseSizes.toList()..sort();
    double? medianPurchaseSize;
    if (sortedSizes.isNotEmpty) {
      final middleIndex = sortedSizes.length ~/ 2;
      medianPurchaseSize = sortedSizes.length.isOdd
          ? sortedSizes[middleIndex]
          : (sortedSizes[middleIndex - 1] + sortedSizes[middleIndex]) / 2;
    }

    result.add(
      MonthlySpendingActivity(
        month: month,
        purchaseCount: purchaseSizes.length,
        medianPurchaseSize: medianPurchaseSize,
      ),
    );
  }

  return result;
}
