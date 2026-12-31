import 'package:equatable/equatable.dart';

import '../../../../core/utils/currency_format.dart';
import '../../../finance/domain/entities/transaction_entity.dart';
import '../../domain/entities/budget_item_entity.dart';
import '../../domain/entities/income_settings_entity.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/recurring_checklist_entity.dart';
import '../../domain/entities/shopping_item_entity.dart';
import '../../domain/services/budget_calculator.dart';

abstract class BudgetPlannerState extends Equatable {
  const BudgetPlannerState();

  @override
  List<Object?> get props => [];
}

class BudgetPlannerInitial extends BudgetPlannerState {
  const BudgetPlannerInitial();
}

class BudgetPlannerLoading extends BudgetPlannerState {
  const BudgetPlannerLoading();
}

class BudgetPlannerLoaded extends BudgetPlannerState {
  final String familyId;
  final DateTime selectedMonth;
  final List<IncomeSettingsEntity> allIncomeSettings;
  final List<PocketEntity> allPockets;
  final List<BudgetItemEntity> allBudgetItems;
  final List<RecurringChecklistEntity> allRecurringChecklists;
  final List<ShoppingItemEntity> shoppingItems;
  final String paymentMethodFilter; // 'all', 'cash', 'cashless'
  final String? feedbackMessage;
  final bool isFeedbackWarning;

  BudgetPlannerLoaded({
    required this.familyId,
    DateTime? selectedMonth,
    this.allIncomeSettings = const [],
    this.allPockets = const [],
    this.allBudgetItems = const [],
    this.allRecurringChecklists = const [],
    this.shoppingItems = const [],
    this.paymentMethodFilter = 'all',
    this.feedbackMessage,
    this.isFeedbackWarning = false,
  }) : selectedMonth = HomeyFormatters.normalizePeriodMonth(
          selectedMonth ?? DateTime.now(),
        );

  /// Pengaturan pendapatan pada bulan yang dipilih (null jika belum diatur)
  IncomeSettingsEntity? get currentIncomeSettings {
    for (final item in allIncomeSettings) {
      if (HomeyFormatters.isSameMonth(item.periodMonth, selectedMonth)) {
        return item;
      }
    }
    return null;
  }

  /// Pengaturan pendapatan terbaru (untuk prefill awal saat pindah ke bulan baru)
  IncomeSettingsEntity? get latestIncomeSettings =>
      allIncomeSettings.isNotEmpty ? allIncomeSettings.first : null;

  /// Seluruh Pot pada bulan yang dipilih
  List<PocketEntity> get monthPockets => allPockets
      .where((p) => HomeyFormatters.isSameMonth(p.periodMonth, selectedMonth))
      .toList();

  /// Daftar Rutinitas Gajian pada bulan yang dipilih
  List<RecurringChecklistEntity> get monthRecurringChecklists =>
      allRecurringChecklists
          .where((c) => HomeyFormatters.isSameMonth(c.periodMonth, selectedMonth))
          .toList();

  /// Ringkasan penuh dengan integrasi transaksi bulan berjalan
  BudgetSummary summaryWithTransactions(
    List<TransactionEntity> monthTransactions,
  ) {
    return BudgetCalculator.calculate(
      incomeSettings: currentIncomeSettings,
      pockets: monthPockets,
      budgetItems: allBudgetItems,
      recurringChecklists: monthRecurringChecklists,
      monthTransactions: monthTransactions,
    );
  }

  /// Ringkasan tanpa data transaksi (untuk perhitungan cepat / beranda)
  BudgetSummary get summary => summaryWithTransactions(const []);

  /// Ringkasan Pot yang difilter oleh Segmented Control (`all` / `cash` / `cashless`)
  List<PocketSummary> filteredPocketSummaries(
    List<TransactionEntity> monthTransactions, {
    Set<PocketType>? onlyTypes,
  }) {
    final full = summaryWithTransactions(monthTransactions).pocketSummaries;
    return full.where((ps) {
      if (onlyTypes != null && !onlyTypes.contains(ps.pocket.pocketType)) {
        return false;
      }
      if (paymentMethodFilter == 'cash') {
        return ps.cashAmount > 0 || ps.pocket.paymentMethod == PaymentMethod.cash;
      }
      if (paymentMethodFilter == 'cashless') {
        return ps.cashlessAmount > 0 ||
            ps.pocket.paymentMethod == PaymentMethod.cashless;
      }
      return true;
    }).toList();
  }

  List<ShoppingItemEntity> get pendingShoppingItems =>
      shoppingItems.where((s) => !s.isPurchased).toList();

  List<ShoppingItemEntity> get completedShoppingItems =>
      shoppingItems.where((s) => s.isPurchased).toList();

  double get totalPendingShoppingEstimate => pendingShoppingItems.fold(
        0.0,
        (sum, item) => sum + item.estimatedTotal,
      );

  BudgetPlannerLoaded copyWith({
    String? familyId,
    DateTime? selectedMonth,
    List<IncomeSettingsEntity>? allIncomeSettings,
    List<PocketEntity>? allPockets,
    List<BudgetItemEntity>? allBudgetItems,
    List<RecurringChecklistEntity>? allRecurringChecklists,
    List<ShoppingItemEntity>? shoppingItems,
    String? paymentMethodFilter,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isFeedbackWarning,
  }) {
    return BudgetPlannerLoaded(
      familyId: familyId ?? this.familyId,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      allIncomeSettings: allIncomeSettings ?? this.allIncomeSettings,
      allPockets: allPockets ?? this.allPockets,
      allBudgetItems: allBudgetItems ?? this.allBudgetItems,
      allRecurringChecklists:
          allRecurringChecklists ?? this.allRecurringChecklists,
      shoppingItems: shoppingItems ?? this.shoppingItems,
      paymentMethodFilter: paymentMethodFilter ?? this.paymentMethodFilter,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isFeedbackWarning: clearFeedback
          ? false
          : (isFeedbackWarning ?? this.isFeedbackWarning),
    );
  }

  @override
  List<Object?> get props => [
        familyId,
        selectedMonth,
        allIncomeSettings,
        allPockets,
        allBudgetItems,
        allRecurringChecklists,
        shoppingItems,
        paymentMethodFilter,
        feedbackMessage,
        isFeedbackWarning,
      ];
}

class BudgetPlannerError extends BudgetPlannerState {
  final String message;

  const BudgetPlannerError(this.message);

  @override
  List<Object?> get props => [message];
}
