import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/budget_item_model.dart';
import '../models/income_settings_model.dart';
import '../models/pocket_model.dart';
import '../models/recurring_checklist_model.dart';
import '../models/shopping_item_model.dart';

abstract class BudgetPlannerRemoteDataSource {
  Stream<List<IncomeSettingsModel>> watchIncomeSettings(String familyId);
  Stream<List<PocketModel>> watchPockets(String familyId);
  Stream<List<BudgetItemModel>> watchBudgetItems(String familyId);
  Stream<List<RecurringChecklistModel>> watchRecurringChecklists(String familyId);
  Stream<List<ShoppingItemModel>> watchShoppingItems(String familyId);

  Future<void> upsertIncomeSettings(IncomeSettingsModel model);
  Future<void> upsertPocket(PocketModel model);
  Future<void> deletePocket(String pocketId);
  Future<void> upsertBudgetItem(BudgetItemModel model);
  Future<void> deleteBudgetItem(String itemId);
  Future<void> upsertRecurringChecklist(RecurringChecklistModel model);
  Future<void> toggleRecurringChecklist({
    required String checklistId,
    required bool isCompleted,
    required String userId,
  });
  Future<void> deleteRecurringChecklist(String checklistId);
  Future<void> upsertShoppingItem(ShoppingItemModel model);
  Future<void> toggleShoppingItem({
    required String shoppingItemId,
    required bool isPurchased,
    required String userId,
  });
  Future<void> deleteShoppingItem(String shoppingItemId);

  /// Eksekusi payload raw dari pending_sync_queue saat koneksi kembali
  Future<void> replayMutation({
    required String tableName,
    required String operation,
    required String recordId,
    Map<String, dynamic>? payload,
  });
}

class BudgetPlannerRemoteDataSourceImpl implements BudgetPlannerRemoteDataSource {
  final SupabaseClient _client;

  BudgetPlannerRemoteDataSourceImpl({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  @override
  Stream<List<IncomeSettingsModel>> watchIncomeSettings(String familyId) {
    return _client
        .from('income_settings')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('period_month', ascending: false)
        .map((rows) => rows.map(IncomeSettingsModel.fromJson).toList());
  }

  @override
  Stream<List<PocketModel>> watchPockets(String familyId) {
    return _client
        .from('pockets')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('sort_order', ascending: true)
        .map((rows) => rows.map(PocketModel.fromJson).toList());
  }

  @override
  Stream<List<BudgetItemModel>> watchBudgetItems(String familyId) {
    return _client
        .from('budget_items')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(BudgetItemModel.fromJson).toList());
  }

  @override
  Stream<List<RecurringChecklistModel>> watchRecurringChecklists(String familyId) {
    return _client
        .from('recurring_checklists')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('sort_order', ascending: true)
        .map((rows) => rows.map(RecurringChecklistModel.fromJson).toList());
  }

  @override
  Stream<List<ShoppingItemModel>> watchShoppingItems(String familyId) {
    return _client
        .from('shopping_items')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(ShoppingItemModel.fromJson).toList());
  }

  @override
  Future<void> upsertIncomeSettings(IncomeSettingsModel model) async {
    await _client
        .from('income_settings')
        .upsert(model.toJson(), onConflict: 'family_id,period_month');
  }

  @override
  Future<void> upsertPocket(PocketModel model) async {
    await _client.from('pockets').upsert(model.toJson());
  }

  @override
  Future<void> deletePocket(String pocketId) async {
    await _client.from('pockets').delete().eq('id', pocketId);
  }

  @override
  Future<void> upsertBudgetItem(BudgetItemModel model) async {
    await _client.from('budget_items').upsert(model.toJson());
  }

  @override
  Future<void> deleteBudgetItem(String itemId) async {
    await _client.from('budget_items').delete().eq('id', itemId);
  }

  @override
  Future<void> upsertRecurringChecklist(RecurringChecklistModel model) async {
    await _client.from('recurring_checklists').upsert(model.toJson());
  }

  @override
  Future<void> toggleRecurringChecklist({
    required String checklistId,
    required bool isCompleted,
    required String userId,
  }) async {
    await _client.from('recurring_checklists').update({
      'is_completed': isCompleted,
      'completed_at': isCompleted ? DateTime.now().toIso8601String() : null,
      'completed_by': isCompleted ? userId : null,
    }).eq('id', checklistId);
  }

  @override
  Future<void> deleteRecurringChecklist(String checklistId) async {
    await _client.from('recurring_checklists').delete().eq('id', checklistId);
  }

  @override
  Future<void> upsertShoppingItem(ShoppingItemModel model) async {
    await _client.from('shopping_items').upsert(model.toJson());
  }

  @override
  Future<void> toggleShoppingItem({
    required String shoppingItemId,
    required bool isPurchased,
    required String userId,
  }) async {
    await _client.from('shopping_items').update({
      'is_purchased': isPurchased,
      'purchased_at': isPurchased ? DateTime.now().toIso8601String() : null,
      'purchased_by': isPurchased ? userId : null,
    }).eq('id', shoppingItemId);
  }

  @override
  Future<void> deleteShoppingItem(String shoppingItemId) async {
    await _client.from('shopping_items').delete().eq('id', shoppingItemId);
  }

  @override
  Future<void> replayMutation({
    required String tableName,
    required String operation,
    required String recordId,
    Map<String, dynamic>? payload,
  }) async {
    if (operation == 'delete') {
      await _client.from(tableName).delete().eq('id', recordId);
      return;
    }
    if (operation == 'toggle' && payload != null) {
      await _client.from(tableName).update(payload).eq('id', recordId);
      return;
    }
    if (operation == 'upsert' && payload != null) {
      if (tableName == 'income_settings') {
        await _client
            .from(tableName)
            .upsert(payload, onConflict: 'family_id,period_month');
      } else {
        await _client.from(tableName).upsert(payload);
      }
    }
  }
}
