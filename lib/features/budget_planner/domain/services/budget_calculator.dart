import 'package:equatable/equatable.dart';

import '../../../finance/domain/entities/transaction_entity.dart';
import '../entities/budget_item_entity.dart';
import '../entities/income_settings_entity.dart';
import '../entities/payment_method.dart';
import '../entities/pocket_entity.dart';
import '../entities/recurring_checklist_entity.dart';

/// Ringkasan satu Pot beserta daftar sub-item & realisasi pengeluarannya
class PocketSummary extends Equatable {
  final PocketEntity pocket;
  final List<BudgetItemEntity> items;
  final double effectiveBudget;
  final double cashAmount;
  final double cashlessAmount;
  final double spentAmount;

  const PocketSummary({
    required this.pocket,
    required this.items,
    required this.effectiveBudget,
    required this.cashAmount,
    required this.cashlessAmount,
    required this.spentAmount,
  });

  double get remainingAmount => effectiveBudget - spentAmount;
  double get progressRatio =>
      effectiveBudget <= 0 ? 0.0 : (spentAmount / effectiveBudget).clamp(0.0, 1.0);
  bool get isOverBudget => effectiveBudget > 0 && spentAmount > effectiveBudget;

  @override
  List<Object?> get props => [
        pocket,
        items,
        effectiveBudget,
        cashAmount,
        cashlessAmount,
        spentAmount,
      ];
}

/// Kelompok checklist Rutinitas Gajian per rute transfer (misal: TF BTN ke BCA)
class RoutingGroupSummary extends Equatable {
  final String routeGroup;
  final String sourceAccount;
  final String destinationAccount;
  final List<RecurringChecklistEntity> items;
  final double totalAmount;
  final double completedAmount;
  final int completedCount;

  const RoutingGroupSummary({
    required this.routeGroup,
    required this.sourceAccount,
    required this.destinationAccount,
    required this.items,
    required this.totalAmount,
    required this.completedAmount,
    required this.completedCount,
  });

  int get totalCount => items.length;
  bool get isAllCompleted => items.isNotEmpty && completedCount == items.length;
  double get progressRatio =>
      items.isEmpty ? 0.0 : (completedCount / items.length).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [
        routeGroup,
        sourceAccount,
        destinationAccount,
        items,
        totalAmount,
        completedAmount,
        completedCount,
      ];
}

/// Hasil agregasi murni seluruh kalkulasi bulanan "Bariman x Andhita 2027"
class BudgetSummary extends Equatable {
  final double gajiThpSuami;
  final double gajiThpIstri;
  final double gajiThp; // Joint Income: THP Suami + THP Istri + Pemasukan Lain
  final double gajiEstimasi; // Total Estimasi Bersama (Suami + Istri)
  final double gajiLebih;
  final int daysInPeriod;
  final double totalFixedExpenses;
  final double remainingMonthlyPool;
  final double dailySafeToSpend;
  final bool isDeficit;
  final double deficitAmount;
  final double totalCashWithdrawal;
  final double totalCashlessAllocation;
  final List<PocketSummary> pocketSummaries;
  final List<RoutingGroupSummary> routingGroups;
  final int completedRoutingCount;
  final int totalRoutingCount;

  const BudgetSummary({
    this.gajiThpSuami = 0,
    this.gajiThpIstri = 0,
    required this.gajiThp,
    required this.gajiEstimasi,
    required this.gajiLebih,
    required this.daysInPeriod,
    required this.totalFixedExpenses,
    required this.remainingMonthlyPool,
    required this.dailySafeToSpend,
    required this.isDeficit,
    required this.deficitAmount,
    required this.totalCashWithdrawal,
    required this.totalCashlessAllocation,
    required this.pocketSummaries,
    required this.routingGroups,
    required this.completedRoutingCount,
    required this.totalRoutingCount,
  });

  double get totalAllocatedBudget =>
      totalCashWithdrawal + totalCashlessAllocation;

  @override
  List<Object?> get props => [
        gajiThpSuami,
        gajiThpIstri,
        gajiThp,
        gajiEstimasi,
        gajiLebih,
        daysInPeriod,
        totalFixedExpenses,
        remainingMonthlyPool,
        dailySafeToSpend,
        isDeficit,
        deficitAmount,
        totalCashWithdrawal,
        totalCashlessAllocation,
        pocketSummaries,
        routingGroups,
        completedRoutingCount,
        totalRoutingCount,
      ];
}

/// Pure Domain Calculator (tanpa ketergantungan Flutter UI atau Supabase SDK)
/// Mematuhi docs/skills.md Bagian 1: seluruh rumus finansial berada di layer domain.
class BudgetCalculator {
  const BudgetCalculator._();

  /// Menghitung ringkasan anggaran bulanan secara deterministik
  static BudgetSummary calculate({
    required IncomeSettingsEntity? incomeSettings,
    required List<PocketEntity> pockets,
    required List<BudgetItemEntity> budgetItems,
    required List<RecurringChecklistEntity> recurringChecklists,
    List<TransactionEntity> monthTransactions = const [],
  }) {
    final gajiThpSuami = incomeSettings?.gajiThpSuami ?? 0.0;
    final gajiThpIstri = incomeSettings?.gajiThpIstri ?? 0.0;
    final gajiThp = incomeSettings?.gajiThp ?? 0.0;
    final gajiEstimasi = incomeSettings?.totalGajiEstimasi ?? 0.0;
    final gajiLebih = incomeSettings?.gajiLebih ?? 0.0;
    final daysInPeriod =
        (incomeSettings?.daysInPeriod ?? 30).clamp(1, 31);

    // Kelompokkan budget_items berdasarkan pocketId
    final Map<String, List<BudgetItemEntity>> itemsByPocket = {};
    for (final item in budgetItems) {
      if (item.pocketId != null) {
        itemsByPocket.putIfAbsent(item.pocketId!, () => []).add(item);
      }
    }

    // Hitung pengeluaran aktual per pocketId dari transaksi bulan berjalan
    final Map<String, double> spentByPocket = {};
    for (final tx in monthTransactions) {
      if (tx.isExpense && tx.pocketId != null) {
        spentByPocket[tx.pocketId!] =
            (spentByPocket[tx.pocketId!] ?? 0.0) + tx.amount;
      }
    }

    double totalFixedExpenses = 0.0;
    double totalCashWithdrawal = 0.0;
    double totalCashlessAllocation = 0.0;

    final sortedPockets = [...pockets]
      ..sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        if (orderCmp != 0) return orderCmp;
        return a.name.compareTo(b.name);
      });

    final List<PocketSummary> pocketSummaries = [];

    for (final pocket in sortedPockets) {
      final pocketItems = itemsByPocket[pocket.id] ?? const <BudgetItemEntity>[];

      double effectiveBudget = 0.0;
      double cashAmount = 0.0;
      double cashlessAmount = 0.0;

      if (pocketItems.isNotEmpty) {
        for (final item in pocketItems) {
          final sub = item.subtotal;
          effectiveBudget += sub;
          final method = item.paymentMethod ?? pocket.paymentMethod;
          if (method == PaymentMethod.cash) {
            cashAmount += sub;
          } else {
            cashlessAmount += sub;
          }
        }
      } else {
        effectiveBudget = pocket.manualBudgetAmount;
        if (pocket.paymentMethod == PaymentMethod.cash) {
          cashAmount = effectiveBudget;
        } else {
          cashlessAmount = effectiveBudget;
        }
      }

      if (pocket.isFixedExpense) {
        totalFixedExpenses += effectiveBudget;
      }
      totalCashWithdrawal += cashAmount;
      totalCashlessAllocation += cashlessAmount;

      pocketSummaries.add(
        PocketSummary(
          pocket: pocket,
          items: pocketItems,
          effectiveBudget: _round2(effectiveBudget),
          cashAmount: _round2(cashAmount),
          cashlessAmount: _round2(cashlessAmount),
          spentAmount: _round2(spentByPocket[pocket.id] ?? 0.0),
        ),
      );
    }

    final remainingMonthlyPool = _round2(gajiThp - totalFixedExpenses);
    final isDeficit = remainingMonthlyPool < 0;
    final deficitAmount = isDeficit ? remainingMonthlyPool.abs() : 0.0;
    final dailySafeToSpend = _round2(remainingMonthlyPool / daysInPeriod);

    // Kelompokkan Rutinitas Gajian per routeGroup
    final sortedChecklists = [...recurringChecklists]
      ..sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        if (orderCmp != 0) return orderCmp;
        return a.title.compareTo(b.title);
      });

    final Map<String, List<RecurringChecklistEntity>> groupedRouting = {};
    for (final item in sortedChecklists) {
      groupedRouting.putIfAbsent(item.routeGroup, () => []).add(item);
    }

    int completedRoutingCount = 0;
    final List<RoutingGroupSummary> routingGroups = [];
    for (final entry in groupedRouting.entries) {
      final list = entry.value;
      double totalAmt = 0.0;
      double completedAmt = 0.0;
      int doneCount = 0;
      for (final item in list) {
        totalAmt += item.amount;
        if (item.isCompleted) {
          doneCount++;
          completedAmt += item.amount;
        }
      }
      completedRoutingCount += doneCount;
      routingGroups.add(
        RoutingGroupSummary(
          routeGroup: entry.key,
          sourceAccount: list.first.sourceAccount,
          destinationAccount: list.first.destinationAccount,
          items: list,
          totalAmount: _round2(totalAmt),
          completedAmount: _round2(completedAmt),
          completedCount: doneCount,
        ),
      );
    }

    return BudgetSummary(
      gajiThpSuami: _round2(gajiThpSuami),
      gajiThpIstri: _round2(gajiThpIstri),
      gajiThp: _round2(gajiThp),
      gajiEstimasi: _round2(gajiEstimasi),
      gajiLebih: _round2(gajiLebih),
      daysInPeriod: daysInPeriod,
      totalFixedExpenses: _round2(totalFixedExpenses),
      remainingMonthlyPool: remainingMonthlyPool,
      dailySafeToSpend: dailySafeToSpend,
      isDeficit: isDeficit,
      deficitAmount: _round2(deficitAmount),
      totalCashWithdrawal: _round2(totalCashWithdrawal),
      totalCashlessAllocation: _round2(totalCashlessAllocation),
      pocketSummaries: pocketSummaries,
      routingGroups: routingGroups,
      completedRoutingCount: completedRoutingCount,
      totalRoutingCount: sortedChecklists.length,
    );
  }

  static double _round2(double value) {
    return double.parse(value.toStringAsFixed(2));
  }
}
