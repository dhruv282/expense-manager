import 'package:expense_manager/components/dashboard_widgets/category_over_time_chart.dart';
import 'package:expense_manager/components/dashboard_widgets/expense_pie_chart.dart';
import 'package:expense_manager/components/dashboard_widgets/expense_vs_income_line_chart.dart';
import 'package:expense_manager/components/dashboard_widgets/expense_vs_income_pie_chart.dart';
import 'package:expense_manager/components/dashboard_widgets/monthly_net_cash_flow_chart.dart';
import 'package:expense_manager/components/dashboard_widgets/monthly_spending_activity_chart.dart';
import 'package:expense_manager/components/dashboard_widgets/spending_insights.dart';
import 'package:flutter/material.dart';

enum DashboardWidgetId {
  expensePieChart,
  expenseVsIncomePie,
  expenseVsIncomeLineChart,
  categoryOverTimeChart,
  monthlyNetCashFlowChart,
  monthlySpendingActivityChart,
  spendingInsights,
}

extension DashboardWidgetIdExtension on DashboardWidgetId {
  String get persistenceKey => 'widget_${name}_enabled';
  String get orderPersistenceKey => 'widget_${name}_order';
  String get sizePersistenceKey => 'widget_${name}_size';

  String get displayName {
    return switch (this) {
      DashboardWidgetId.expensePieChart => 'Expense Distribution',
      DashboardWidgetId.expenseVsIncomePie => 'Expense vs Income',
      DashboardWidgetId.expenseVsIncomeLineChart => 'Expense Trends',
      DashboardWidgetId.categoryOverTimeChart => 'Category Trends',
      DashboardWidgetId.monthlyNetCashFlowChart => 'Monthly Net Cash Flow',
      DashboardWidgetId.monthlySpendingActivityChart => 'Spending Activity',
      DashboardWidgetId.spendingInsights => 'Spending Insights',
    };
  }

  (int, int) get defaultSize {
    return switch (this) {
      DashboardWidgetId.expensePieChart => (2, 2),
      DashboardWidgetId.expenseVsIncomePie => (2, 2),
      DashboardWidgetId.expenseVsIncomeLineChart => (2, 1),
      DashboardWidgetId.categoryOverTimeChart => (2, 2),
      DashboardWidgetId.monthlyNetCashFlowChart => (2, 1),
      DashboardWidgetId.monthlySpendingActivityChart => (2, 2),
      DashboardWidgetId.spendingInsights => (2, 2),
    };
  }

  Widget getWidget() {
    return switch (this) {
      DashboardWidgetId.expensePieChart => ExpensePieChart().getWidget(),
      DashboardWidgetId.expenseVsIncomePie =>
        ExpenseVsIncomePieChart().getWidget(),
      DashboardWidgetId.expenseVsIncomeLineChart =>
        ExpenseVsIncomeLineChart().getWidget(),
      DashboardWidgetId.categoryOverTimeChart =>
        CategoryOverTimeChart().getWidget(),
      DashboardWidgetId.monthlyNetCashFlowChart =>
        MonthlyNetCashFlowChart().getWidget(),
      DashboardWidgetId.monthlySpendingActivityChart =>
        MonthlySpendingActivityChart().getWidget(),
      DashboardWidgetId.spendingInsights => SpendingInsights().getWidget(),
    };
  }
}

class WidgetConfig {
  final DashboardWidgetId id;
  final (int, int) size;
  bool isEnabled;
  int order;

  WidgetConfig({
    required this.id,
    required this.size,
    required this.isEnabled,
    required this.order,
  });

  WidgetConfig copyWith({
    bool? isEnabled,
    int? order,
    (int, int)? size,
  }) {
    return WidgetConfig(
      id: id,
      size: size ?? this.size,
      isEnabled: isEnabled ?? this.isEnabled,
      order: order ?? this.order,
    );
  }

  @override
  String toString() =>
      'WidgetConfig(id: $id, size: $size, isEnabled: $isEnabled, order: $order)';
}
