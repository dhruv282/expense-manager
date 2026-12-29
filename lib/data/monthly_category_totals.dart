import 'package:expense_manager/data/expense_data.dart';

class MonthlyCategoryTotals {
  const MonthlyCategoryTotals({
    required this.month,
    required this.totals,
  });

  final DateTime month;
  final Map<String, double> totals;
}

List<MonthlyCategoryTotals> aggregateMonthlyExpenseTotals(
  List<ExpenseData> expenses,
  Map<String, bool> categoryTypes,
) {
  final monthlyTotals = <DateTime, Map<String, double>>{};

  for (final expense in expenses) {
    if (categoryTypes[expense.category] != false) continue;

    final month = DateTime(expense.date.year, expense.date.month);
    monthlyTotals.putIfAbsent(month, () => <String, double>{});
    monthlyTotals[month]!.update(
      expense.category,
      (total) => total + expense.cost,
      ifAbsent: () => expense.cost,
    );
  }

  if (monthlyTotals.isEmpty) return [];

  final firstMonth = monthlyTotals.keys.reduce(
    (first, month) => month.isBefore(first) ? month : first,
  );
  final lastMonth = monthlyTotals.keys.reduce(
    (last, month) => month.isAfter(last) ? month : last,
  );
  final categories = monthlyTotals.values
      .expand((totals) => totals.keys)
      .toSet()
      .toList()
    ..sort();

  final result = <MonthlyCategoryTotals>[];
  for (var month = firstMonth;
      !month.isAfter(lastMonth);
      month = DateTime(month.year, month.month + 1)) {
    final totals = monthlyTotals[month] ?? const <String, double>{};
    result.add(
      MonthlyCategoryTotals(
        month: month,
        totals: {
          for (final category in categories) category: totals[category] ?? 0,
        },
      ),
    );
  }

  return result;
}
