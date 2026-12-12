import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

typedef DatabaseOpener = Future<Database> Function(
  String path, {
  int? version,
  OnDatabaseCreateFn? onCreate,
});

/// Opens and migrates the local `popup.db` SQLite database.
class RentalDatabase {
  RentalDatabase({
    DatabaseOpener? opener,
    Future<String> Function()? databasesPathProvider,
    this.databaseName = 'popup.db',
  }) : _opener = opener ?? openDatabase,
       _databasesPathProvider = databasesPathProvider ?? getDatabasesPath;

  static const int schemaVersion = 1;
  static const String tableName = 'rental_requests';

  final DatabaseOpener _opener;
  final Future<String> Function() _databasesPathProvider;
  final String databaseName;

  Database? _database;
  Future<Database>? _opening;

  Future<Database> open() {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return Future.value(existing);
    }
    return _opening ??= _openInternal();
  }

  Future<Database> _openInternal() async {
    try {
      final dir = await _databasesPathProvider();
      final dbPath = p.join(dir, databaseName);
      final db = await _opener(
        dbPath,
        version: schemaVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $tableName (
              listing_id TEXT PRIMARY KEY NOT NULL CHECK (length(trim(listing_id)) > 0),
              listing_name TEXT NOT NULL CHECK (length(trim(listing_name)) > 0),
              commune TEXT NOT NULL CHECK (length(trim(commune)) > 0),
              daily_dzd INTEGER NOT NULL CHECK (daily_dzd > 0),
              start_day TEXT NOT NULL CHECK (length(start_day) = 10),
              end_day TEXT NOT NULL CHECK (length(end_day) = 10),
              activity TEXT NOT NULL CHECK (length(trim(activity)) > 0),
              status TEXT NOT NULL CHECK (status IN ('pending', 'accepted', 'declined'))
            )
          ''');
        },
      );
      _database = db;
      return db;
    } finally {
      _opening = null;
    }
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
