import 'package:expense_manager/utils/database_manager/database_migrations.dart';
import 'package:expense_manager/utils/database_config_store/database_config_store.dart';
import 'package:expense_manager/utils/logger/logger.dart';
import 'package:postgres/postgres.dart';

class DatabaseManager {
  static Connection? connection;

  Future<bool> connect(
    Endpoint endpoint,
    ConnectionSettings? connectionSettings,
  ) async {
    logger.i('Connecting to the database...');

    try {
      connection = await Connection.open(
        endpoint,
        settings: connectionSettings,
      );
      await DatabaseMigrations.apply(connection!);
      return true;
    } catch (error) {
      logger.e('Error connecting to the database: $error');
      return false;
    }
  }

  Future<bool> ping() async {
    final currentConnection = connection;
    if (currentConnection == null || !currentConnection.isOpen) return false;

    try {
      await currentConnection.execute('SELECT 1').timeout(
            const Duration(seconds: 2),
            onTimeout: () => throw Exception('Database ping timed out'),
          );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<T> withConnection<T>(
    Future<T> Function(Connection connection) operation,
  ) async {
    await _reconnectIfNeeded();
    final currentConnection = connection;
    if (currentConnection == null || !currentConnection.isOpen) {
      throw StateError('Database connection is unavailable');
    }
    return operation(currentConnection);
  }

  Future<void> _reconnectIfNeeded() async {
    if (await ping()) return;

    final config = await DatabaseConfigStore().getDatabaseConfig();
    final connected = await connect(config.endpoint, config.connectionSettings);
    if (!connected) {
      throw Exception('Failed to reconnect to the database');
    }
  }
}
