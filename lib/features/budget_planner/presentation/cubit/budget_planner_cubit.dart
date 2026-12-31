import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/budget_item_entity.dart';
import '../../domain/entities/income_settings_entity.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/recurring_checklist_entity.dart';
import '../../domain/entities/shopping_item_entity.dart';
import '../../domain/repositories/budget_planner_repository.dart';
import 'budget_planner_state.dart';

/// Cubit pengelola 5 fitur anggaran rumah tangga "Bariman x Andhita 2027"
/// dengan multi-stream real-time Supabase, optimistic update, dan dukungan offline-first.
class BudgetPlannerCubit extends Cubit<BudgetPlannerState> {
  final BudgetPlannerRepository _repository;
  final Uuid _uuid;

  StreamSubscription<List<IncomeSettingsEntity>>? _incomeSub;
  StreamSubscription<List<PocketEntity>>? _pocketsSub;
  StreamSubscription<List<BudgetItemEntity>>? _itemsSub;
  StreamSubscription<List<RecurringChecklistEntity>>? _checklistsSub;
  StreamSubscription<List<ShoppingItemEntity>>? _shoppingSub;

  String? _activeFamilyId;

  BudgetPlannerCubit({
    required BudgetPlannerRepository repository,
    Uuid? uuid,
  })  : _repository = repository,
        _uuid = uuid ?? const Uuid(),
        super(const BudgetPlannerInitial());

  void watchFamilyBudget(String familyId) {
    if (familyId.isEmpty) return;
    if (_activeFamilyId == familyId && state is BudgetPlannerLoaded) return;

    _activeFamilyId = familyId;
    final previousMonth = state is BudgetPlannerLoaded
        ? (state as BudgetPlannerLoaded).selectedMonth
        : HomeyFormatters.normalizePeriodMonth(DateTime.now());

    emit(const BudgetPlannerLoading());
    _cancelSubscriptions();

    // Selalu baca dari `state` terkini agar tidak menimpa `selectedMonth`
    // maupun perubahan optimistik/offline dengan closure basi.
    BudgetPlannerLoaded currentOrInit() {
      final live = state;
      if (live is BudgetPlannerLoaded && live.familyId == familyId) {
        return live;
      }
      return BudgetPlannerLoaded(
        familyId: familyId,
        selectedMonth: previousMonth,
      );
    }

    void emitUpdated(
      BudgetPlannerLoaded Function(BudgetPlannerLoaded current) updater,
    ) {
      if (isClosed) return;
      emit(updater(currentOrInit()));
    }

    _incomeSub = _repository.watchIncomeSettings(familyId).listen(
      (data) => emitUpdated(
        (curr) => curr.copyWith(allIncomeSettings: data, clearFeedback: true),
      ),
      onError: (e) {
        if (state is BudgetPlannerLoading && !isClosed) {
          emit(BudgetPlannerError('Gagal memuat pengaturan pendapatan: $e'));
        }
      },
    );

    _pocketsSub = _repository.watchPockets(familyId).listen(
      (data) => emitUpdated(
        (curr) => curr.copyWith(allPockets: data, clearFeedback: true),
      ),
      onError: (e) {
        if (state is BudgetPlannerLoading && !isClosed) {
          emit(BudgetPlannerError('Gagal memuat daftar Pot anggaran: $e'));
        }
      },
    );

    _itemsSub = _repository.watchBudgetItems(familyId).listen(
      (data) => emitUpdated(
        (curr) => curr.copyWith(allBudgetItems: data, clearFeedback: true),
      ),
      onError: (_) {},
    );

    _checklistsSub = _repository.watchRecurringChecklists(familyId).listen(
      (data) => emitUpdated(
        (curr) => curr.copyWith(
          allRecurringChecklists: data,
          clearFeedback: true,
        ),
      ),
      onError: (_) {},
    );

    _shoppingSub = _repository.watchShoppingItems(familyId).listen(
      (data) => emitUpdated(
        (curr) => curr.copyWith(shoppingItems: data, clearFeedback: true),
      ),
      onError: (_) {},
    );
  }

  void setMonth(DateTime month) {
    final current = state;
    if (current is BudgetPlannerLoaded) {
      emit(current.copyWith(
        selectedMonth: HomeyFormatters.normalizePeriodMonth(month),
        clearFeedback: true,
      ));
    }
  }

  void setPaymentMethodFilter(String filter) {
    final current = state;
    if (current is BudgetPlannerLoaded) {
      emit(current.copyWith(
        paymentMethodFilter: filter,
        clearFeedback: true,
      ));
    }
  }

  void clearFeedback() {
    final current = state;
    if (current is BudgetPlannerLoaded && current.feedbackMessage != null) {
      emit(current.copyWith(clearFeedback: true));
    }
  }

  Future<void> saveIncomeSettings(IncomeSettingsEntity settings) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final updatedList = [
      settings,
      ...current.allIncomeSettings.where(
        (e) => !HomeyFormatters.isSameMonth(e.periodMonth, settings.periodMonth),
      ),
    ];
    emit(current.copyWith(
      allIncomeSettings: updatedList,
      clearFeedback: true,
    ));

    try {
      await _repository.upsertIncomeSettings(settings);
      _emitFeedback('Kalkulator pendapatan tersimpan & tersinkronisasi.');
    } catch (_) {
      _emitFeedback(
        'Disimpan lokal (offline). Akan tersinkronisasi saat online.',
        isWarning: true,
      );
    }
  }

  Future<void> savePocket(PocketEntity pocket) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final updatedList = [
      ...current.allPockets.where((p) => p.id != pocket.id),
      pocket,
    ];
    emit(current.copyWith(allPockets: updatedList, clearFeedback: true));

    try {
      await _repository.upsertPocket(pocket);
      _emitFeedback('Pot "${pocket.name}" berhasil disimpan.');
    } catch (_) {
      _emitFeedback(
        'Pot "${pocket.name}" disimpan lokal (offline) untuk sinkronisasi otomatis.',
        isWarning: true,
      );
    }
  }

  Future<void> deletePocket(String pocketId) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final updatedPockets =
        current.allPockets.where((p) => p.id != pocketId).toList();
    final updatedItems =
        current.allBudgetItems.where((i) => i.pocketId != pocketId).toList();
    emit(current.copyWith(
      allPockets: updatedPockets,
      allBudgetItems: updatedItems,
      clearFeedback: true,
    ));

    try {
      await _repository.deletePocket(current.familyId, pocketId);
      _emitFeedback('Pot anggaran dihapus.');
    } catch (_) {
      _emitFeedback(
        'Penghapusan dijadwalkan saat koneksi kembali.',
        isWarning: true,
      );
    }
  }

  Future<void> saveBudgetItem(BudgetItemEntity item) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final exists = current.allBudgetItems.any((i) => i.id == item.id);
    final updatedItems = exists
        ? current.allBudgetItems
            .map((i) => i.id == item.id ? item : i)
            .toList()
        : [...current.allBudgetItems, item];
    emit(current.copyWith(allBudgetItems: updatedItems, clearFeedback: true));

    try {
      await _repository.upsertBudgetItem(item);
    } catch (_) {
      _emitFeedback(
        'Perubahan item disimpan lokal (offline).',
        isWarning: true,
      );
    }
  }

  /// Stepper cepat Qty (+/-) dengan Optimistic UI
  Future<void> adjustBudgetItemQty(BudgetItemEntity item, double delta) async {
    final nextQty = double.parse((item.qty + delta).toStringAsFixed(2));
    if (nextQty <= 0) return;

    final updated = item.copyWith(
      qty: nextQty,
      updatedAt: DateTime.now(),
    );
    await saveBudgetItem(updated);
  }

  Future<void> toggleBudgetItemPaid(BudgetItemEntity item) async {
    final updated = item.copyWith(
      isPaid: !item.isPaid,
      updatedAt: DateTime.now(),
    );
    await saveBudgetItem(updated);
  }

  Future<void> deleteBudgetItem(String itemId) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final updatedItems =
        current.allBudgetItems.where((i) => i.id != itemId).toList();
    emit(current.copyWith(allBudgetItems: updatedItems, clearFeedback: true));

    try {
      await _repository.deleteBudgetItem(current.familyId, itemId);
    } catch (_) {
      _emitFeedback(
        'Penghapusan item dijadwalkan saat online.',
        isWarning: true,
      );
    }
  }

  Future<void> saveRecurringChecklist(RecurringChecklistEntity item) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final exists = current.allRecurringChecklists.any((c) => c.id == item.id);
    final updated = exists
        ? current.allRecurringChecklists
            .map((c) => c.id == item.id ? item : c)
            .toList()
        : [...current.allRecurringChecklists, item];
    emit(current.copyWith(
      allRecurringChecklists: updated,
      clearFeedback: true,
    ));

    try {
      await _repository.upsertRecurringChecklist(item);
      _emitFeedback('Rutinitas transfer "${item.title}" tersimpan.');
    } catch (_) {
      _emitFeedback(
        'Disimpan lokal (offline) untuk sinkronisasi otomatis.',
        isWarning: true,
      );
    }
  }

  Future<void> toggleRecurringChecklist(
    RecurringChecklistEntity item,
    String userId,
  ) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final nextCompleted = !item.isCompleted;
    final optimistic = item.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? DateTime.now() : null,
      clearCompletedAt: !nextCompleted,
      completedBy: nextCompleted ? userId : null,
      clearCompletedBy: !nextCompleted,
      updatedAt: DateTime.now(),
    );

    final updated = current.allRecurringChecklists
        .map((c) => c.id == item.id ? optimistic : c)
        .toList();
    emit(current.copyWith(
      allRecurringChecklists: updated,
      clearFeedback: true,
    ));

    try {
      await _repository.toggleRecurringChecklist(
        familyId: current.familyId,
        checklistId: item.id,
        isCompleted: nextCompleted,
        userId: userId,
      );
    } catch (_) {
      _emitFeedback(
        'Status checklist dicatat lokal (offline). Akan sinkron saat online.',
        isWarning: true,
      );
    }
  }

  Future<void> deleteRecurringChecklist(String checklistId) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final updated = current.allRecurringChecklists
        .where((c) => c.id != checklistId)
        .toList();
    emit(current.copyWith(
      allRecurringChecklists: updated,
      clearFeedback: true,
    ));

    try {
      await _repository.deleteRecurringChecklist(current.familyId, checklistId);
    } catch (_) {
      _emitFeedback(
        'Penghapusan checklist dijadwalkan saat online.',
        isWarning: true,
      );
    }
  }

  /// Kirim sub-item dari Pos Anak (Gamila) atau Pot lain ke tabel `shopping_items`
  Future<void> pushBudgetItemToShoppingList({
    required PocketEntity pocket,
    required BudgetItemEntity item,
    required String userId,
  }) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final alreadyPending = current.shoppingItems.any(
      (s) => !s.isPurchased && s.budgetItemId == item.id,
    );
    if (alreadyPending) {
      _emitFeedback(
        '"${item.itemName}" sudah ada di Daftar Belanja.',
        isWarning: true,
      );
      return;
    }

    final shoppingItem = ShoppingItemEntity(
      id: _uuid.v4(),
      familyId: current.familyId,
      sourceType: pocket.isKidsPocket ? 'kids_budget' : 'pocket_budget',
      pocketId: pocket.id,
      budgetItemId: item.id,
      itemName: item.itemName,
      qty: item.qty,
      unit: item.unit,
      estimatedUnitPrice: item.unitPrice,
      paymentMethod: item.paymentMethod ?? pocket.paymentMethod,
      isPurchased: false,
      notes: 'Dari ${pocket.name}',
      createdBy: userId,
      updatedAt: DateTime.now(),
    );

    await saveShoppingItem(
      shoppingItem,
      successMessage: '"${item.itemName}" dikirim ke Daftar Belanja.',
    );
  }

  Future<void> saveShoppingItem(
    ShoppingItemEntity item, {
    String? successMessage,
  }) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final exists = current.shoppingItems.any((s) => s.id == item.id);
    final updated = exists
        ? current.shoppingItems.map((s) => s.id == item.id ? item : s).toList()
        : [item, ...current.shoppingItems];
    emit(current.copyWith(shoppingItems: updated, clearFeedback: true));

    try {
      await _repository.upsertShoppingItem(item);
      if (successMessage != null) _emitFeedback(successMessage);
    } catch (_) {
      _emitFeedback(
        '"${item.itemName}" disimpan di Daftar Belanja lokal (offline).',
        isWarning: true,
      );
    }
  }

  Future<void> toggleShoppingItem(
    ShoppingItemEntity item,
    String userId,
  ) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final nextPurchased = !item.isPurchased;
    final optimistic = item.copyWith(
      isPurchased: nextPurchased,
      purchasedAt: nextPurchased ? DateTime.now() : null,
      clearPurchasedAt: !nextPurchased,
      purchasedBy: nextPurchased ? userId : null,
      clearPurchasedBy: !nextPurchased,
      updatedAt: DateTime.now(),
    );

    final updated = current.shoppingItems
        .map((s) => s.id == item.id ? optimistic : s)
        .toList();
    emit(current.copyWith(shoppingItems: updated, clearFeedback: true));

    try {
      await _repository.toggleShoppingItem(
        familyId: current.familyId,
        shoppingItemId: item.id,
        isPurchased: nextPurchased,
        userId: userId,
      );
    } catch (_) {
      _emitFeedback(
        'Status belanja tersimpan lokal (offline).',
        isWarning: true,
      );
    }
  }

  Future<void> deleteShoppingItem(String shoppingItemId) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final updated =
        current.shoppingItems.where((s) => s.id != shoppingItemId).toList();
    emit(current.copyWith(shoppingItems: updated, clearFeedback: true));

    try {
      await _repository.deleteShoppingItem(current.familyId, shoppingItemId);
    } catch (_) {
      _emitFeedback(
        'Penghapusan item belanja dijadwalkan saat online.',
        isWarning: true,
      );
    }
  }

  /// Membuat kerangka Pot & Rutinitas Gajian "Bariman x Andhita 2027"
  /// dengan nominal awal 0 (tanpa angka fiktif) agar pasangan tinggal mengisi harga riil.
  Future<void> createStarterTemplate({required String userId}) async {
    final current = state;
    if (current is! BudgetPlannerLoaded) return;

    final now = DateTime.now();
    final month = current.selectedMonth;
    final familyId = current.familyId;

    final potDapur = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Pot 1 Dapur Pokok',
      pocketType: PocketType.regular,
      paymentMethod: PaymentMethod.cash,
      sortOrder: 1,
      createdBy: userId,
      updatedAt: now,
    );
    final potPapah = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Pot 2 Papah',
      pocketType: PocketType.regular,
      paymentMethod: PaymentMethod.cash,
      sortOrder: 2,
      createdBy: userId,
      updatedAt: now,
    );
    final potBensin = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Pot 3 Bensin',
      pocketType: PocketType.regular,
      paymentMethod: PaymentMethod.cash,
      sortOrder: 3,
      createdBy: userId,
      updatedAt: now,
    );
    final potBekel = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Pot 4 Bekel',
      pocketType: PocketType.regular,
      paymentMethod: PaymentMethod.cash,
      sortOrder: 4,
      createdBy: userId,
      updatedAt: now,
    );
    final potGamila = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Pot Gamila',
      pocketType: PocketType.kids,
      paymentMethod: PaymentMethod.cash,
      sortOrder: 5,
      createdBy: userId,
      updatedAt: now,
    );
    final potLangganan = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Langganan & Tagihan Bulanan',
      pocketType: PocketType.subscription,
      paymentMethod: PaymentMethod.cashless,
      sortOrder: 6,
      createdBy: userId,
      updatedAt: now,
    );
    final potTabungan = PocketEntity(
      id: _uuid.v4(),
      familyId: familyId,
      periodMonth: month,
      name: 'Tabungan Rutin',
      pocketType: PocketType.savings,
      paymentMethod: PaymentMethod.cashless,
      sortOrder: 7,
      createdBy: userId,
      updatedAt: now,
    );

    final starterPockets = [
      potDapur,
      potPapah,
      potBensin,
      potBekel,
      potGamila,
      potLangganan,
      potTabungan,
    ];

    final starterItems = [
      BudgetItemEntity(
        id: _uuid.v4(),
        familyId: familyId,
        pocketId: potGamila.id,
        itemName: 'Susu',
        qty: 1,
        unit: 'kaleng',
        unitPrice: 0,
        createdBy: userId,
        updatedAt: now,
      ),
      BudgetItemEntity(
        id: _uuid.v4(),
        familyId: familyId,
        pocketId: potGamila.id,
        itemName: 'Pampers',
        qty: 1,
        unit: 'pack',
        unitPrice: 0,
        createdBy: userId,
        updatedAt: now,
      ),
      BudgetItemEntity(
        id: _uuid.v4(),
        familyId: familyId,
        pocketId: potGamila.id,
        itemName: 'Snack Gamila',
        qty: 1,
        unit: 'paket',
        unitPrice: 0,
        createdBy: userId,
        updatedAt: now,
      ),
      for (final subName in ['iCloud', 'Google Pro', 'Internet', 'Listrik', 'IPL + Air'])
        BudgetItemEntity(
          id: _uuid.v4(),
          familyId: familyId,
          pocketId: potLangganan.id,
          itemName: subName,
          qty: 1,
          unit: 'bulan',
          unitPrice: 0,
          paymentMethod: PaymentMethod.cashless,
          createdBy: userId,
          updatedAt: now,
        ),
      BudgetItemEntity(
        id: _uuid.v4(),
        familyId: familyId,
        pocketId: potTabungan.id,
        itemName: 'Emas Pegadaian',
        qty: 1,
        unit: 'bulan',
        unitPrice: 0,
        paymentMethod: PaymentMethod.cashless,
        createdBy: userId,
        updatedAt: now,
      ),
    ];

    final starterRoutes = [
      for (final entry in [
        ('Internet', 1, potLangganan.id),
        ('IPL + Air', 2, potLangganan.id),
        ('Emas Pegadaian', 3, potTabungan.id),
      ])
        RecurringChecklistEntity(
          id: _uuid.v4(),
          familyId: familyId,
          periodMonth: month,
          routeGroup: 'TF BTN ke BCA',
          sourceAccount: 'BTN',
          destinationAccount: 'BCA',
          title: entry.$1,
          amount: 0,
          paymentMethod: PaymentMethod.cashless,
          pocketId: entry.$3,
          sortOrder: entry.$2,
          createdBy: userId,
          updatedAt: now,
        ),
    ];

    for (final pocket in starterPockets) {
      await savePocket(pocket);
    }
    for (final item in starterItems) {
      await saveBudgetItem(item);
    }
    for (final route in starterRoutes) {
      await saveRecurringChecklist(route);
    }
    _emitFeedback(
      'Kerangka Pot & Rutinitas Gajian siap. Silakan isi harga satuan & nominal riil.',
    );
  }

  void _emitFeedback(String message, {bool isWarning = false}) {
    final current = state;
    if (current is BudgetPlannerLoaded && !isClosed) {
      emit(current.copyWith(
        feedbackMessage: message,
        isFeedbackWarning: isWarning,
      ));
    }
  }

  void _cancelSubscriptions() {
    _incomeSub?.cancel();
    _pocketsSub?.cancel();
    _itemsSub?.cancel();
    _checklistsSub?.cancel();
    _shoppingSub?.cancel();
  }

  @override
  Future<void> close() {
    _cancelSubscriptions();
    return super.close();
  }
}
