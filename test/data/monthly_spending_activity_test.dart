import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/monthly_spending_activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aggregates expense counts and median purchase sizes by month', () {
    final months = aggregateMonthlySpendingActivity(
      [
        _transaction('Food', 20, DateTime(2025, 1, 20)),
        _transaction('Salary', 3000, DateTime(2025, 1, 1)),
        _transaction('Food', 10, DateTime(2025, 1, 5)),
        _transaction('Travel', 40, DateTime(2025, 3, 5)),
        _transaction('Food', 8, DateTime(2025, 3, 8)),
      ],
      {'Food': false, 'Salary': true, 'Travel': false},
    );

    expect(months.map((month) => month.month), [
      DateTime(2025, 1),
      DateTime(2025, 2),
      DateTime(2025, 3),
    ]);
    expect(months.map((month) => month.purchaseCount), [2, 0, 2]);
    expect(months.map((month) => month.medianPurchaseSize), [15, null, 24]);
  });

  test('uses the middle purchase size for an odd number of transactions', () {
    final months = aggregateMonthlySpendingActivity(
      [
        _transaction('Food', 30, DateTime(2025, 1, 3)),
        _transaction('Food', 10, DateTime(2025, 1, 1)),
        _transaction('Food', 20, DateTime(2025, 1, 2)),
      ],
      {'Food': false},
    );

    expect(months.single.medianPurchaseSize, 20);
  });

  test('returns no months when there are no expense transactions', () {
    final months = aggregateMonthlySpendingActivity(
      [_transaction('Salary', 3000, DateTime(2025, 1, 1))],
      {'Salary': true},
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
