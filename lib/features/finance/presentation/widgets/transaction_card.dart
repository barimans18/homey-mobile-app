import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/transaction_entity.dart';

class TransactionCard extends StatelessWidget {
  final TransactionEntity transaction;
  final VoidCallback? onDelete;

  const TransactionCard({
    super.key,
    required this.transaction,
    this.onDelete,
  });

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Dapur & Makanan':
        return Icons.restaurant_rounded;
      case 'Tagihan & Utilitas':
        return Icons.bolt_rounded;
      case 'Kebutuhan Anak':
        return Icons.child_care_rounded;
      case 'Belanja Rumah':
        return Icons.shopping_bag_rounded;
      case 'Transportasi':
        return Icons.directions_car_rounded;
      case 'Hiburan & Rekreasi':
        return Icons.movie_rounded;
      case 'Gaji & Pendapatan':
        return Icons.payments_rounded;
      case 'Bonus & Tunjangan':
        return Icons.card_giftcard_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.isExpense;
    final amountPrefix = isExpense ? '-' : '+';
    final amountColor =
        isExpense ? AppColors.terracottaDeep : AppColors.cashText;
    final iconBg = isExpense
        ? AppColors.accentTerracotta.withValues(alpha: 0.14)
        : AppColors.cashSurface;

    String dateText;
    try {
      dateText =
          DateFormat('d MMM yyyy', 'id_ID').format(transaction.transactionDate);
    } catch (_) {
      dateText = DateFormat('d MMM yyyy').format(transaction.transactionDate);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              _getCategoryIcon(transaction.category),
              color: amountColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PaymentMethodBadge(
                      paymentMethod: transaction.paymentMethod,
                    ),
                    Text(
                      '${transaction.category} • $dateText',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                if (transaction.notes != null &&
                    transaction.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    transaction.notes!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$amountPrefix${HomeyFormatters.rupiah(transaction.amount)}',
                style: HomeyFormatters.tabular(
                  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                  ),
                ),
              ),
              if (onDelete != null)
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: 'Hapus Transaksi',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onPressed: onDelete,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
