import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/utils/currency_format.dart';

/// Kartu Ringkasan Pemisahan "Total Tarik Tunai Awal Bulan" vs "Total Saldo Cashless"
/// dilengkapi Segmented Control filter (Semua / Tunai / Cashless) sesuai design_system.md
class CashSplitSummaryCard extends StatelessWidget {
  final double totalCashWithdrawal;
  final double totalCashlessAllocation;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;

  const CashSplitSummaryCard({
    super.key,
    required this.totalCashWithdrawal,
    required this.totalCashlessAllocation,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pemisahan Tunai vs. Cashless',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Nominal pasti untuk tarik ATM awal bulan dan saldo tetap di rekening',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              final stackVertical = constraints.maxWidth < 310;
              final cashBox = _SplitMetricBox(
                title: 'Total Tarik Tunai Awal Bulan',
                amount: HomeyFormatters.rupiah(totalCashWithdrawal),
                icon: Icons.payments_outlined,
                backgroundColor: AppColors.cashSurface,
                foregroundColor: AppColors.cashText,
              );
              final cashlessBox = _SplitMetricBox(
                title: 'Total Saldo Cashless',
                amount: HomeyFormatters.rupiah(totalCashlessAllocation),
                icon: Icons.account_balance_outlined,
                backgroundColor: AppColors.cashlessSurface,
                foregroundColor: AppColors.cashlessText,
              );

              if (stackVertical) {
                return Column(
                  children: [
                    cashBox,
                    const SizedBox(height: 10),
                    cashlessBox,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: cashBox),
                  const SizedBox(width: 10),
                  Expanded(child: cashlessBox),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          PaymentMethodSegmentedControl(
            selectedValue: selectedFilter,
            onChanged: onFilterChanged,
            includeAllOption: true,
          ),
        ],
      ),
    );
  }
}

class _SplitMetricBox extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const _SplitMetricBox({
    required this.title,
    required this.amount,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: foregroundColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: foregroundColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: HomeyFormatters.tabular(
                TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: foregroundColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
