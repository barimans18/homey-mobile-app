import '../entities/budget_item_entity.dart';
import '../entities/income_settings_entity.dart';
import '../entities/pocket_entity.dart';
import '../entities/recurring_checklist_entity.dart';
import '../entities/shopping_item_entity.dart';

/// Kontrak Repository untuk Budget Planner, Pockets, Rutinitas Gajian & Daftar Belanja
/// Mendukung real-time streaming Supabase dan offline-first local cache.
abstract class BudgetPlannerRepository {
  Stream<List<IncomeSettingsEntity>> watchIncomeSettings(String familyId);
  Stream<List<PocketEntity>> watchPockets(String familyId);
  Stream<List<BudgetItemEntity>> watchBudgetItems(String familyId);
  Stream<List<RecurringChecklistEntity>> watchRecurringChecklists(String familyId);
  Stream<List<ShoppingItemEntity>> watchShoppingItems(String familyId);

  Future<void> upsertIncomeSettings(IncomeSettingsEntity settings);

  Future<void> upsertPocket(PocketEntity pocket);
  Future<void> deletePocket(String familyId, String pocketId);

  Future<void> upsertBudgetItem(BudgetItemEntity item);
  Future<void> deleteBudgetItem(String familyId, String itemId);

  Future<void> upsertRecurringChecklist(RecurringChecklistEntity item);
  Future<void> toggleRecurringChecklist({
    required String familyId,
    required String checklistId,
    required bool isCompleted,
    required String userId,
  });
  Future<void> deleteRecurringChecklist(String familyId, String checklistId);

  Future<void> upsertShoppingItem(ShoppingItemEntity item);
  Future<void> toggleShoppingItem({
    required String familyId,
    required String shoppingItemId,
    required bool isPurchased,
    required String userId,
  });
  Future<void> deleteShoppingItem(String familyId, String shoppingItemId);

  /// Kirim ulang antrean mutasi offline (pending_sync_queue) ke Supabase saat online
  Future<int> syncPendingMutations(String familyId);
}
