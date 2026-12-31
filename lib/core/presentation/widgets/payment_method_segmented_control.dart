import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

/// Pilihan untuk Segmented Control metode bayar (mendukung 2-opsi dan 3-opsi filter)
class PaymentMethodOption {
  final String value; // 'all', 'cash', 'cashless'
  final String label;
  final IconData icon;

  const PaymentMethodOption({
    required this.value,
    required this.label,
    required this.icon,
  });
}

/// Segmented Control Tunai vs. Cashless sesuai docs/design_system.md Bagian 4.3
/// Memenuhi minimum tap target 44 dp, kontras WCAG AA, dan ikon + teks.
class PaymentMethodSegmentedControl extends StatelessWidget {
  final String selectedValue;
  final ValueChanged<String> onChanged;
  final bool includeAllOption;

  const PaymentMethodSegmentedControl({
    super.key,
    required this.selectedValue,
    required this.onChanged,
    this.includeAllOption = false,
  });

  List<PaymentMethodOption> get _options => [
        if (includeAllOption)
          const PaymentMethodOption(
            value: 'all',
            label: 'Semua',
            icon: Icons.layers_outlined,
          ),
        const PaymentMethodOption(
          value: 'cash',
          label: 'Tunai',
          icon: Icons.payments_outlined,
        ),
        const PaymentMethodOption(
          value: 'cashless',
          label: 'Cashless',
          icon: Icons.account_balance_outlined,
        ),
      ];

  Color _activeTextColor(String value) {
    switch (value) {
      case 'cash':
        return AppColors.cashText;
      case 'cashless':
        return AppColors.cashlessText;
      default:
        return AppColors.textPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segmentedTrack,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: _options.map((option) {
          final isSelected = selectedValue == option.value;
          final activeColor = _activeTextColor(option.value);

          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: option.label,
              child: InkWell(
                onTap: () => onChanged(option.value),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: AppColors.border)
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        option.icon,
                        size: 16,
                        color: isSelected ? activeColor : AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w600,
                            color:
                                isSelected ? activeColor : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Badge ringkas penanda metode bayar (`Tunai` / `Cashless`) dengan kontras WCAG AA
class PaymentMethodBadge extends StatelessWidget {
  final String paymentMethod; // 'cash' atau 'cashless'

  const PaymentMethodBadge({
    super.key,
    required this.paymentMethod,
  });

  bool get _isCash => paymentMethod == 'cash';

  @override
  Widget build(BuildContext context) {
    final bgColor = _isCash ? AppColors.cashSurface : AppColors.cashlessSurface;
    final fgColor = _isCash ? AppColors.cashText : AppColors.cashlessText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isCash ? Icons.payments_outlined : Icons.account_balance_outlined,
            size: 12,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _isCash ? 'Tunai' : 'Cashless',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
