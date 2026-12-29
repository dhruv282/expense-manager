import 'package:expense_manager/components/navbar/bottom_navbar.dart';
import 'package:expense_manager/components/settings/database_config_form/database_config_form.dart';
import 'package:expense_manager/components/year_selector/year_selector.dart';
import 'package:expense_manager/components/data_table_filter/time_filter_button_group.dart';
import 'package:expense_manager/pages/add_expense.dart';
import 'package:expense_manager/pages/settings.dart';
import 'package:expense_manager/providers/expense_provider.dart';
import 'package:expense_manager/utils/database_config_store/database_config_store.dart';
import 'package:expense_manager/utils/database_manager/database_manager.dart';
import 'package:expense_manager/utils/snackbar/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool _isLoading = true;
  int navBarPageIndex = 0;
  bool _useTimeFilter = false;

  Future<bool> _isDBConfigComplete() {
    var dbConfigStore = DatabaseConfigStore();
    return dbConfigStore.isConfigComplete();
  }

  Future<bool> _initDBConnection() async {
    var dbManager = DatabaseManager();
    var dbConfigStore = DatabaseConfigStore();
    var config = await dbConfigStore.getDatabaseConfig();
    return dbManager.connect(config.endpoint, config.connectionSettings);
  }

  Future<void> _initializeExpenseProvider(BuildContext context) async {
    await _initDBConnection().then((res) async {
      if (res) {
        if (!context.mounted) return;
        return await Provider.of<ExpenseProvider>(context, listen: false)
            .initialize();
      }
      throw Exception('Failed to initialize database connection');
    }).catchError((error) {
      if (!context.mounted) return;
      showSnackBar(context, 'Failed to load expense data', SnackBarColor.error);
    });
  }

  void navigateToSettingsPage() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (context) => const SettingsPage()));
    if (!mounted) return;
    checkDBConfigFlow();
  }

  void navigateToDatabaseConfigPage() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (context) => const DatabaseConfigForm()));
    if (!mounted) return;
    checkDBConfigFlow();
  }

  void checkDBConfigFlow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isDBConfigComplete().then((val) {
        if (!mounted) return;
        if (val) {
          _initializeExpenseProvider(context).whenComplete(() {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
            });
          });
        } else {
          navigateToDatabaseConfigPage();
          showSnackBar(
            context,
            'Missing DB Config',
            SnackBarColor.error,
          );
        }
      }).catchError((error) {
        if (!mounted) return;
        navigateToDatabaseConfigPage();
        showSnackBar(
          context,
          'Failed to fetch DB Config',
          SnackBarColor.error,
        );
        setState(() {
          _isLoading = false;
        });
      });
    });
  }

  @override
  void initState() {
    super.initState();
    checkDBConfigFlow();
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    return Scaffold(
      appBar: _isLoading
          ? null
          : AppBar(
              leading: IconButton.filledTonal(
                  icon: const Icon(Icons.add),
                  tooltip: 'Add Expense',
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const AddExpensePage()));
                  }),
              title: _useTimeFilter
                  ? TimeFilterButtonGroup(
                      setLoadingState: (bool isLoading) {
                        setState(() {
                          _isLoading = isLoading;
                        });
                      },
                    )
                  : YearSelector(
                      setLoadingState: (bool isLoading) {
                        setState(() {
                          _isLoading = isLoading;
                        });
                      },
                    ),
              centerTitle: true,
              scrolledUnderElevation: 0.0,
              backgroundColor: Colors.transparent,
              actions: [
                IconButton(
                  tooltip: _useTimeFilter
                      ? 'Switch to Year View'
                      : 'Switch to Time Filter',
                  onPressed: () {
                    setState(() {
                      _useTimeFilter = !_useTimeFilter;
                      // Reset expense provider time period mode
                      if (!_useTimeFilter) {
                        Provider.of<ExpenseProvider>(context, listen: false)
                            .setTimePeriodMode(false);
                      } else {
                        Provider.of<ExpenseProvider>(context, listen: false)
                            .setTimePeriodMode(true);
                      }
                    });
                  },
                  icon: Icon(
                      _useTimeFilter ? Icons.calendar_month : Icons.date_range),
                ),
                IconButton(
                  tooltip: 'Refresh Data',
                  onPressed: () async {
                    setState(() {
                      _isLoading = true;
                    });
                    try {
                      await expenseProvider.initialize();
                    } catch (error) {
                      if (context.mounted) {
                        showSnackBar(
                          context,
                          'Failed to load expense data',
                          SnackBarColor.error,
                        );
                      }
                    } finally {
                      if (context.mounted) {
                        setState(() {
                          _isLoading = false;
                        });
                      }
                    }
                  },
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                    tooltip: 'Database Settings',
                    onPressed: () {
                      setState(() {
                        _isLoading = true;
                      });
                      navigateToSettingsPage();
                    },
                    icon: const Icon(Icons.settings)),
              ],
            ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : expenseProvider.expenses.isNotEmpty
              ? BottomNavBar(
                  currentPageIndex: navBarPageIndex,
                  onPageChanged: (int index) {
                    setState(() {
                      navBarPageIndex = index;
                    });
                  },
                )
              : Center(
                  child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          border: Border.all(
                              width: 2.0,
                              color: Theme.of(context).colorScheme.primary),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Text('No data'))),
    );
  }
}
