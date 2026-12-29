import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/monthly_category_totals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aggregates expense categories and fills intervening months', () {
    final months = aggregateMonthlyExpenseTotals(
      [
        _expense('Food', 12, DateTime(2025, 1, 12)),
        _expense('Food', 8, DateTime(2025, 1, 20)),
        _expense('Income', 500, DateTime(2025, 2, 1)),
        _expense('Travel', 30, DateTime(2025, 3, 5)),
      ],
      {'Food': false, 'Income': true, 'Travel': false},
    );

    expect(months.map((month) => month.month), [
      DateTime(2025, 1),
      DateTime(2025, 2),
      DateTime(2025, 3),
    ]);
    expect(months[0].totals, {'Food': 20, 'Travel': 0});
    expect(months[1].totals, {'Food': 0, 'Travel': 0});
    expect(months[2].totals, {'Food': 0, 'Travel': 30});
  });

  test('returns no months when there are no expense transactions', () {
    final months = aggregateMonthlyExpenseTotals(
      [_expense('Income', 500, DateTime(2025, 1, 1))],
      {'Income': true},
    );

    expect(months, isEmpty);
  });
}

ExpenseData _expense(String category, double cost, DateTime date) {
  return ExpenseData(
    description: 'Test',
    cost: cost,
    date: date,
    category: category,
  );
}
