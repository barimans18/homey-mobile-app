import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/budget_item_entity.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/services/budget_calculator.dart';

/// Kartu Pocket (Pot Budget) dengan rincian Itemized Budget (`Qty x Harga Satuan`)
/// Menggunakan layout 2 baris per sub-item (anti horizontal overflow di mobile)
/// serta tombol stepper 44x44 dp dan tombol "Kirim ke Belanja" untuk Pos Anak/Gamila.
class PocketCard extends StatefulWidget {
  final PocketSummary summary;
  final VoidCallback onEditPocket;
  final VoidCallback onDeletePocket;
  final VoidCallback onAddItem;
  final ValueChanged<BudgetItemEntity> onEditItem;
  final ValueChanged<BudgetItemEntity> onDeleteItem;
  final void Function(BudgetItemEntity item, double delta) onAdjustQty;
  final ValueChanged<BudgetItemEntity> onToggleItemPaid;
  final ValueChanged<BudgetItemEntity>? onPushToShopping;
  final bool initiallyExpanded;

  const PocketCard({
    super.key,
    required this.summary,
    required this.onEditPocket,
    required this.onDeletePocket,
    required this.onAddItem,
    required this.onEditItem,
    required this.onDeleteItem,
    required this.onAdjustQty,
    required this.onToggleItemPaid,
    this.onPushToShopping,
    this.initiallyExpanded = false,
  });

  @override
  State<PocketCard> createState() => _PocketCardState();
}

class _PocketCardState extends State<PocketCard> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  IconData _pocketIcon(PocketType type) {
    switch (type) {
      case PocketType.kids:
        return Icons.child_care_rounded;
      case PocketType.subscription:
        return Icons.subscriptions_outlined;
      case PocketType.savings:
        return Icons.savings_outlined;
      case PocketType.regular:
        return Icons.account_balance_wallet_outlined;
    }
  }

  Color _typeBg(PocketType type) {
    switch (type) {
      case PocketType.kids:
      case PocketType.subscription:
      case PocketType.savings:
        return AppColors.kidsSurface;
      case PocketType.regular:
        return AppColors.background;
    }
  }

  Color _typeFg(PocketType type) {
    switch (type) {
      case PocketType.kids:
      case PocketType.subscription:
      case PocketType.savings:
        return AppColors.kidsText;
      case PocketType.regular:
        return AppColors.textPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pocket = widget.summary.pocket;
    final items = widget.summary.items;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.summary.isOverBudget
              ? AppColors.error
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          // Header Kartu Pot (tap untuk buka/tutup rincian itemized)
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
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
                          color: _typeBg(pocket.pocketType),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _pocketIcon(pocket.pocketType),
                          color: _typeFg(pocket.pocketType),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    pocket.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  _isExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textMuted,
                                  size: 22,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  HomeyFormatters.rupiah(
                                    widget.summary.effectiveBudget,
                                  ),
                                  style: HomeyFormatters.tabular(
                                    const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                PaymentMethodBadge(
                                  paymentMethod: pocket.paymentMethod.dbValue,
                                ),
                                if (pocket.pocketType != PocketType.regular)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _typeBg(pocket.pocketType),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      pocket.pocketType.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: _typeFg(pocket.pocketType),
                                      ),
                                    ),
                                  ),
                                Text(
                                  '${items.length} rincian',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Progress realisasi jika sudah ada pengeluaran di Pot ini
                  if (widget.summary.spentAmount > 0 &&
                      widget.summary.effectiveBudget > 0) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: widget.summary.progressRatio,
                        minHeight: 7,
                        backgroundColor: AppColors.background,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          widget.summary.isOverBudget
                              ? AppColors.error
                              : AppColors.accentGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Terpakai ${HomeyFormatters.rupiah(widget.summary.spentAmount)}',
                          style: HomeyFormatters.tabular(
                            const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        Text(
                          widget.summary.isOverBudget
                              ? 'Lewat ${HomeyFormatters.rupiah(widget.summary.remainingAmount.abs())}'
                              : 'Sisa ${HomeyFormatters.rupiah(widget.summary.remainingAmount)}',
                          style: HomeyFormatters.tabular(
                            TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: widget.summary.isOverBudget
                                  ? AppColors.deficitText
                                  : AppColors.cashText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Isi Rincian Itemized Budget (`Qty x Harga Satuan`)
          if (_isExpanded) ...[
            const Divider(color: AppColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Belum ada rincian barang (Qty x Harga Satuan). Tambahkan item agar total Pot otomatis terhitung saat harga berubah.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else
                    Column(
                      children: items
                          .map((item) => _buildItemizedRow(context, item))
                          .toList(),
                    ),

                  const SizedBox(height: 12),

                  // Action Bar Pot (tap target minimal 44 dp, Wrap aman untuk layar sempit)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: widget.onAddItem,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah Item'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.terracottaDeep,
                          side: const BorderSide(
                            color: AppColors.accentTerracotta,
                          ),
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.onEditPocket,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Ubah Pot'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        tooltip: 'Hapus Pot',
                        onPressed: widget.onDeletePocket,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.deficitText,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Baris Itemized Budget 2-Baris (Mobile-Safe: Zero Horizontal Overflow, 44dp Stepper)
  Widget _buildItemizedRow(BuildContext context, BudgetItemEntity item) {
    final pocket = widget.summary.pocket;
    final showPushShopping =
        widget.onPushToShopping != null &&
        (pocket.isKidsPocket || pocket.pocketType == PocketType.regular);
    final isSubscriptionOrSavings =
        pocket.isSubscriptionPocket || pocket.isSavingsPocket;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Nama Barang + Subtotal
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSubscriptionOrSavings)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Checkbox(
                      value: item.isPaid,
                      activeColor: AppColors.accentGreen,
                      onChanged: (_) => widget.onToggleItemPaid(item),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.itemName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        decoration: item.isPaid
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${HomeyFormatters.qty(item.qty)}${item.unit != null && item.unit!.isNotEmpty ? ' ${item.unit}' : ''} x ${HomeyFormatters.rupiah(item.unitPrice)}'
                      '${item.dueDay != null ? ' • Tgl ${item.dueDay}' : ''}',
                      style: HomeyFormatters.tabular(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                HomeyFormatters.rupiah(item.subtotal),
                style: HomeyFormatters.tabular(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Baris 2: Stepper Qty 44x44 + Aksi Edit / Kirim ke Belanja / Hapus
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _stepperButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Kurangi Qty',
                    onPressed: item.qty > 1
                        ? () => widget.onAdjustQty(item, -1)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    HomeyFormatters.qty(item.qty),
                    style: HomeyFormatters.tabular(
                      const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _stepperButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Tambah Qty',
                    onPressed: () => widget.onAdjustQty(item, 1),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (showPushShopping)
                    TextButton.icon(
                      onPressed: () => widget.onPushToShopping!(item),
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 16,
                      ),
                      label: const Text('Belanja'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.kidsText,
                        backgroundColor: AppColors.kidsSurface,
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    tooltip: 'Edit Harga / Nama Item',
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => widget.onEditItem(item),
                  ),
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    tooltip: 'Hapus Item',
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.deficitText,
                    ),
                    onPressed: () => widget.onDeleteItem(item),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepperButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 18, color: AppColors.textPrimary),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }
}
