import 'package:expense_manager/data/expense_data.dart';

class MonthlyCashFlow {
  const MonthlyCashFlow({
    required this.month,
    required this.netAmount,
  });

  final DateTime month;
  final double netAmount;
}

List<MonthlyCashFlow> aggregateMonthlyCashFlow(
  List<ExpenseData> transactions,
  Map<String, bool> categoryTypes,
) {
  final monthlyTotals = <DateTime, double>{};

  for (final transaction in transactions) {
    final isIncome = categoryTypes[transaction.category];
    if (isIncome == null) continue;

    final month = DateTime(transaction.date.year, transaction.date.month);
    final netAmount = isIncome ? transaction.cost : -transaction.cost;
    monthlyTotals.update(
      month,
      (total) => total + netAmount,
      ifAbsent: () => netAmount,
    );
  }

  if (monthlyTotals.isEmpty) return [];

  final firstMonth = monthlyTotals.keys.reduce(
    (first, month) => month.isBefore(first) ? month : first,
  );
  final lastMonth = monthlyTotals.keys.reduce(
    (last, month) => month.isAfter(last) ? month : last,
  );

  final result = <MonthlyCashFlow>[];
  for (var month = firstMonth;
      !month.isAfter(lastMonth);
      month = DateTime(month.year, month.month + 1)) {
    result.add(
      MonthlyCashFlow(
        month: month,
        netAmount: monthlyTotals[month] ?? 0,
      ),
    );
  }

  return result;
}
