import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

/// The whole-database backup: every table in [backupTables] as one JSON
/// object, ids included, so a restore is a copy rather than a merge.

const backupTables = [
  'tags',
  'categories',
  'sessions',
  'transactions',
  'todos',
  'session_tags',
  'transaction_tags',
  'todo_tags',
  'settings',
];

/// The whole database at [db] as indented JSON.
String backupDatabase(Database db) =>
    const JsonEncoder.withIndent('  ').convert({
      'app': 'life_threads',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'tables': {
        for (final table in backupTables)
          table: [
            for (final row in db.select('select * from $table'))
              // The AI settings (endpoint, API key, model) are this
              // device's own: a backup file gets shared around, so the
              // key never travels in it.
              if (table != 'settings' ||
                  (row['key'] as String?)?.startsWith('ai_') != true)
                Map<String, Object?>.from(row),
          ],
      },
    });

/// Replaces every table with the rows in [json], all or nothing, and returns
/// the row count per table. Throws [FormatException] when the payload is not
/// a Life Threads backup, or comes from a newer version of it; nothing is
/// touched in either case.
Map<String, int> restoreDatabase(Database db, String json) {
  final data = jsonDecode(json);
  if (data is! Map || data['app'] != 'life_threads' || data['tables'] is! Map) {
    throw const FormatException('Not a Life Threads backup.');
  }
  // A newer app may write tables and columns this one has never heard of; a
  // partial restore of that is worse than none.
  if (data['version'] case final int version when version > 1) {
    throw FormatException(
      'That backup is from a newer version of the app ($version).',
    );
  }
  final tables = data['tables'] as Map;

  // Check every row against the real columns before deleting anything, so an
  // edited file cannot inject SQL or half-replace the database.
  final rows = <String, List<Map<Object?, Object?>>>{};
  for (final table in backupTables) {
    final columns = {
      for (final column in db.select('pragma table_info($table)'))
        column['name'],
    };
    final tableRows = tables[table] ?? const [];
    if (tableRows is! List) {
      throw FormatException('"$table" is not a list of rows.');
    }
    for (final row in tableRows) {
      if (row is! Map || !columns.containsAll(row.keys)) {
        throw FormatException(
          'A "$table" row has a column that is not in '
          'the database.',
        );
      }
    }
    rows[table] = tableRows.cast<Map<Object?, Object?>>();
  }

  db.execute('begin');
  try {
    for (final table in backupTables.reversed) {
      db.execute('delete from $table');
    }
    for (final table in backupTables) {
      for (final row in rows[table]!) {
        final columns = row.keys.map((column) => column as String).toList();
        db.execute(
          'insert into $table (${columns.join(', ')}) values '
          '(${List.filled(columns.length, '?').join(', ')})',
          [for (final column in columns) row[column]],
        );
      }
    }
    db.execute('commit');
  } catch (_) {
    db.execute('rollback');
    rethrow;
  }
  return {for (final table in backupTables) table: rows[table]!.length};
}
