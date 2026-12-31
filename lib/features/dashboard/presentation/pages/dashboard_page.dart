import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/responsive/responsive_layout.dart';
import '../../../../core/utils/currency_format.dart';
import 'package:homey/features/auth/presentation/cubit/family_cubit.dart';
import 'package:homey/features/auth/presentation/cubit/family_state.dart';
import 'package:homey/features/auth/presentation/widgets/family_pairing_dialog.dart';
import 'package:homey/features/budget_planner/presentation/cubit/budget_planner_cubit.dart';
import 'package:homey/features/budget_planner/presentation/cubit/budget_planner_state.dart';
import 'package:homey/features/finance/presentation/cubit/finance_cubit.dart';
import 'package:homey/features/finance/presentation/cubit/finance_state.dart';
import 'package:homey/features/meal_planner/presentation/cubit/meal_plan_cubit.dart';
import 'package:homey/features/meal_planner/presentation/pages/meal_planner_page.dart';
import '../widgets/budget_highlight_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/focus_tasks_section.dart';
import '../widgets/meal_plan_carousel_section.dart';

/// Halaman Beranda (Dashboard) utama dengan 3-state responsive layout
/// Menampilkan Daily Safe-to-Spend / Warning Card Defisit, Tarik Tunai vs Cashless, Agenda & Menu Makan.
class DashboardPage extends StatelessWidget {
  final VoidCallback onNavigateToFinance;
  final VoidCallback onNavigateToAgenda;
  final VoidCallback onNavigateToSettings;

  const DashboardPage({
    super.key,
    required this.onNavigateToFinance,
    required this.onNavigateToAgenda,
    required this.onNavigateToSettings,
  });

  @override
  Widget build(BuildContext context) {
    final bottomSafePadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            context.isDesktop ? 32 : 20,
            16,
            context.isDesktop ? 32 : 20,
            context.isDesktop ? 32 : 116 + bottomSafePadding,
          ),
          child: ResponsiveContentContainer(
            padding: EdgeInsets.zero,
            child: ResponsiveLayout(
              // Compact / Mobile (< 640px): 1 Kolom Vertikal
              mobile: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderSection(context),
                  const SizedBox(height: 18),
                  _buildBudgetSection(context),
                  const SizedBox(height: 22),
                  FocusTasksSection(onSeeAllPressed: onNavigateToAgenda),
                  const SizedBox(height: 18),
                  _buildMealPlanSection(context),
                ],
              ),
              // Medium / Tablet (640-1023px): Header + Grid 2 kolom
              tablet: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderSection(context),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildBudgetSection(context)),
                      const SizedBox(width: 18),
                      Expanded(
                        child: FocusTasksSection(
                          onSeeAllPressed: onNavigateToAgenda,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildMealPlanSection(context),
                ],
              ),
              // Expanded / Desktop (>= 1024px): Split 2 Kolom
              desktop: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeaderSection(context),
                        const SizedBox(height: 20),
                        _buildBudgetSection(context),
                      ],
                    ),
                  ),
                  const SizedBox(width: 28),
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FocusTasksSection(onSeeAllPressed: onNavigateToAgenda),
                        const SizedBox(height: 24),
                        _buildMealPlanSection(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Sapaan Personal & Status Pasangan
  Widget _buildHeaderSection(BuildContext context) {
    return BlocBuilder<FamilyCubit, FamilyState>(
      builder: (context, state) {
        String greeting = 'Pasutri';
        bool hasFamily = false;

        if (state is FamilyLoaded) {
          final role = state.profile.role.toLowerCase();
          greeting = role == 'suami' ? 'Suami' : 'Istri';
          if (state.profile.fullName != null &&
              state.profile.fullName!.isNotEmpty) {
            greeting = state.profile.fullName!;
          }
          hasFamily = state.hasFamily;
        }

        return Column(
          children: [
            DashboardHeader(
              greetingName: greeting,
              avatarUrl: state is FamilyLoaded ? state.profile.avatarUrl : null,
              role: state is FamilyLoaded ? state.profile.role : null,
              onProfileTap: onNavigateToSettings,
            ),
            if (!hasFamily) ...[
              const SizedBox(height: 14),
              InkWell(
                onTap: () => FamilyPairingDialog.show(context),
                borderRadius: AppRadii.cardRadius,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.kidsSurface,
                    borderRadius: AppRadii.cardRadius,
                    border: Border.all(color: AppColors.accentYellow),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.vpn_key_rounded,
                        color: AppColors.kidsText,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Belum terhubung ke pasangan? Masukkan Kode Keluarga di sini',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.kidsText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Highlight Keuangan Bersama: Daily Safe-to-Spend, Alert Defisit & Cash/Cashless
  Widget _buildBudgetSection(BuildContext context) {
    return BlocBuilder<FinanceCubit, FinanceState>(
      builder: (context, financeState) {
        return BlocBuilder<BudgetPlannerCubit, BudgetPlannerState>(
          builder: (context, budgetState) {
            double todayTotal = 0.0;
            double ledgerBalance = 0.0;

            if (financeState is FinanceLoaded) {
              ledgerBalance = financeState.balance;
              final today = DateTime.now();
              todayTotal = financeState.transactions
                  .where(
                    (t) =>
                        t.isExpense &&
                        t.transactionDate.year == today.year &&
                        t.transactionDate.month == today.month &&
                        t.transactionDate.day == today.day,
                  )
                  .fold(0.0, (sum, item) => sum + item.amount);
            }

            if (budgetState is BudgetPlannerLoaded) {
              final summary = budgetState.summary;
              final hasPlannerData =
                  budgetState.currentIncomeSettings != null ||
                  budgetState.monthPockets.isNotEmpty;

              if (hasPlannerData) {
                return BudgetHighlightCard(
                  primaryLabel: summary.isDeficit
                      ? 'Peringatan: Simulasi Anggaran Defisit'
                      : 'Jatah Makan & Jajan / Hari',
                  primaryValue: summary.isDeficit
                      ? '-${HomeyFormatters.rupiah(summary.deficitAmount)} / bln'
                      : HomeyFormatters.rupiah(summary.dailySafeToSpend),
                  todayExpense: HomeyFormatters.rupiah(todayTotal),
                  cashWithdrawalLabel:
                      HomeyFormatters.rupiah(summary.totalCashWithdrawal),
                  cashlessLabel:
                      HomeyFormatters.rupiah(summary.totalCashlessAllocation),
                  paydayProgressLabel: summary.totalRoutingCount > 0
                      ? 'Gajian ${summary.completedRoutingCount}/${summary.totalRoutingCount}'
                      : null,
                  isDeficit: summary.isDeficit,
                  onDetailPressed: onNavigateToFinance,
                );
              }
            }

            return BudgetHighlightCard(
              primaryLabel: 'Sisa Saldo Kas Bulan Ini',
              primaryValue: HomeyFormatters.rupiah(ledgerBalance),
              todayExpense: HomeyFormatters.rupiah(todayTotal),
              onDetailPressed: onNavigateToFinance,
            );
          },
        );
      },
    );
  }

  /// Carousel Menu Makan Keluarga
  Widget _buildMealPlanSection(BuildContext context) {
    return MealPlanCarouselSection(
      onSeeAllPressed: () {
        final mealPlanCubit = context.read<MealPlanCubit>();
        final familyCubit = context.read<FamilyCubit>();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MultiBlocProvider(
              providers: [
                BlocProvider.value(value: mealPlanCubit),
                BlocProvider.value(value: familyCubit),
              ],
              child: const MealPlannerPage(),
            ),
          ),
        );
      },
    );
  }
}
