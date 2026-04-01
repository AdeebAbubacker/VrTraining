import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dir = await getApplicationSupportDirectory();
    final dbPath = p.join(dir.path, 'vrtraining.db');
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE modules(
  id TEXT PRIMARY KEY,
  title TEXT,
  version TEXT,
  file_size_bytes INTEGER,
  sha256_hash TEXT,
  encrypted_path TEXT,
  downloaded_at TIMESTAMP,
  status TEXT
)
''');
        await db.execute('''
CREATE TABLE sessions(
  id TEXT PRIMARY KEY,
  module_id TEXT,
  launched_at TIMESTAMP,
  ended_at TIMESTAMP,
  result_status TEXT,
  synced INTEGER,
  FOREIGN KEY (module_id) REFERENCES modules(id)
)
''');
        await db.execute('''
CREATE TABLE sync_queue(
  id TEXT PRIMARY KEY,
  session_id TEXT,
  payload TEXT,
  sync_status TEXT,
  retry_count INTEGER,
  FOREIGN KEY (session_id) REFERENCES sessions(id)
)
''');
      },
    );
  }
}
