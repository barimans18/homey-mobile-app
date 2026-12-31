import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/utils/currency_format.dart';

/// Card Ringkasan Finansial di Beranda (Daily Safe-to-Spend / Warning Defisit + Tarik Tunai vs Cashless)
class BudgetHighlightCard extends StatelessWidget {
  final String primaryLabel;
  final String primaryValue;
  final String todayExpense;
  final String? cashWithdrawalLabel;
  final String? cashlessLabel;
  final String? paydayProgressLabel;
  final bool isDeficit;
  final VoidCallback onDetailPressed;

  const BudgetHighlightCard({
    super.key,
    this.primaryLabel = 'Jatah Makan & Jajan / Hari',
    required this.primaryValue,
    required this.todayExpense,
    this.cashWithdrawalLabel,
    this.cashlessLabel,
    this.paydayProgressLabel,
    this.isDeficit = false,
    required this.onDetailPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isDeficit ? AppColors.deficitSurface : AppColors.accentTerracotta;
    final fgColor = isDeficit ? AppColors.deficitText : Colors.white;
    final mutedFgColor = isDeficit
        ? AppColors.deficitText.withValues(alpha: 0.85)
        : Colors.white.withValues(alpha: 0.9);
    final innerSurface = isDeficit
        ? AppColors.error.withValues(alpha: 0.1)
        : Colors.white.withValues(alpha: 0.18);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: isDeficit
            ? Border.all(color: AppColors.error, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: (isDeficit ? AppColors.error : AppColors.accentTerracotta)
                .withValues(alpha: 0.24),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isDeficit) ...[
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.deficitText,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    primaryLabel,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: mutedFgColor,
                    ),
                  ),
                ),
                if (paydayProgressLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: innerSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      paydayProgressLabel!,
                      style: HomeyFormatters.tabular(
                        TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: fgColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                primaryValue,
                style: HomeyFormatters.tabular(
                  TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: fgColor,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),

            if (cashWithdrawalLabel != null && cashlessLabel != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _miniPill(
                    icon: Icons.payments_outlined,
                    text: 'Tunai $cashWithdrawalLabel',
                    bg: innerSurface,
                    fg: fgColor,
                  ),
                  _miniPill(
                    icon: Icons.account_balance_outlined,
                    text: 'Cashless $cashlessLabel',
                    bg: innerSurface,
                    fg: fgColor,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),

            // Sub-container Pengeluaran Hari Ini & Tombol Detail (44dp height)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: innerSurface,
                borderRadius: AppRadii.cardRadius,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran Hari Ini',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: mutedFgColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          todayExpense,
                          style: HomeyFormatters.tabular(
                            TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: fgColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: onDetailPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isDeficit ? AppColors.deficitText : Colors.white,
                      foregroundColor:
                          isDeficit ? Colors.white : AppColors.terracottaDeep,
                      elevation: 0,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      isDeficit ? 'Evaluasi' : 'Kelola',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniPill({
    required IconData icon,
    required String text,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: HomeyFormatters.tabular(
              TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
