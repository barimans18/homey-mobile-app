import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Item antrean mutasi lokal untuk sinkronisasi otomatis saat kembali online
class PendingSyncMutation {
  final String id;
  final String familyId;
  final String tableName;
  final String operation; // 'upsert', 'delete', 'toggle'
  final String recordId;
  final Map<String, dynamic>? payload;
  final int createdAt;

  const PendingSyncMutation({
    required this.id,
    required this.familyId,
    required this.tableName,
    required this.operation,
    required this.recordId,
    this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'family_id': familyId,
        'table_name': tableName,
        'operation': operation,
        'record_id': recordId,
        'payload': payload != null ? jsonEncode(payload) : null,
        'created_at': createdAt,
      };

  factory PendingSyncMutation.fromMap(Map<String, dynamic> map) {
    final rawPayload = map['payload'];
    Map<String, dynamic>? decodedPayload;
    if (rawPayload is String && rawPayload.isNotEmpty) {
      decodedPayload = jsonDecode(rawPayload) as Map<String, dynamic>;
    } else if (rawPayload is Map<String, dynamic>) {
      decodedPayload = rawPayload;
    }

    return PendingSyncMutation(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      tableName: map['table_name'] as String,
      operation: map['operation'] as String,
      recordId: map['record_id'] as String,
      payload: decodedPayload,
      createdAt: (map['created_at'] as num).toInt(),
    );
  }
}

/// Offline-first LocalDataSource:
/// - Mobile (Android/iOS): menggunakan `sqflite` (`homey_budget_cache.db`)
/// - Web (`kIsWeb`): fallback otomatis ke `SharedPreferences` agar bebas error runtime
abstract class BudgetPlannerLocalDataSource {
  Future<List<Map<String, dynamic>>> readSnapshot(String familyId, String table);
  Future<void> saveSnapshot(
    String familyId,
    String table,
    List<Map<String, dynamic>> rows,
  );
  Future<void> enqueueMutation(PendingSyncMutation mutation);
  Future<List<PendingSyncMutation>> getPendingMutations(String familyId);
  Future<void> removePendingMutation(String familyId, String mutationId);
}

class BudgetPlannerLocalDataSourceImpl implements BudgetPlannerLocalDataSource {
  final SharedPreferences _prefs;
  Database? _db;

  BudgetPlannerLocalDataSourceImpl({required SharedPreferences prefs})
      : _prefs = prefs;

  Future<Database?> _getDatabase() async {
    if (kIsWeb) return null;
    if (_db != null) return _db;

    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'homey_budget_cache.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE budget_snapshots (
            cache_key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE pending_sync_queue (
            id TEXT PRIMARY KEY,
            family_id TEXT NOT NULL,
            table_name TEXT NOT NULL,
            operation TEXT NOT NULL,
            record_id TEXT NOT NULL,
            payload TEXT,
            created_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db;
  }

  String _snapshotKey(String familyId, String table) =>
      'budget_cache_${familyId}_$table';

  String _queueWebKey(String familyId) => 'budget_sync_queue_$familyId';

  @override
  Future<List<Map<String, dynamic>>> readSnapshot(
    String familyId,
    String table,
  ) async {
    final key = _snapshotKey(familyId, table);
    try {
      final db = await _getDatabase();
      if (db != null) {
        final result = await db.query(
          'budget_snapshots',
          where: 'cache_key = ?',
          whereArgs: [key],
          limit: 1,
        );
        if (result.isEmpty) return const [];
        final decoded = jsonDecode(result.first['payload'] as String) as List;
        return decoded
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }

      final raw = _prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveSnapshot(
    String familyId,
    String table,
    List<Map<String, dynamic>> rows,
  ) async {
    final key = _snapshotKey(familyId, table);
    final encoded = jsonEncode(rows);
    try {
      final db = await _getDatabase();
      if (db != null) {
        await db.insert(
          'budget_snapshots',
          {
            'cache_key': key,
            'payload': encoded,
            'updated_at': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return;
      }
      await _prefs.setString(key, encoded);
    } catch (_) {
      // Abaikan kegagalan cache lokal agar tidak memutus aliran UI utama
    }
  }

  @override
  Future<void> enqueueMutation(PendingSyncMutation mutation) async {
    try {
      final db = await _getDatabase();
      if (db != null) {
        await db.insert(
          'pending_sync_queue',
          mutation.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return;
      }

      final existing = await getPendingMutations(mutation.familyId);
      final updated = [...existing.where((m) => m.id != mutation.id), mutation];
      await _prefs.setString(
        _queueWebKey(mutation.familyId),
        jsonEncode(updated.map((m) => m.toMap()).toList()),
      );
    } catch (_) {}
  }

  @override
  Future<List<PendingSyncMutation>> getPendingMutations(String familyId) async {
    try {
      final db = await _getDatabase();
      if (db != null) {
        final rows = await db.query(
          'pending_sync_queue',
          where: 'family_id = ?',
          whereArgs: [familyId],
          orderBy: 'created_at ASC',
        );
        return rows.map(PendingSyncMutation.fromMap).toList();
      }

      final raw = _prefs.getString(_queueWebKey(familyId));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => PendingSyncMutation.fromMap(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> removePendingMutation(String familyId, String mutationId) async {
    try {
      final db = await _getDatabase();
      if (db != null) {
        await db.delete(
          'pending_sync_queue',
          where: 'id = ?',
          whereArgs: [mutationId],
        );
        return;
      }

      final existing = await getPendingMutations(familyId);
      final remaining = existing.where((m) => m.id != mutationId).toList();
      await _prefs.setString(
        _queueWebKey(familyId),
        jsonEncode(remaining.map((m) => m.toMap()).toList()),
      );
    } catch (_) {}
  }
}
