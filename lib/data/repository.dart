import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../models/module.dart';
import '../models/session.dart';
import '../models/sync_queue.dart';
import 'app_database.dart';

class Repository {
  Repository(this._db);

  final AppDatabase _db;
  final _uuid = const Uuid();

  Future<List<Module>> listModules() async {
    final db = await _db.database;
    final rows = await db.query('modules', orderBy: 'downloaded_at DESC');
    return rows.map(Module.fromMap).toList();
  }

  Future<void> upsertModule(Module module) async {
    final db = await _db.database;
    await db.insert('modules', module.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateModuleStatus(String id, String status) async {
    final db = await _db.database;
    await db.update('modules', {'status': status},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<Module?> getModule(String id) async {
    final db = await _db.database;
    final rows =
        await db.query('modules', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Module.fromMap(rows.first);
  }

  Future<List<Session>> listSessions() async {
    final db = await _db.database;
    final rows = await db.query('sessions', orderBy: 'launched_at DESC');
    return rows.map(Session.fromMap).toList();
  }

  Future<Session> createSession(String moduleId) async {
    final session = Session(
      id: _uuid.v4(),
      moduleId: moduleId,
      launchedAt: DateTime.now().toUtc(),
      endedAt: null,
      resultStatus: 'pending',
      synced: 0,
    );
    final db = await _db.database;
    await db.insert('sessions', session.toMap());
    return session;
  }

  Future<void> updateSession(Session session) async {
    final db = await _db.database;
    await db.update('sessions', session.toMap(),
        where: 'id = ?', whereArgs: [session.id]);
  }

  Future<List<SyncQueueEntry>> listSyncQueue() async {
    final db = await _db.database;
    final rows = await db.query('sync_queue', orderBy: 'id DESC');
    return rows.map(SyncQueueEntry.fromMap).toList();
  }

  Future<SyncQueueEntry> enqueueSync(String sessionId, Map<String, Object?> payload) async {
    final entry = SyncQueueEntry(
      id: _uuid.v4(),
      sessionId: sessionId,
      payload: jsonEncode(payload),
      syncStatus: 'pending',
      retryCount: 0,
    );
    final db = await _db.database;
    await db.insert('sync_queue', entry.toMap());
    return entry;
  }

  Future<void> updateSyncEntry(SyncQueueEntry entry) async {
    final db = await _db.database;
    await db.update('sync_queue', entry.toMap(),
        where: 'id = ?', whereArgs: [entry.id]);
  }

  Future<void> deleteModuleById(String id) async {
    final db = await _db.database;
    await db.delete('modules', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markSessionSynced(String sessionId) async {
    final db = await _db.database;
    await db.update('sessions', {'synced': 1},
        where: 'id = ?', whereArgs: [sessionId]);
  }
}
