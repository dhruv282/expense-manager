import 'package:expense_manager/components/dashboard_widgets/category_over_time_chart.dart';
import 'package:expense_manager/data/expense_data.dart';
import 'package:expense_manager/providers/currency_provider.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('legend chips filter chart categories', (tester) async {
    final expenseProvider = _TestExpenseProvider();
    final currencyProvider = CurrencyProvider();
    addTearDown(expenseProvider.dispose);
    addTearDown(currencyProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ExpenseProvider>.value(
            value: expenseProvider,
          ),
          ChangeNotifierProvider<CurrencyProvider>.value(
            value: currencyProvider,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: CategoryOverTimeChart().getWidget(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    List<BarChartRodStackItem> visibleStacks() {
      return tester
          .widget<BarChart>(find.byType(BarChart))
          .data
          .barGroups
          .first
          .barRods
          .first
          .rodStackItems;
    }

    expect(visibleStacks(), hasLength(2));

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    expect(visibleStacks(), hasLength(1));

    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    expect(find.byType(BarChart), findsNothing);
    expect(
        find.text('Select at least one category to display'), findsOneWidget);
  });
}

class _TestExpenseProvider extends ExpenseProvider {
  final List<ExpenseData> _expenses = [
    ExpenseData(
      description: 'Groceries',
      cost: 40,
      date: DateTime(2025, 1, 5),
      category: 'Food',
    ),
    ExpenseData(
      description: 'Train',
      cost: 20,
      date: DateTime(2025, 1, 12),
      category: 'Travel',
    ),
  ];

  @override
  List<ExpenseData> get expenses => _expenses;

  @override
  List<String> get categoryOptions => ['Food', 'Travel'];

  @override
  bool isIncome(String category) => false;
}
