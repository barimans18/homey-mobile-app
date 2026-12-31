import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_shadows.dart';
import '../../../../core/presentation/responsive/responsive_layout.dart';
import '../../../../core/presentation/widgets/custom_app_bar.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/utils/currency_format.dart';
import '../../../auth/presentation/cubit/family_cubit.dart';
import '../../../auth/presentation/cubit/family_state.dart';
import '../../../auth/presentation/widgets/family_pairing_dialog.dart';
import '../../../budget_planner/domain/entities/payment_method.dart';
import '../../../budget_planner/domain/services/budget_calculator.dart';
import '../../../budget_planner/presentation/cubit/budget_planner_cubit.dart';
import '../../../budget_planner/presentation/cubit/budget_planner_state.dart';
import '../../../budget_planner/presentation/widgets/add_edit_budget_item_sheet.dart';
import '../../../budget_planner/presentation/widgets/add_edit_pocket_sheet.dart';
import '../../../budget_planner/presentation/widgets/add_edit_recurring_checklist_sheet.dart';
import '../../../budget_planner/presentation/widgets/cash_split_summary_card.dart';
import '../../../budget_planner/presentation/widgets/daily_safe_to_spend_card.dart';
import '../../../budget_planner/presentation/widgets/income_calculator_sheet.dart';
import '../../../budget_planner/presentation/widgets/payday_routing_section.dart';
import '../../../budget_planner/presentation/widgets/pocket_card.dart';
import '../../../budget_planner/presentation/widgets/shopping_list_section.dart';
import '../cubit/finance_cubit.dart';
import '../cubit/finance_state.dart';
import '../widgets/add_transaction_bottom_sheet.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/transaction_card.dart';

/// Halaman Keuangan & Perencanaan Anggaran Rumah Tangga ("Bariman x Andhita 2027")
/// Mendukung 3-State Reflow (Mobile / Tablet / Desktop), Tabular Figures, dan Offline-First.
class FinancePage extends StatefulWidget {
  const FinancePage({super.key});

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  int _activeTab = 0; // 0: Anggaran & Pot, 1: Gajian, 2: Anak & Belanja, 3: Buku Kas
  final GlobalKey _pocketsSectionKey = GlobalKey();

  void _scrollToPockets() {
    final ctx = _pocketsSectionKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  void _syncMonth(BuildContext context, DateTime nextMonth) {
    final normalized = HomeyFormatters.normalizePeriodMonth(nextMonth);
    context.read<FinanceCubit>().setMonth(normalized);
    context.read<BudgetPlannerCubit>().setMonth(normalized);
  }

  void _changeMonth(BuildContext context, DateTime current, int offset) {
    _syncMonth(context, HomeyFormatters.addMonths(current, offset));
  }

  Future<void> _pickMonth(BuildContext context, DateTime currentMonth) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: currentMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'PILIH BULAN ANGGARAN',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.accentTerracotta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && context.mounted) {
      _syncMonth(context, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final familyState = context.watch<FamilyCubit>().state;
    final String? familyId = (familyState is FamilyLoaded)
        ? familyState.family?.id
        : null;
    final String? userId = (familyState is FamilyLoaded)
        ? familyState.profile.id
        : null;

    final bottomSafePadding = MediaQuery.paddingOf(context).bottom;

    return BlocListener<BudgetPlannerCubit, BudgetPlannerState>(
      listenWhen: (prev, curr) =>
          curr is BudgetPlannerLoaded && curr.feedbackMessage != null,
      listener: (context, state) {
        if (state is BudgetPlannerLoaded && state.feedbackMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.feedbackMessage!,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              backgroundColor: state.isFeedbackWarning
                  ? AppColors.kidsText
                  : AppColors.cashText,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.read<BudgetPlannerCubit>().clearFeedback();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: CustomAppBar(
          title: 'Keuangan Keluarga',
          subtitle: 'Anggaran Pot, Gajian & Buku Kas real-time',
          actions: [
            if (familyId != null && userId != null)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.accentTerracotta,
                  borderRadius: AppRadii.buttonRadius,
                  boxShadow: AppShadows.soft,
                ),
                child: IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                  tooltip: 'Catat Transaksi',
                  onPressed: () {
                    AddTransactionBottomSheet.show(
                      context,
                      familyId: familyId,
                      userId: userId,
                    );
                  },
                ),
              ),
          ],
        ),
        body: familyId == null || userId == null
            ? _buildNeedsPairingState(context)
            : BlocBuilder<FinanceCubit, FinanceState>(
                builder: (context, financeState) {
                  return BlocBuilder<BudgetPlannerCubit, BudgetPlannerState>(
                    builder: (context, budgetState) {
                      if (budgetState is BudgetPlannerLoading &&
                          financeState is FinanceLoading) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentTerracotta,
                          ),
                        );
                      }

                      if (budgetState is BudgetPlannerError) {
                        return _buildErrorState(
                          context,
                          message: budgetState.message,
                          onRetry: () {
                            context
                                .read<BudgetPlannerCubit>()
                                .watchFamilyBudget(familyId);
                            context
                                .read<FinanceCubit>()
                                .watchFamilyTransactions(familyId);
                          },
                        );
                      }

                      final loadedFinance = financeState is FinanceLoaded
                          ? financeState
                          : FinanceLoaded(transactions: const []);
                      final loadedBudget = budgetState is BudgetPlannerLoaded
                          ? budgetState
                          : BudgetPlannerLoaded(
                              familyId: familyId,
                              selectedMonth: loadedFinance.selectedMonth,
                            );

                      final selectedMonth = loadedBudget.selectedMonth;
                      final summary = loadedBudget.summaryWithTransactions(
                        loadedFinance.monthTransactions,
                      );

                      return SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          context.isDesktop ? 28 : 16,
                          8,
                          context.isDesktop ? 28 : 16,
                          context.isDesktop ? 32 : 116 + bottomSafePadding,
                        ),
                        child: ResponsiveContentContainer(
                          padding: EdgeInsets.zero,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildMonthSelectorBar(context, selectedMonth),
                              const SizedBox(height: 14),
                              _buildModuleTabBar(
                                summary: summary,
                                pendingShoppingCount:
                                    loadedBudget.pendingShoppingItems.length,
                              ),
                              const SizedBox(height: 16),

                              // Konten sesuai tab aktif dengan 3-state responsive reflow
                              if (_activeTab == 0)
                                _buildBudgetAndPocketsTab(
                                  context,
                                  familyId: familyId,
                                  userId: userId,
                                  budgetState: loadedBudget,
                                  financeState: loadedFinance,
                                  summary: summary,
                                )
                              else if (_activeTab == 1)
                                _buildPaydayRoutingTab(
                                  context,
                                  familyId: familyId,
                                  userId: userId,
                                  budgetState: loadedBudget,
                                  summary: summary,
                                )
                              else if (_activeTab == 2)
                                _buildKidsSubscriptionsAndShoppingTab(
                                  context,
                                  familyId: familyId,
                                  userId: userId,
                                  budgetState: loadedBudget,
                                  financeState: loadedFinance,
                                  summary: summary,
                                )
                              else
                                _buildLedgerTab(
                                  context,
                                  familyId: familyId,
                                  userId: userId,
                                  financeState: loadedFinance,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget _buildNeedsPairingState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.kidsSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.family_restroom_rounded,
                  color: AppColors.kidsText,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Hubungkan Akun Pasangan Dulu',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Buat atau masukkan Kode Keluarga agar anggaran, Pot, dan Rutinitas Gajian langsung sinkron real-time antara suami dan istri.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => FamilyPairingDialog.show(context),
                child: const Text('Hubungkan Kode Keluarga'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(
    BuildContext context, {
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  /// Bar Filter Bulan dengan tombol navigasi 44x44 dp (anti under-sized tap targets)
  Widget _buildMonthSelectorBar(BuildContext context, DateTime selectedMonth) {
    final monthLabel = DateFormat('MMMM yyyy', 'id_ID').format(selectedMonth);
    final isCurrentMonth =
        HomeyFormatters.isSameMonth(selectedMonth, DateTime.now());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _pickMonth(context, selectedMonth),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.accentTerracotta.withValues(
                            alpha: 0.14,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          size: 18,
                          color: AppColors.terracottaDeep,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          monthLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppColors.terracottaDeep,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (!isCurrentMonth) ...[
            TextButton(
              onPressed: () => _syncMonth(context, DateTime.now()),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppColors.cashText,
                backgroundColor: AppColors.cashSurface,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Bulan Ini',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.background,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 22),
            color: AppColors.textPrimary,
            tooltip: 'Bulan Sebelumnya',
            onPressed: () => _changeMonth(context, selectedMonth, -1),
          ),
          const SizedBox(width: 8),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.background,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.chevron_right_rounded, size: 22),
            color: AppColors.textPrimary,
            tooltip: 'Bulan Selanjutnya',
            onPressed: () => _changeMonth(context, selectedMonth, 1),
          ),
        ],
      ),
    );
  }

  /// Switcher Modul Keuangan (44dp tap targets, Wrap/horizontal scroll aman)
  Widget _buildModuleTabBar({
    required BudgetSummary summary,
    required int pendingShoppingCount,
  }) {
    final tabs = [
      (0, 'Anggaran & Pot', Icons.pie_chart_outline_rounded, null),
      (
        1,
        'Rutinitas Gajian',
        Icons.checklist_rounded,
        summary.totalRoutingCount > 0
            ? '${summary.completedRoutingCount}/${summary.totalRoutingCount}'
            : null,
      ),
      (
        2,
        'Anak & Belanja',
        Icons.shopping_basket_outlined,
        pendingShoppingCount > 0 ? '$pendingShoppingCount' : null,
      ),
      (3, 'Buku Kas', Icons.receipt_long_rounded, null),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((tab) {
          final isSelected = _activeTab == tab.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _activeTab = tab.$1),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.textPrimary : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? AppColors.textPrimary : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      tab.$3,
                      size: 16,
                      color: isSelected ? Colors.white : AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tab.$2,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    if (tab.$4 != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withValues(alpha: 0.2)
                              : AppColors.kidsSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tab.$4!,
                          style: HomeyFormatters.tabular(
                            TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color:
                                  isSelected ? Colors.white : AppColors.kidsText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// TAB 0: Kalkulator Pendapatan + Daily Safe-to-Spend + Tunai/Cashless + Pockets
  Widget _buildBudgetAndPocketsTab(
    BuildContext context, {
    required String familyId,
    required String userId,
    required BudgetPlannerLoaded budgetState,
    required FinanceLoaded financeState,
    required BudgetSummary summary,
  }) {
    final filteredPockets = budgetState.filteredPocketSummaries(
      financeState.monthTransactions,
    );

    final heroCard = DailySafeToSpendCard(
      summary: summary,
      incomeSettings: budgetState.currentIncomeSettings,
      onEditCalculator: () => IncomeCalculatorSheet.show(
        context,
        familyId: familyId,
        userId: userId,
        periodMonth: budgetState.selectedMonth,
        existingSettings: budgetState.currentIncomeSettings,
        prefillFromLatest: budgetState.latestIncomeSettings,
        totalFixedExpenses: summary.totalFixedExpenses,
      ),
      onReviewPockets: _scrollToPockets,
    );

    final cashSplitCard = CashSplitSummaryCard(
      totalCashWithdrawal: summary.totalCashWithdrawal,
      totalCashlessAllocation: summary.totalCashlessAllocation,
      selectedFilter: budgetState.paymentMethodFilter,
      onFilterChanged: (val) =>
          context.read<BudgetPlannerCubit>().setPaymentMethodFilter(val),
    );

    final pocketsSection = _buildPocketsListSection(
      context,
      familyId: familyId,
      userId: userId,
      budgetState: budgetState,
      pockets: filteredPockets,
      hasAnyPocketThisMonth: budgetState.monthPockets.isNotEmpty,
    );

    return ResponsiveLayout(
      // Compact / Mobile (< 640px): 1 kolom vertikal terstruktur
      mobile: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heroCard,
          const SizedBox(height: 16),
          cashSplitCard,
          const SizedBox(height: 20),
          pocketsSection,
        ],
      ),
      // Medium / Tablet (640-1023px): Ringkasan 2 kolom berdampingan, lalu daftar Pot
      tablet: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: heroCard),
              const SizedBox(width: 16),
              Expanded(child: cashSplitCard),
            ],
          ),
          const SizedBox(height: 20),
          pocketsSection,
        ],
      ),
      // Expanded / Desktop (>= 1024px): Split 2 panel (kiri ringkasan, kanan Pockets)
      desktop: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              children: [
                heroCard,
                const SizedBox(height: 16),
                cashSplitCard,
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 6,
            child: pocketsSection,
          ),
        ],
      ),
    );
  }

  Widget _buildPocketsListSection(
    BuildContext context, {
    required String familyId,
    required String userId,
    required BudgetPlannerLoaded budgetState,
    required List<PocketSummary> pockets,
    required bool hasAnyPocketThisMonth,
  }) {
    return Column(
      key: _pocketsSectionKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daftar Pockets (Pot Budget)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${pockets.length} pot tampil • Ketuk pot untuk rincian Qty x Harga',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => AddEditPocketSheet.show(
                context,
                familyId: familyId,
                userId: userId,
                periodMonth: budgetState.selectedMonth,
                nextSortOrder: budgetState.monthPockets.length + 1,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Pot Baru'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentTerracotta,
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (!hasAnyPocketThisMonth)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.cashSurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: AppColors.cashText,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Belum Ada Pot Anggaran Bulan Ini',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Buat Pot sendiri atau pakai kerangka awal (Pot 1 Dapur Pokok, Pot Papah, Bensin, Bekel, Pot Gamila, Langganan, Emas & TF BTN -> BCA) dengan nominal awal Rp 0.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => context
                          .read<BudgetPlannerCubit>()
                          .createStarterTemplate(userId: userId),
                      icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                      label: const Text('Pakai Kerangka Bariman x Andhita'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentTerracotta,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(44, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => AddEditPocketSheet.show(
                        context,
                        familyId: familyId,
                        userId: userId,
                        periodMonth: budgetState.selectedMonth,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Buat Pot Pertama'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(
                          color: AppColors.border,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else if (pockets.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Tidak ada Pot yang cocok dengan filter metode bayar saat ini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          )
        else
          Column(
            children: pockets.map((ps) {
              return PocketCard(
                summary: ps,
                onEditPocket: () => AddEditPocketSheet.show(
                  context,
                  familyId: familyId,
                  userId: userId,
                  periodMonth: budgetState.selectedMonth,
                  existingPocket: ps.pocket,
                ),
                onDeletePocket: () =>
                    _confirmDeletePocket(context, ps.pocket.id, ps.pocket.name),
                onAddItem: () => AddEditBudgetItemSheet.show(
                  context,
                  familyId: familyId,
                  userId: userId,
                  pocket: ps.pocket,
                ),
                onEditItem: (item) => AddEditBudgetItemSheet.show(
                  context,
                  familyId: familyId,
                  userId: userId,
                  pocket: ps.pocket,
                  existingItem: item,
                ),
                onDeleteItem: (item) => context
                    .read<BudgetPlannerCubit>()
                    .deleteBudgetItem(item.id),
                onAdjustQty: (item, delta) => context
                    .read<BudgetPlannerCubit>()
                    .adjustBudgetItemQty(item, delta),
                onToggleItemPaid: (item) => context
                    .read<BudgetPlannerCubit>()
                    .toggleBudgetItemPaid(item),
                onPushToShopping: (item) => context
                    .read<BudgetPlannerCubit>()
                    .pushBudgetItemToShoppingList(
                      pocket: ps.pocket,
                      item: item,
                      userId: userId,
                    ),
              );
            }).toList(),
          ),
      ],
    );
  }

  /// TAB 1: Rutinitas Gajian (Auto-Checklist Money Routing)
  Widget _buildPaydayRoutingTab(
    BuildContext context, {
    required String familyId,
    required String userId,
    required BudgetPlannerLoaded budgetState,
    required BudgetSummary summary,
  }) {
    return PaydayRoutingSection(
      groups: summary.routingGroups,
      onAddChecklist: () => AddEditRecurringChecklistSheet.show(
        context,
        familyId: familyId,
        userId: userId,
        periodMonth: budgetState.selectedMonth,
      ),
      onToggle: (item) => context
          .read<BudgetPlannerCubit>()
          .toggleRecurringChecklist(item, userId),
      onEdit: (item) => AddEditRecurringChecklistSheet.show(
        context,
        familyId: familyId,
        userId: userId,
        periodMonth: budgetState.selectedMonth,
        existingItem: item,
      ),
      onDelete: (item) => context
          .read<BudgetPlannerCubit>()
          .deleteRecurringChecklist(item.id),
    );
  }

  /// TAB 2: Pos Khusus Anak (Gamila), Langganan, Tabungan Emas & Daftar Belanja Terpisah
  Widget _buildKidsSubscriptionsAndShoppingTab(
    BuildContext context, {
    required String familyId,
    required String userId,
    required BudgetPlannerLoaded budgetState,
    required FinanceLoaded financeState,
    required BudgetSummary summary,
  }) {
    final specialPockets = summary.pocketSummaries.where((ps) {
      return ps.pocket.pocketType == PocketType.kids ||
          ps.pocket.pocketType == PocketType.subscription ||
          ps.pocket.pocketType == PocketType.savings;
    }).toList();

    final shoppingWidget = ShoppingListSection(
      familyId: familyId,
      userId: userId,
      pendingItems: budgetState.pendingShoppingItems,
      completedItems: budgetState.completedShoppingItems,
      totalPendingEstimate: budgetState.totalPendingShoppingEstimate,
      onAddItem: (item) =>
          context.read<BudgetPlannerCubit>().saveShoppingItem(item),
      onToggle: (item) =>
          context.read<BudgetPlannerCubit>().toggleShoppingItem(item, userId),
      onDelete: (item) =>
          context.read<BudgetPlannerCubit>().deleteShoppingItem(item.id),
    );

    final specialPocketsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pos Anak (Gamila), Langganan & Tabungan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => AddEditPocketSheet.show(
                context,
                familyId: familyId,
                userId: userId,
                periodMonth: budgetState.selectedMonth,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Pos'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (specialPockets.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Belum ada Pot bertipe Kebutuhan Anak, Langganan Bulanan, atau Tabungan Rutin bulan ini.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          )
        else
          Column(
            children: specialPockets.map((ps) {
              return PocketCard(
                summary: ps,
                initiallyExpanded: true,
                onEditPocket: () => AddEditPocketSheet.show(
                  context,
                  familyId: familyId,
                  userId: userId,
                  periodMonth: budgetState.selectedMonth,
                  existingPocket: ps.pocket,
                ),
                onDeletePocket: () =>
                    _confirmDeletePocket(context, ps.pocket.id, ps.pocket.name),
                onAddItem: () => AddEditBudgetItemSheet.show(
                  context,
                  familyId: familyId,
                  userId: userId,
                  pocket: ps.pocket,
                ),
                onEditItem: (item) => AddEditBudgetItemSheet.show(
                  context,
                  familyId: familyId,
                  userId: userId,
                  pocket: ps.pocket,
                  existingItem: item,
                ),
                onDeleteItem: (item) => context
                    .read<BudgetPlannerCubit>()
                    .deleteBudgetItem(item.id),
                onAdjustQty: (item, delta) => context
                    .read<BudgetPlannerCubit>()
                    .adjustBudgetItemQty(item, delta),
                onToggleItemPaid: (item) => context
                    .read<BudgetPlannerCubit>()
                    .toggleBudgetItemPaid(item),
                onPushToShopping: (item) => context
                    .read<BudgetPlannerCubit>()
                    .pushBudgetItemToShoppingList(
                      pocket: ps.pocket,
                      item: item,
                      userId: userId,
                    ),
              );
            }).toList(),
          ),
      ],
    );

    return ResponsiveLayout(
      mobile: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          shoppingWidget,
          const SizedBox(height: 18),
          specialPocketsColumn,
        ],
      ),
      tablet: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          shoppingWidget,
          const SizedBox(height: 18),
          specialPocketsColumn,
        ],
      ),
      desktop: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 6, child: specialPocketsColumn),
          const SizedBox(width: 24),
          Expanded(flex: 5, child: shoppingWidget),
        ],
      ),
    );
  }

  /// TAB 3: Buku Kas Bersama (Joint Ledger Real-time dengan filter Tunai vs. Cashless)
  Widget _buildLedgerTab(
    BuildContext context, {
    required String familyId,
    required String userId,
    required FinanceLoaded financeState,
  }) {
    final transactions = financeState.filteredTransactions;
    final monthName =
        DateFormat('MMMM yyyy', 'id_ID').format(financeState.selectedMonth);

    final summaryColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBalanceCard(financeState, monthName),
        const SizedBox(height: 16),
        BudgetProgressCard(
          categoryExpenses: financeState.expensesByCategory,
          totalExpense: financeState.totalExpense,
        ),
      ],
    );

    final listColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Riwayat Transaksi ($monthName)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              '${transactions.length} transaksi',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        PaymentMethodSegmentedControl(
          selectedValue: financeState.paymentMethodFilter,
          onChanged: (val) =>
              context.read<FinanceCubit>().setPaymentMethodFilter(val),
          includeAllOption: true,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildTypeFilterChip(
              context,
              label: 'Semua',
              value: 'all',
              current: financeState.activeFilter,
            ),
            _buildTypeFilterChip(
              context,
              label: 'Pengeluaran',
              value: 'expense',
              current: financeState.activeFilter,
            ),
            _buildTypeFilterChip(
              context,
              label: 'Pemasukan',
              value: 'income',
              current: financeState.activeFilter,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (transactions.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadii.cardRadius,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.receipt_long_rounded,
                  size: 36,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 10),
                Text(
                  'Belum Ada Transaksi di $monthName',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ketuk tombol + di kanan atas untuk mencatat pengeluaran atau pemasukan baru.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else
          Column(
            children: transactions
                .map(
                  (tx) => TransactionCard(
                    transaction: tx,
                    onDelete: () => _showDeleteTxConfirm(context, tx.id),
                  ),
                )
                .toList(),
          ),
      ],
    );

    return ResponsiveLayout(
      mobile: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          summaryColumn,
          const SizedBox(height: 20),
          listColumn,
        ],
      ),
      tablet: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          summaryColumn,
          const SizedBox(height: 20),
          listColumn,
        ],
      ),
      desktop: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 5, child: summaryColumn),
          const SizedBox(width: 24),
          Expanded(flex: 6, child: listColumn),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(FinanceLoaded state, String monthName) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo Buku Kas ($monthName)',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              HomeyFormatters.rupiah(state.balance),
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pemasukan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      HomeyFormatters.rupiah(state.totalIncome),
                      style: HomeyFormatters.tabular(
                        const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.cashText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pengeluaran',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      HomeyFormatters.rupiah(state.totalExpense),
                      style: HomeyFormatters.tabular(
                        const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.terracottaDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeFilterChip(
    BuildContext context, {
    required String label,
    required String value,
    required String current,
  }) {
    final selected = current == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.terracottaDeep,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? AppColors.terracottaDeep : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.textPrimary,
      ),
      onSelected: (_) => context.read<FinanceCubit>().setFilter(value),
    );
  }

  void _confirmDeletePocket(
    BuildContext context,
    String pocketId,
    String pocketName,
  ) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadii.cardRadius),
        title: const Text('Hapus Pot Anggaran?'),
        content: Text(
          'Pot "$pocketName" beserta seluruh rincian sub-item di dalamnya akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.read<BudgetPlannerCubit>().deletePocket(pocketId);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showDeleteTxConfirm(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadii.cardRadius),
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Transaksi ini akan dihapus dari buku kas bersama keluarga Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.read<FinanceCubit>().deleteTransaction(id);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
