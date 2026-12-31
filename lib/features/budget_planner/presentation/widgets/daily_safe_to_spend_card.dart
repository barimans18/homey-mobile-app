import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_shadows.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/income_settings_entity.dart';
import '../../domain/services/budget_calculator.dart';

/// Hero Card Daily Safe-to-Spend + Warning Card Defisit (Focal Point Utama)
/// Mematuhi docs/design_system.md Bagian 4.1 & 4.2 (WCAG AA + Tabular Figures)
class DailySafeToSpendCard extends StatelessWidget {
  final BudgetSummary summary;
  final IncomeSettingsEntity? incomeSettings;
  final VoidCallback onEditCalculator;
  final VoidCallback? onReviewPockets;

  const DailySafeToSpendCard({
    super.key,
    required this.summary,
    required this.incomeSettings,
    required this.onEditCalculator,
    this.onReviewPockets,
  });

  @override
  Widget build(BuildContext context) {
    if (summary.isDeficit) {
      return _buildDeficitWarningCard(context);
    }
    return _buildSafeCard(context);
  }

  Widget _buildSafeCard(BuildContext context) {
    final hasSettings = incomeSettings != null && summary.gajiThp > 0;
    final workDays = incomeSettings?.hariKerjaBulanIni ?? 0;
    final hasWifeIncome = summary.gajiThpIstri > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Jatah Makan & Jajan / Hari',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasSettings
                          ? (hasWifeIncome
                              ? 'Joint Income Suami & Istri • Dibagi ${summary.daysInPeriod} hari'
                              : '$workDays hari kerja • Dibagi ${summary.daysInPeriod} hari')
                          : 'Atur pendapatan Suami & Istri bulan ini',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onEditCalculator,
                icon: const Icon(Icons.calculate_outlined, size: 18),
                label: Text(hasSettings ? 'Ubah' : 'Atur Gaji'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  side: const BorderSide(color: AppColors.border, width: 1.5),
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
          const SizedBox(height: 12),

          // Focal Point Nominal Hero (aman dari overflow di layar 360px)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              HomeyFormatters.rupiah(summary.dailySafeToSpend),
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.6,
                ),
              ),
            ),
          ),

          const SizedBox(height: 6),
          Text(
            'Sisa bulanan ${HomeyFormatters.rupiah(summary.remainingMonthlyPool)} setelah pos tetap ${HomeyFormatters.rupiah(summary.totalFixedExpenses)}',
            style: HomeyFormatters.tabular(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),

          // Breakdown Suami + Istri ketika Joint Income terisi
          if (hasWifeIncome || summary.gajiThpSuami > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _partnerIncomeChip(
                  label: 'Suami',
                  amount: HomeyFormatters.rupiah(summary.gajiThpSuami),
                  bg: AppColors.cashlessSurface,
                  fg: AppColors.cashlessText,
                ),
                _partnerIncomeChip(
                  label: 'Istri',
                  amount: HomeyFormatters.rupiah(summary.gajiThpIstri),
                  bg: AppColors.kidsSurface,
                  fg: AppColors.kidsText,
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 14),

          // 3 Metrik Pendapatan Dinamis: Joint Income, Estimasi Bersama, Gaji Lebih
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 340;
              final tiles = [
                _IncomeMetricTile(
                  label: hasWifeIncome ? 'Joint Income' : 'Gaji THP',
                  value: HomeyFormatters.rupiah(summary.gajiThp),
                  valueColor: AppColors.textPrimary,
                ),
                _IncomeMetricTile(
                  label: 'Estimasi',
                  value: HomeyFormatters.rupiah(summary.gajiEstimasi),
                  valueColor: AppColors.textMuted,
                ),
                _IncomeMetricTile(
                  label: 'Gaji Lebih',
                  value: HomeyFormatters.rupiah(
                    summary.gajiLebih,
                    showPlusSign: true,
                  ),
                  valueColor: summary.gajiLebih >= 0
                      ? AppColors.cashText
                      : AppColors.deficitText,
                ),
              ];

              if (isNarrow) {
                return Column(
                  children: [
                    for (int i = 0; i < tiles.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tiles[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                tiles[i].value,
                                style: HomeyFormatters.tabular(
                                  TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: tiles[i].valueColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 8),
                  Expanded(child: tiles[1]),
                  const SizedBox(width: 8),
                  Expanded(child: tiles[2]),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _partnerIncomeChip({
    required String label,
    required String amount,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $amount',
        style: HomeyFormatters.tabular(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }

  /// Warning Card Defisit (WCAG AA ~7:1: #9B1C1C di atas #FDECEC, border #E05353)
  Widget _buildDeficitWarningCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.deficitSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.error, width: 1.5),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.deficitText,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Peringatan: Simulasi Anggaran Defisit',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deficitText,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Total pos pengeluaran tetap melebihi Gaji THP bulan ini.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.deficitText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '-${HomeyFormatters.rupiah(summary.deficitAmount)} / bulan',
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deficitText,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Gaji THP ${HomeyFormatters.rupiah(summary.gajiThp)} vs. Pos Tetap ${HomeyFormatters.rupiah(summary.totalFixedExpenses)} (${HomeyFormatters.rupiah(summary.dailySafeToSpend)} / hari)',
            style: HomeyFormatters.tabular(
              const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.deficitText,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: onEditCalculator,
                icon: const Icon(Icons.calculate_outlined, size: 18),
                label: const Text('Sesuaikan Pendapatan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.deficitText,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onReviewPockets != null)
                OutlinedButton(
                  onPressed: onReviewPockets,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.deficitText,
                    side: const BorderSide(color: AppColors.error, width: 1.5),
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Evaluasi Pot Anggaran'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IncomeMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _IncomeMetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: HomeyFormatters.tabular(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
