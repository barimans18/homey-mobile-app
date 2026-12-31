import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/shopping_item_entity.dart';

/// Daftar Belanja Terpisah (`shopping_items`) terhubung dengan Pos Anak (Gamila)
/// maupun input belanja manual pasangan.
class ShoppingListSection extends StatelessWidget {
  final String familyId;
  final String userId;
  final List<ShoppingItemEntity> pendingItems;
  final List<ShoppingItemEntity> completedItems;
  final double totalPendingEstimate;
  final ValueChanged<ShoppingItemEntity> onAddItem;
  final ValueChanged<ShoppingItemEntity> onToggle;
  final ValueChanged<ShoppingItemEntity> onDelete;

  const ShoppingListSection({
    super.key,
    required this.familyId,
    required this.userId,
    required this.pendingItems,
    required this.completedItems,
    required this.totalPendingEstimate,
    required this.onAddItem,
    required this.onToggle,
    required this.onDelete,
  });

  Future<void> _showQuickAddDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();
    var method = PaymentMethod.cash;

    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Tambah ke Daftar Belanja',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Barang',
                    hintText: 'Contoh: Susu Gamila, Pampers L44',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Qty'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Est. Harga Satuan',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PaymentMethodSegmentedControl(
                  selectedValue: method.dbValue,
                  onChanged: (v) =>
                      setModalState(() => method = PaymentMethod.fromDb(v)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final qty =
                    double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 1.0;
                final price = double.tryParse(
                      priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0.0;
                onAddItem(
                  ShoppingItemEntity(
                    id: const Uuid().v4(),
                    familyId: familyId,
                    sourceType: 'manual',
                    itemName: name,
                    qty: qty > 0 ? qty : 1,
                    estimatedUnitPrice: price,
                    paymentMethod: method,
                    createdBy: userId,
                    updatedAt: DateTime.now(),
                  ),
                );
                Navigator.pop(dialogCtx);
              },
              child: const Text('Tambahkan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allEmpty = pendingItems.isEmpty && completedItems.isEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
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
                      'Daftar Belanja Bersama',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pendingItems.isEmpty
                          ? 'Terhubung dengan tombol "Belanja" di Pot Gamila & Pot Dapur'
                          : '${pendingItems.length} item belum dibeli • Est. ${HomeyFormatters.rupiah(totalPendingEstimate)}',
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
              OutlinedButton.icon(
                onPressed: () => _showQuickAddDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah'),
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

          if (allEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Daftar belanja masih kosong. Kirim item dari Pot Gamila (susu, pampers, snack) atau tambahkan manual.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            )
          else ...[
            ...pendingItems.map(_buildShoppingRow),
            if (completedItems.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Sudah Dibeli (${completedItems.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              ...completedItems.map(_buildShoppingRow),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildShoppingRow(ShoppingItemEntity item) {
    final isKidsSource = item.sourceType == 'kids_budget';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: item.isPurchased ? AppColors.cashSurface : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => onToggle(item),
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Checkbox(
                    value: item.isPurchased,
                    activeColor: AppColors.accentGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    onChanged: (_) => onToggle(item),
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
                          color: item.isPurchased
                              ? AppColors.cashText
                              : AppColors.textPrimary,
                          decoration: item.isPurchased
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${HomeyFormatters.qty(item.qty)}${item.unit != null && item.unit!.isNotEmpty ? ' ${item.unit}' : ''}'
                            '${item.estimatedTotal > 0 ? ' • ${HomeyFormatters.rupiah(item.estimatedTotal)}' : ''}',
                            style: HomeyFormatters.tabular(
                              const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          PaymentMethodBadge(
                            paymentMethod: item.paymentMethod.dbValue,
                          ),
                          if (isKidsSource)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.kidsSurface,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Pot Anak',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.kidsText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: 'Hapus Item Belanja',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => onDelete(item),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
