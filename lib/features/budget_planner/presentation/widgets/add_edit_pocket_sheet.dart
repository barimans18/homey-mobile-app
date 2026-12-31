import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/responsive/adaptive_dialog.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/presentation/widgets/primary_button.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/pocket_entity.dart';
import '../cubit/budget_planner_cubit.dart';

/// Modal Tambah / Edit Pot Budget (Pockets)
class AddEditPocketSheet extends StatefulWidget {
  final String familyId;
  final String userId;
  final DateTime periodMonth;
  final PocketEntity? existingPocket;
  final int nextSortOrder;

  const AddEditPocketSheet({
    super.key,
    required this.familyId,
    required this.userId,
    required this.periodMonth,
    this.existingPocket,
    this.nextSortOrder = 0,
  });

  static Future<void> show(
    BuildContext context, {
    required String familyId,
    required String userId,
    required DateTime periodMonth,
    PocketEntity? existingPocket,
    int nextSortOrder = 0,
  }) {
    final cubit = context.read<BudgetPlannerCubit>();
    return AdaptiveModal.show(
      context: context,
      maxWidth: 540,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: AddEditPocketSheet(
          familyId: familyId,
          userId: userId,
          periodMonth: periodMonth,
          existingPocket: existingPocket,
          nextSortOrder: nextSortOrder,
        ),
      ),
    );
  }

  @override
  State<AddEditPocketSheet> createState() => _AddEditPocketSheetState();
}

class _AddEditPocketSheetState extends State<AddEditPocketSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _manualBudgetCtrl;
  late final TextEditingController _notesCtrl;
  late PocketType _pocketType;
  late PaymentMethod _paymentMethod;
  late bool _isFixedExpense;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingPocket;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _manualBudgetCtrl = TextEditingController(
      text: (existing != null && existing.manualBudgetAmount > 0)
          ? existing.manualBudgetAmount.round().toString()
          : '',
    );
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
    _pocketType = existing?.pocketType ?? PocketType.regular;
    _paymentMethod = existing?.paymentMethod ?? PaymentMethod.cash;
    _isFixedExpense = existing?.isFixedExpense ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _manualBudgetCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama Pot tidak boleh kosong.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final manualAmount = double.tryParse(
          _manualBudgetCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0.0;

    setState(() => _isSaving = true);
    final pocket = PocketEntity(
      id: widget.existingPocket?.id ?? const Uuid().v4(),
      familyId: widget.familyId,
      periodMonth: HomeyFormatters.normalizePeriodMonth(widget.periodMonth),
      name: name,
      pocketType: _pocketType,
      paymentMethod: _paymentMethod,
      manualBudgetAmount: manualAmount,
      isFixedExpense: _isFixedExpense,
      sortOrder: widget.existingPocket?.sortOrder ?? widget.nextSortOrder,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      createdBy: widget.existingPocket?.createdBy ?? widget.userId,
      updatedAt: DateTime.now(),
    );

    await context.read<BudgetPlannerCubit>().savePocket(pocket);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existingPocket != null;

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
                  child: Text(
                    isEdit ? 'Ubah Pot Anggaran' : 'Buat Pot Anggaran Baru',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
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

            const Text(
              'Nama Pot',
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
                hintText: 'Contoh: Pot 1 Dapur Pokok, Pot Gamila',
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Jenis Pos',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PocketType.values.map((type) {
                final selected = _pocketType == type;
                return ChoiceChip(
                  label: Text(type.label),
                  selected: selected,
                  selectedColor: AppColors.kidsSurface,
                  backgroundColor: AppColors.background,
                  side: BorderSide(
                    color: selected ? AppColors.kidsText : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.kidsText : AppColors.textPrimary,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _pocketType = type;
                        if (type == PocketType.subscription ||
                            type == PocketType.savings) {
                          _paymentMethod = PaymentMethod.cashless;
                        }
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            const Text(
              'Metode Bayar Utama',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            PaymentMethodSegmentedControl(
              selectedValue: _paymentMethod.dbValue,
              onChanged: (val) =>
                  setState(() => _paymentMethod = PaymentMethod.fromDb(val)),
            ),
            const SizedBox(height: 14),

            const Text(
              'Anggaran Manual (Opsional jika belum ada rincian item)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _manualBudgetCtrl,
              keyboardType: TextInputType.number,
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                hintText: '0 (otomatis mengikuti total sub-item jika diisi)',
              ),
            ),
            const SizedBox(height: 12),

            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Masukkan ke Pos Pengeluaran Tetap',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: const Text(
                'Otomatis mengurangi Gaji THP sebelum dibagi jatah harian',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              value: _isFixedExpense,
              activeTrackColor: AppColors.accentGreen,
              onChanged: (v) => setState(() => _isFixedExpense = v),
            ),
            const SizedBox(height: 18),

            PrimaryButton(
              text: isEdit ? 'Simpan Perubahan Pot' : 'Buat Pot Anggaran',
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
