import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/responsive/adaptive_dialog.dart';
import '../../../../core/presentation/widgets/primary_button.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/budget_item_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../cubit/budget_planner_cubit.dart';

/// Modal Tambah / Edit Rincian Itemized Budget (`nama_barang`, `qty`, `harga_satuan`)
/// Menampilkan live subtotal `Qty x Harga Satuan` secara langsung.
class AddEditBudgetItemSheet extends StatefulWidget {
  final String familyId;
  final String userId;
  final PocketEntity pocket;
  final BudgetItemEntity? existingItem;

  const AddEditBudgetItemSheet({
    super.key,
    required this.familyId,
    required this.userId,
    required this.pocket,
    this.existingItem,
  });

  static Future<void> show(
    BuildContext context, {
    required String familyId,
    required String userId,
    required PocketEntity pocket,
    BudgetItemEntity? existingItem,
  }) {
    final cubit = context.read<BudgetPlannerCubit>();
    return AdaptiveModal.show(
      context: context,
      maxWidth: 520,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: AddEditBudgetItemSheet(
          familyId: familyId,
          userId: userId,
          pocket: pocket,
          existingItem: existingItem,
        ),
      ),
    );
  }

  @override
  State<AddEditBudgetItemSheet> createState() => _AddEditBudgetItemSheetState();
}

class _AddEditBudgetItemSheetState extends State<AddEditBudgetItemSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _dueDayCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _nameCtrl = TextEditingController(text: item?.itemName ?? '');
    _qtyCtrl = TextEditingController(
      text: item != null ? HomeyFormatters.qty(item.qty).replaceAll(',', '.') : '1',
    );
    _unitCtrl = TextEditingController(text: item?.unit ?? '');
    _priceCtrl = TextEditingController(
      text: (item != null && item.unitPrice > 0)
          ? item.unitPrice.round().toString()
          : '',
    );
    _dueDayCtrl = TextEditingController(
      text: item?.dueDay != null ? item!.dueDay.toString() : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _priceCtrl.dispose();
    _dueDayCtrl.dispose();
    super.dispose();
  }

  double get _qty =>
      double.tryParse(_qtyCtrl.text.replaceAll(',', '.').trim()) ?? 1.0;

  double get _unitPrice =>
      double.tryParse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;

  double get _subtotal => (_qty > 0 ? _qty : 0) * _unitPrice;

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama barang/pos wajib diisi.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Qty harus lebih besar dari 0.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final parsedDueDay = int.tryParse(_dueDayCtrl.text.trim());
    final validDueDay =
        (parsedDueDay != null && parsedDueDay >= 1 && parsedDueDay <= 31)
            ? parsedDueDay
            : null;

    setState(() => _isSaving = true);
    final entity = BudgetItemEntity(
      id: widget.existingItem?.id ?? const Uuid().v4(),
      familyId: widget.familyId,
      pocketId: widget.pocket.id,
      itemName: name,
      qty: _qty,
      unit: _unitCtrl.text.trim().isEmpty ? null : _unitCtrl.text.trim(),
      unitPrice: _unitPrice,
      paymentMethod: widget.existingItem?.paymentMethod,
      dueDay: validDueDay,
      isPaid: widget.existingItem?.isPaid ?? false,
      createdBy: widget.existingItem?.createdBy ?? widget.userId,
      updatedAt: DateTime.now(),
    );

    await context.read<BudgetPlannerCubit>().saveBudgetItem(entity);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existingItem != null;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadii.bottomSheetRadius,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEdit ? 'Ubah Rincian Item' : 'Tambah Rincian Item',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        widget.pocket.name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Live Subtotal Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Otomatis (Qty x Harga)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Text(
                    HomeyFormatters.rupiah(_subtotal),
                    style: HomeyFormatters.tabular(
                      const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Nama Barang / Pos',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Contoh: Susu Gamila, Beras 5kg, iCloud+',
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Qty',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        style: HomeyFormatters.tabular(
                          const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Satuan (Opsional)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _unitCtrl,
                        decoration: const InputDecoration(
                          hintText: 'kaleng / pack / kg',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            const Text(
              'Harga Satuan (Rp)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                hintText: '0',
              ),
            ),

            if (widget.pocket.isSubscriptionPocket ||
                widget.pocket.isSavingsPocket) ...[
              const SizedBox(height: 12),
              const Text(
                'Tanggal Jatuh Tempo Bulanan (1-31, Opsional)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _dueDayCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Contoh: 5 atau 25',
                ),
              ),
            ],
            const SizedBox(height: 20),

            PrimaryButton(
              text: isEdit ? 'Simpan Perubahan Item' : 'Tambahkan ke Pot',
              isLoading: _isSaving,
              icon: Icons.check_circle_outline_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
