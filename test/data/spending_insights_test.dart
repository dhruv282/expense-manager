import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/data/spending_insights.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generates neutral insights from two complete expense months', () {
    final result = generateSpendingInsights(
      transactions: [
        _transaction('Groceries', 10, DateTime(2025, 1, 2)),
        _transaction('Groceries', 20, DateTime(2025, 1, 3)),
        _transaction('Groceries', 30, DateTime(2025, 1, 4)),
        _transaction('Transport', 100, DateTime(2025, 1, 5)),
        _transaction('Dining', 40, DateTime(2025, 2, 2)),
        _transaction('Dining', 50, DateTime(2025, 2, 3)),
        _transaction('Dining', 60, DateTime(2025, 2, 4)),
        _transaction('Salary', 3000, DateTime(2025, 2, 1)),
      ],
      historicalTransactions: [
        _transaction('Groceries', 10, DateTime(2025, 1, 2)),
        _transaction('Groceries', 20, DateTime(2025, 1, 3)),
        _transaction('Groceries', 30, DateTime(2025, 1, 4)),
        _transaction('Transport', 100, DateTime(2025, 1, 5)),
        _transaction('Dining', 40, DateTime(2025, 2, 2)),
        _transaction('Dining', 50, DateTime(2025, 2, 3)),
        _transaction('Dining', 60, DateTime(2025, 2, 4)),
        _transaction('Salary', 3000, DateTime(2025, 2, 1)),
        _transaction('Dining', 100, DateTime(2024, 2, 5)),
      ],
      categoryTypes: {
        'Groceries': false,
        'Transport': false,
        'Dining': false,
        'Salary': true,
      },
      rangeStart: DateTime(2025, 1),
      rangeEnd: DateTime(2025, 3, 15),
    );

    expect(result.hasComparison, isTrue);
    expect(result.previousMonth, DateTime(2025, 1));
    expect(result.currentMonth, DateTime(2025, 2));
    expect(
      result.insights.map((insight) => insight.type),
      [
        SpendingInsightType.transactionCount,
        SpendingInsightType.medianPurchaseSize,
        SpendingInsightType.leadingCategory,
        SpendingInsightType.yearOverYearExpense,
      ],
    );
    expect(result.insights.first.currentCount, 3);
    expect(result.insights.first.previousCount, 4);
    expect(result.insights[1].previousMedian, 25);
    expect(result.insights[1].currentMedian, 50);
    expect(result.insights[2].previousCategory, 'Transport');
    expect(result.insights[2].currentCategory, 'Dining');
    expect(result.insights.last.currentTotal, 150);
    expect(result.insights.last.previousTotal, 100);
    expect(result.insights.last.previousMonth, DateTime(2024, 2));
  });

  test('does not compare months that are not fully inside selected range', () {
    final result = generateSpendingInsights(
      transactions: [
        _transaction('Food', 20, DateTime(2025, 1, 5)),
        _transaction('Food', 30, DateTime(2025, 2, 5)),
      ],
      historicalTransactions: [
        _transaction('Food', 20, DateTime(2025, 1, 5)),
        _transaction('Food', 30, DateTime(2025, 2, 5)),
      ],
      categoryTypes: {'Food': false},
      rangeStart: DateTime(2025, 2, 10),
      rangeEnd: DateTime(2025, 3, 15),
    );

    expect(result.hasComparison, isFalse);
    expect(result.insights, isEmpty);
  });

  test('does not generate purchase-size insight from fewer than three entries',
      () {
    final result = generateSpendingInsights(
      transactions: [
        _transaction('Food', 10, DateTime(2025, 1, 5)),
        _transaction('Food', 20, DateTime(2025, 1, 6)),
        _transaction('Food', 100, DateTime(2025, 2, 5)),
        _transaction('Food', 200, DateTime(2025, 2, 6)),
      ],
      historicalTransactions: [
        _transaction('Food', 10, DateTime(2025, 1, 5)),
        _transaction('Food', 20, DateTime(2025, 1, 6)),
        _transaction('Food', 100, DateTime(2025, 2, 5)),
        _transaction('Food', 200, DateTime(2025, 2, 6)),
      ],
      categoryTypes: {'Food': false},
      rangeStart: DateTime(2025, 1),
      rangeEnd: DateTime(2025, 3, 15),
    );

    expect(
      result.insights.where(
        (insight) => insight.type == SpendingInsightType.medianPurchaseSize,
      ),
      isEmpty,
    );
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
