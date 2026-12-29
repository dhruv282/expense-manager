import 'package:postgres/postgres.dart';

class DatabaseMigrations {
  static const _migrations = [
    (
      version: 1,
      statements: [
        r'''
          DO $$ BEGIN
            CREATE TYPE CATEGORY_OPTIONS AS ENUM();
          EXCEPTION
            WHEN duplicate_object THEN null;
          END $$;
        ''',
        '''
          CREATE TABLE IF NOT EXISTS expenses (
            id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
            cost DECIMAL(12,2) NOT NULL,
            description TEXT NOT NULL,
            date DATE NOT NULL,
            category CATEGORY_OPTIONS
          )
        ''',
        '''
          CREATE TABLE IF NOT EXISTS recurring_expenses (
            id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
            description TEXT NOT NULL,
            cost DECIMAL(12,2) NOT NULL,
            category CATEGORY_OPTIONS NOT NULL,
            auto_confirm BOOLEAN NOT NULL DEFAULT FALSE,
            recurrence_rule TEXT NOT NULL,
            last_executed DATE NOT NULL
          )
        ''',
        '''
          CREATE TABLE IF NOT EXISTS category_type (
            category CATEGORY_OPTIONS PRIMARY KEY,
            is_income BOOLEAN NOT NULL
          )
        ''',
      ],
    ),
  ];

  static Future<void> apply(Connection connection) async {
    await connection.execute('''
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version INTEGER PRIMARY KEY,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    final appliedRows =
        await connection.execute('SELECT version FROM schema_migrations');
    final appliedVersions = appliedRows.map((row) => row[0] as int).toSet();

    for (final migration in _migrations) {
      if (appliedVersions.contains(migration.version)) continue;

      for (final statement in migration.statements) {
        await connection.execute(statement);
      }

      await connection.execute(
        r'INSERT INTO schema_migrations (version) VALUES ($1)',
        parameters: [migration.version],
      );
    }
  }
}
