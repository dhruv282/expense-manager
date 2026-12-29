import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/monthly_cash_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aggregates income minus expenses and fills intervening months', () {
    final months = aggregateMonthlyCashFlow(
      [
        _transaction('Salary', 3000, DateTime(2025, 1, 1)),
        _transaction('Food', 500, DateTime(2025, 1, 12)),
        _transaction('Rent', 1200, DateTime(2025, 3, 5)),
      ],
      {'Salary': true, 'Food': false, 'Rent': false},
    );

    expect(months.map((month) => month.month), [
      DateTime(2025, 1),
      DateTime(2025, 2),
      DateTime(2025, 3),
    ]);
    expect(months.map((month) => month.netAmount), [2500, 0, -1200]);
  });

  test('returns no months when no transactions have known categories', () {
    final months = aggregateMonthlyCashFlow(
      [_transaction('Unknown', 100, DateTime(2025, 1, 1))],
      {},
    );

    expect(months, isEmpty);
  });
}

ExpenseData _transaction(String category, double cost, DateTime date) {
  return ExpenseData(
    description: 'Test',
    cost: cost,
    date: date,
    category: category,
  );
}
