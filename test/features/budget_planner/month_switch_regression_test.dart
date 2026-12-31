import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:homey/features/budget_planner/domain/entities/budget_item_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/income_settings_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/pocket_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/recurring_checklist_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/shopping_item_entity.dart';
import 'package:homey/features/budget_planner/domain/repositories/budget_planner_repository.dart';
import 'package:homey/features/budget_planner/presentation/cubit/budget_planner_cubit.dart';
import 'package:homey/features/budget_planner/presentation/cubit/budget_planner_state.dart';
import 'package:homey/features/finance/domain/entities/transaction_entity.dart';
import 'package:homey/features/finance/domain/repositories/finance_repository.dart';
import 'package:homey/features/finance/presentation/cubit/finance_cubit.dart';
import 'package:homey/features/finance/presentation/cubit/finance_state.dart';

class _FakeFinanceRepository implements FinanceRepository {
  final controller = StreamController<List<TransactionEntity>>.broadcast();

  @override
  Stream<List<TransactionEntity>> watchFamilyTransactions(String familyId) =>
      controller.stream;

  @override
  Future<List<TransactionEntity>> getFamilyTransactions(String familyId) async =>
      const [];

  @override
  Future<void> createTransaction(TransactionEntity transaction) async {}

  @override
  Future<void> deleteTransaction(String transactionId) async {}
}

class _FakeBudgetPlannerRepository implements BudgetPlannerRepository {
  final incomeController = StreamController<List<IncomeSettingsEntity>>.broadcast();
  final pocketsController = StreamController<List<PocketEntity>>.broadcast();
  final itemsController = StreamController<List<BudgetItemEntity>>.broadcast();
  final checklistsController =
      StreamController<List<RecurringChecklistEntity>>.broadcast();
  final shoppingController = StreamController<List<ShoppingItemEntity>>.broadcast();

  final List<PocketEntity> remotePockets = [];
  final List<BudgetItemEntity> remoteItems = [];
  final List<RecurringChecklistEntity> remoteChecklists = [];
  bool failRemoteWrites = false;

  @override
  Stream<List<IncomeSettingsEntity>> watchIncomeSettings(String familyId) =>
      incomeController.stream;

  @override
  Stream<List<PocketEntity>> watchPockets(String familyId) =>
      pocketsController.stream;

  @override
  Stream<List<BudgetItemEntity>> watchBudgetItems(String familyId) =>
      itemsController.stream;

  @override
  Stream<List<RecurringChecklistEntity>> watchRecurringChecklists(
    String familyId,
  ) =>
      checklistsController.stream;

  @override
  Stream<List<ShoppingItemEntity>> watchShoppingItems(String familyId) =>
      shoppingController.stream;

  @override
  Future<void> upsertIncomeSettings(IncomeSettingsEntity settings) async {
    if (failRemoteWrites) throw Exception('offline');
  }

  @override
  Future<void> upsertPocket(PocketEntity pocket) async {
    if (failRemoteWrites) throw Exception('offline');
    remotePockets.removeWhere((p) => p.id == pocket.id);
    remotePockets.add(pocket);
    pocketsController.add(List.of(remotePockets));
  }

  @override
  Future<void> deletePocket(String familyId, String pocketId) async {
    remotePockets.removeWhere((p) => p.id == pocketId);
    pocketsController.add(List.of(remotePockets));
  }

  @override
  Future<void> upsertBudgetItem(BudgetItemEntity item) async {
    if (failRemoteWrites) throw Exception('offline');
    remoteItems.removeWhere((i) => i.id == item.id);
    remoteItems.add(item);
    itemsController.add(List.of(remoteItems));
  }

  @override
  Future<void> deleteBudgetItem(String familyId, String itemId) async {}

  @override
  Future<void> upsertRecurringChecklist(RecurringChecklistEntity item) async {
    if (failRemoteWrites) throw Exception('offline');
    remoteChecklists.removeWhere((c) => c.id == item.id);
    remoteChecklists.add(item);
    checklistsController.add(List.of(remoteChecklists));
  }

  @override
  Future<void> toggleRecurringChecklist({
    required String familyId,
    required String checklistId,
    required bool isCompleted,
    required String userId,
  }) async {}

  @override
  Future<void> deleteRecurringChecklist(
    String familyId,
    String checklistId,
  ) async {}

  @override
  Future<void> upsertShoppingItem(ShoppingItemEntity item) async {}

  @override
  Future<void> toggleShoppingItem({
    required String familyId,
    required String shoppingItemId,
    required bool isPurchased,
    required String userId,
  }) async {}

  @override
  Future<void> deleteShoppingItem(
    String familyId,
    String shoppingItemId,
  ) async {}

  @override
  Future<int> syncPendingMutations(String familyId) async => 0;

  Future<void> dispose() async {
    await incomeController.close();
    await pocketsController.close();
    await itemsController.close();
    await checklistsController.close();
    await shoppingController.close();
  }
}

void main() {
  test('FinanceCubit.changeMonth mundur dari Januari 2027 harus kembali ke Desember 2026 (bukan Desember 2027)', () async {
    final repo = _FakeFinanceRepository();
    final cubit = FinanceCubit(financeRepository: repo);

    cubit.watchFamilyTransactions('fam-1');
    repo.controller.add(const []);
    await Future<void>.delayed(Duration.zero);

    cubit.setMonth(DateTime(2026, 12, 1));
    expect((cubit.state as FinanceLoaded).selectedMonth, DateTime(2026, 12));

    // Maju ke Januari 2027
    cubit.changeMonth(1);
    expect((cubit.state as FinanceLoaded).selectedMonth, DateTime(2027, 1));

    // Mundur kembali ke Desember 2026
    cubit.changeMonth(-1);
    expect(
      (cubit.state as FinanceLoaded).selectedMonth,
      DateTime(2026, 12),
      reason: 'Mundur 1 bulan dari Jan 2027 wajib kembali ke Des 2026',
    );

    await cubit.close();
    await repo.controller.close();
  });

  test('BudgetPlannerCubit mempertahankan selectedMonth dan starter pockets saat stream lain emit atau ganti bulan bolak-balik', () async {
    final repo = _FakeBudgetPlannerRepository();
    final cubit = BudgetPlannerCubit(repository: repo);

    cubit.watchFamilyBudget('fam-1');
    // Awalnya semua stream emit kosong
    repo.pocketsController.add(const []);
    repo.itemsController.add(const []);
    repo.checklistsController.add(const []);
    repo.shoppingController.add(const []);
    await Future<void>.delayed(Duration.zero);

    // Pindah ke Januari 2027 lalu buat kerangka Bariman x Andhita
    cubit.setMonth(DateTime(2027, 1, 1));
    await cubit.createStarterTemplate(userId: 'user-1');
    await Future<void>.delayed(Duration.zero);

    // Pastikan bulan tidak lompat balik akibat stale closure saat stream emit!
    final afterCreate = cubit.state as BudgetPlannerLoaded;
    expect(afterCreate.selectedMonth, DateTime(2027, 1, 1));
    expect(afterCreate.monthPockets.length, 7);

    // Pindah ke Februari 2027 -> kosong
    cubit.setMonth(DateTime(2027, 2, 1));
    expect((cubit.state as BudgetPlannerLoaded).monthPockets, isEmpty);

    // Stream lain (shopping) emit saat sedang di Februari 2027
    repo.shoppingController.add(const []);
    await Future<void>.delayed(Duration.zero);
    expect((cubit.state as BudgetPlannerLoaded).selectedMonth, DateTime(2027, 2, 1));

    // Kembali ke Januari 2027 -> 7 pockets tetap utuh!
    cubit.setMonth(DateTime(2027, 1, 1));
    expect((cubit.state as BudgetPlannerLoaded).monthPockets.length, 7);

    await cubit.close();
    await repo.dispose();
  });

  test('BudgetPlannerCubit tidak menghapus optimistic pockets jika remote write gagal (offline/RLS) dan stream lain emit', () async {
    final repo = _FakeBudgetPlannerRepository()..failRemoteWrites = true;
    final cubit = BudgetPlannerCubit(repository: repo);

    cubit.watchFamilyBudget('fam-1');
    repo.pocketsController.add(const []);
    repo.shoppingController.add(const []);
    await Future<void>.delayed(Duration.zero);

    cubit.setMonth(DateTime(2026, 12, 1));
    await cubit.createStarterTemplate(userId: 'user-1');

    // Ganti bulan lalu kembali
    cubit.setMonth(DateTime(2027, 1, 1));
    repo.shoppingController.add(const []);
    await Future<void>.delayed(Duration.zero);

    cubit.setMonth(DateTime(2026, 12, 1));
    expect(
      (cubit.state as BudgetPlannerLoaded).monthPockets.length,
      7,
      reason: 'Pockets yang sudah dibuat secara optimistik tidak boleh terhapus oleh stream lain',
    );

    await cubit.close();
    await repo.dispose();
  });
}
