import 'package:expense_manager/providers/currency_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists a selected currency and formats amounts with it', () async {
    final preferences = await SharedPreferences.getInstance();
    final provider = CurrencyProvider(preferences: preferences);

    await provider.initialize();
    await provider.updateCurrency('EUR');

    expect(provider.currency.code, 'EUR');
    expect(provider.format(12.5), contains('€'));
    expect(preferences.getString('currencyCode'), 'EUR');

    final restoredProvider = CurrencyProvider(preferences: preferences);
    await restoredProvider.initialize();
    expect(restoredProvider.currency.code, 'EUR');

    provider.dispose();
    restoredProvider.dispose();
  });

  test('parses formatted amounts and formats currencies with no minor units',
      () async {
    final provider = CurrencyProvider(
      preferences: await SharedPreferences.getInstance(),
    );
    await provider.initialize();
    await provider.updateCurrency('JPY');

    expect(provider.parseAmount(provider.format(1234)), 1234);
    expect(provider.format(1234), contains('¥'));
    expect(provider.currency.decimalDigits, 0);
    expect(() => provider.parseAmount('not an amount'), throwsFormatException);

    provider.dispose();
  });
}
