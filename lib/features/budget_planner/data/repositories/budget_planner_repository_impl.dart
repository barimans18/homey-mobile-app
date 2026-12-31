import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../domain/entities/budget_item_entity.dart';
import '../../domain/entities/income_settings_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/recurring_checklist_entity.dart';
import '../../domain/entities/shopping_item_entity.dart';
import '../../domain/repositories/budget_planner_repository.dart';
import '../datasources/budget_planner_local_data_source.dart';
import '../datasources/budget_planner_remote_data_source.dart';
import '../models/budget_item_model.dart';
import '../models/income_settings_model.dart';
import '../models/pocket_model.dart';
import '../models/recurring_checklist_model.dart';
import '../models/shopping_item_model.dart';

/// Implementasi Repository Offline-First + Supabase Realtime
class BudgetPlannerRepositoryImpl implements BudgetPlannerRepository {
  final BudgetPlannerRemoteDataSource _remote;
  final BudgetPlannerLocalDataSource _local;
  final Uuid _uuid;

  BudgetPlannerRepositoryImpl({
    required BudgetPlannerRemoteDataSource remoteDataSource,
    required BudgetPlannerLocalDataSource localDataSource,
    Uuid? uuid,
  })  : _remote = remoteDataSource,
        _local = localDataSource,
        _uuid = uuid ?? const Uuid();

  /// Stream helper offline-first:
  /// 1) Emit cache lokal lebih dulu agar layar langsung terisi saat offline/cold start
  /// 2) Dengarkan stream real-time Supabase, simpan snapshot baru ke cache lokal, dan flush antrean
  Stream<List<T>> _offlineFirstStream<T>({
    required String familyId,
    required String tableName,
    required Stream<List<T>> Function() remoteStreamFactory,
    required T Function(Map<String, dynamic>) fromJson,
    required Map<String, dynamic> Function(T) toJson,
  }) {
    late StreamController<List<T>> controller;
    StreamSubscription<List<T>>? remoteSub;

    controller = StreamController<List<T>>(
      onListen: () async {
        final cachedRows = await _local.readSnapshot(familyId, tableName);
        if (!controller.isClosed && cachedRows.isNotEmpty) {
          controller.add(cachedRows.map(fromJson).toList());
        }

        // Kirim antrean mutasi lokal lebih dulu sebelum stream remote menimpa snapshot
        await syncPendingMutations(familyId);

        remoteSub = remoteStreamFactory().listen(
          (items) async {
            final remainingPending = await _local.getPendingMutations(familyId);
            final hasPendingForTable = remainingPending.any(
              (m) => m.tableName == tableName,
            );

            // Jangan timpa data lokal dengan array kosong jika masih ada mutasi belum tersinkronisasi
            if (items.isEmpty && hasPendingForTable) {
              syncPendingMutations(familyId);
              return;
            }

            if (!controller.isClosed) {
              controller.add(items);
            }
            await _local.saveSnapshot(
              familyId,
              tableName,
              items.map(toJson).toList(),
            );
            if (remainingPending.isNotEmpty) {
              syncPendingMutations(familyId);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (cachedRows.isEmpty && !controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );
      },
      onCancel: () async {
        await remoteSub?.cancel();
      },
    );

    return controller.stream;
  }

  @override
  Stream<List<IncomeSettingsEntity>> watchIncomeSettings(String familyId) {
    return _offlineFirstStream<IncomeSettingsEntity>(
      familyId: familyId,
      tableName: 'income_settings',
      remoteStreamFactory: () => _remote.watchIncomeSettings(familyId),
      fromJson: IncomeSettingsModel.fromJson,
      toJson: (e) => IncomeSettingsModel.fromEntity(e).toJson(),
    );
  }

  @override
  Stream<List<PocketEntity>> watchPockets(String familyId) {
    return _offlineFirstStream<PocketEntity>(
      familyId: familyId,
      tableName: 'pockets',
      remoteStreamFactory: () => _remote.watchPockets(familyId),
      fromJson: PocketModel.fromJson,
      toJson: (e) => PocketModel.fromEntity(e).toJson(),
    );
  }

  @override
  Stream<List<BudgetItemEntity>> watchBudgetItems(String familyId) {
    return _offlineFirstStream<BudgetItemEntity>(
      familyId: familyId,
      tableName: 'budget_items',
      remoteStreamFactory: () => _remote.watchBudgetItems(familyId),
      fromJson: BudgetItemModel.fromJson,
      toJson: (e) => BudgetItemModel.fromEntity(e).toJson(),
    );
  }

  @override
  Stream<List<RecurringChecklistEntity>> watchRecurringChecklists(
    String familyId,
  ) {
    return _offlineFirstStream<RecurringChecklistEntity>(
      familyId: familyId,
      tableName: 'recurring_checklists',
      remoteStreamFactory: () => _remote.watchRecurringChecklists(familyId),
      fromJson: RecurringChecklistModel.fromJson,
      toJson: (e) => RecurringChecklistModel.fromEntity(e).toJson(),
    );
  }

  @override
  Stream<List<ShoppingItemEntity>> watchShoppingItems(String familyId) {
    return _offlineFirstStream<ShoppingItemEntity>(
      familyId: familyId,
      tableName: 'shopping_items',
      remoteStreamFactory: () => _remote.watchShoppingItems(familyId),
      fromJson: ShoppingItemModel.fromJson,
      toJson: (e) => ShoppingItemModel.fromEntity(e).toJson(),
    );
  }

  /// Perbarui snapshot cache lokal secara sinkron ketika mutasi masuk antrean offline
  Future<void> _upsertLocalSnapshotRow(
    String familyId,
    String tableName,
    Map<String, dynamic> row,
  ) async {
    final existing = await _local.readSnapshot(familyId, tableName);
    final id = row['id'];
    final updated = [
      ...existing.where((r) => r['id'] != id),
      row,
    ];
    await _local.saveSnapshot(familyId, tableName, updated);
  }

  Future<void> _deleteLocalSnapshotRow(
    String familyId,
    String tableName,
    String recordId,
  ) async {
    final existing = await _local.readSnapshot(familyId, tableName);
    final updated = existing.where((r) => r['id'] != recordId).toList();
    await _local.saveSnapshot(familyId, tableName, updated);
  }

  @override
  Future<void> upsertIncomeSettings(IncomeSettingsEntity settings) async {
    final model = IncomeSettingsModel.fromEntity(settings);
    final payload = model.toJson();
    try {
      await _remote.upsertIncomeSettings(model);
      await _upsertLocalSnapshotRow(
        settings.familyId,
        'income_settings',
        payload,
      );
    } catch (_) {
      await _upsertLocalSnapshotRow(
        settings.familyId,
        'income_settings',
        payload,
      );
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: settings.familyId,
          tableName: 'income_settings',
          operation: 'upsert',
          recordId: settings.id,
          payload: payload,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> upsertPocket(PocketEntity pocket) async {
    final model = PocketModel.fromEntity(pocket);
    final payload = model.toJson();
    try {
      await _remote.upsertPocket(model);
      await _upsertLocalSnapshotRow(pocket.familyId, 'pockets', payload);
    } catch (_) {
      await _upsertLocalSnapshotRow(pocket.familyId, 'pockets', payload);
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: pocket.familyId,
          tableName: 'pockets',
          operation: 'upsert',
          recordId: pocket.id,
          payload: payload,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> deletePocket(String familyId, String pocketId) async {
    try {
      await _remote.deletePocket(pocketId);
      await _deleteLocalSnapshotRow(familyId, 'pockets', pocketId);
    } catch (_) {
      await _deleteLocalSnapshotRow(familyId, 'pockets', pocketId);
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: familyId,
          tableName: 'pockets',
          operation: 'delete',
          recordId: pocketId,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> upsertBudgetItem(BudgetItemEntity item) async {
    final model = BudgetItemModel.fromEntity(item);
    final payload = model.toJson();
    try {
      await _remote.upsertBudgetItem(model);
      await _upsertLocalSnapshotRow(item.familyId, 'budget_items', payload);
    } catch (_) {
      await _upsertLocalSnapshotRow(item.familyId, 'budget_items', payload);
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: item.familyId,
          tableName: 'budget_items',
          operation: 'upsert',
          recordId: item.id,
          payload: payload,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteBudgetItem(String familyId, String itemId) async {
    try {
      await _remote.deleteBudgetItem(itemId);
      await _deleteLocalSnapshotRow(familyId, 'budget_items', itemId);
    } catch (_) {
      await _deleteLocalSnapshotRow(familyId, 'budget_items', itemId);
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: familyId,
          tableName: 'budget_items',
          operation: 'delete',
          recordId: itemId,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> upsertRecurringChecklist(RecurringChecklistEntity item) async {
    final model = RecurringChecklistModel.fromEntity(item);
    final payload = model.toJson();
    try {
      await _remote.upsertRecurringChecklist(model);
      await _upsertLocalSnapshotRow(
        item.familyId,
        'recurring_checklists',
        payload,
      );
    } catch (_) {
      await _upsertLocalSnapshotRow(
        item.familyId,
        'recurring_checklists',
        payload,
      );
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: item.familyId,
          tableName: 'recurring_checklists',
          operation: 'upsert',
          recordId: item.id,
          payload: payload,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> toggleRecurringChecklist({
    required String familyId,
    required String checklistId,
    required bool isCompleted,
    required String userId,
  }) async {
    try {
      await _remote.toggleRecurringChecklist(
        checklistId: checklistId,
        isCompleted: isCompleted,
        userId: userId,
      );
    } catch (_) {
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: familyId,
          tableName: 'recurring_checklists',
          operation: 'toggle',
          recordId: checklistId,
          payload: {
            'is_completed': isCompleted,
            'completed_at':
                isCompleted ? DateTime.now().toIso8601String() : null,
            'completed_by': isCompleted ? userId : null,
          },
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteRecurringChecklist(
    String familyId,
    String checklistId,
  ) async {
    try {
      await _remote.deleteRecurringChecklist(checklistId);
    } catch (_) {
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: familyId,
          tableName: 'recurring_checklists',
          operation: 'delete',
          recordId: checklistId,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> upsertShoppingItem(ShoppingItemEntity item) async {
    final model = ShoppingItemModel.fromEntity(item);
    try {
      await _remote.upsertShoppingItem(model);
    } catch (_) {
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: item.familyId,
          tableName: 'shopping_items',
          operation: 'upsert',
          recordId: item.id,
          payload: model.toJson(),
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> toggleShoppingItem({
    required String familyId,
    required String shoppingItemId,
    required bool isPurchased,
    required String userId,
  }) async {
    try {
      await _remote.toggleShoppingItem(
        shoppingItemId: shoppingItemId,
        isPurchased: isPurchased,
        userId: userId,
      );
    } catch (_) {
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: familyId,
          tableName: 'shopping_items',
          operation: 'toggle',
          recordId: shoppingItemId,
          payload: {
            'is_purchased': isPurchased,
            'purchased_at':
                isPurchased ? DateTime.now().toIso8601String() : null,
            'purchased_by': isPurchased ? userId : null,
          },
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<void> deleteShoppingItem(
    String familyId,
    String shoppingItemId,
  ) async {
    try {
      await _remote.deleteShoppingItem(shoppingItemId);
    } catch (_) {
      await _local.enqueueMutation(
        PendingSyncMutation(
          id: _uuid.v4(),
          familyId: familyId,
          tableName: 'shopping_items',
          operation: 'delete',
          recordId: shoppingItemId,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<int> syncPendingMutations(String familyId) async {
    final pending = await _local.getPendingMutations(familyId);
    if (pending.isEmpty) return 0;

    int synced = 0;
    for (final mutation in pending) {
      try {
        await _remote.replayMutation(
          tableName: mutation.tableName,
          operation: mutation.operation,
          recordId: mutation.recordId,
          payload: mutation.payload,
        );
        await _local.removePendingMutation(familyId, mutation.id);
        synced++;
      } catch (_) {
        // Berhenti lebih awal jika koneksi masih belum pulih
        break;
      }
    }
    return synced;
  }
}
