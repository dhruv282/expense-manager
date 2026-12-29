import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupportedCurrency {
  const SupportedCurrency({
    required this.code,
    required this.name,
    required this.decimalDigits,
  });

  final String code;
  final String name;
  final int decimalDigits;

  String get label => '$name ($code)';
}

class CurrencyProvider extends ChangeNotifier {
  static const String _currencyKey = 'currencyCode';

  static const List<SupportedCurrency> supportedCurrencies = [
    SupportedCurrency(code: 'USD', name: 'US Dollar', decimalDigits: 2),
    SupportedCurrency(code: 'EUR', name: 'Euro', decimalDigits: 2),
    SupportedCurrency(code: 'GBP', name: 'British Pound', decimalDigits: 2),
    SupportedCurrency(code: 'CAD', name: 'Canadian Dollar', decimalDigits: 2),
    SupportedCurrency(code: 'AUD', name: 'Australian Dollar', decimalDigits: 2),
    SupportedCurrency(code: 'JPY', name: 'Japanese Yen', decimalDigits: 0),
    SupportedCurrency(code: 'INR', name: 'Indian Rupee', decimalDigits: 2),
    SupportedCurrency(code: 'CHF', name: 'Swiss Franc', decimalDigits: 2),
  ];

  CurrencyProvider({SharedPreferences? preferences})
      : _preferences = preferences;

  SharedPreferences? _preferences;
  SupportedCurrency _currency = supportedCurrencies.first;
  Future<void>? _initialization;

  SupportedCurrency get currency => _currency;

  Future<void> initialize() => _initialization ??= _loadSavedCurrency();

  Future<void> _loadSavedCurrency() async {
    _preferences ??= await SharedPreferences.getInstance();
    final storedCode = _preferences!.getString(_currencyKey);
    _currency = supportedCurrencies.firstWhere(
      (currency) => currency.code == storedCode,
      orElse: () => supportedCurrencies.first,
    );
    notifyListeners();
  }

  Future<void> updateCurrency(String code) async {
    final selectedCurrency = supportedCurrencies.firstWhere(
      (currency) => currency.code == code,
      orElse: () => throw ArgumentError.value(
        code,
        'code',
        'Unsupported currency',
      ),
    );
    await initialize();
    _currency = selectedCurrency;
    notifyListeners();

    await _preferences!.setString(_currencyKey, code);
  }

  String format(double amount) => NumberFormat.simpleCurrency(
        name: _currency.code,
        decimalDigits: _currency.decimalDigits,
      ).format(amount);

  String formatCompact(double amount) => NumberFormat.compactSimpleCurrency(
        name: _currency.code,
        decimalDigits: 0,
      ).format(amount);

  CurrencyTextInputFormatter inputFormatter({bool enableNegative = true}) =>
      CurrencyTextInputFormatter.simpleCurrency(
        name: _currency.code,
        decimalDigits: _currency.decimalDigits,
        enableNegative: enableNegative,
      );

  double parseAmount(String input) {
    final numericInput = input.replaceAll(RegExp(r'[^0-9,.\-]'), '');
    if (numericInput.isEmpty || numericInput == '-') {
      throw FormatException('Invalid currency amount', input);
    }
    final numberFormat = NumberFormat.decimalPattern();
    final normalizedInput = numericInput
        .replaceAll(numberFormat.symbols.GROUP_SEP, '')
        .replaceAll(numberFormat.symbols.DECIMAL_SEP, '.');
    return double.parse(normalizedInput);
  }
}
