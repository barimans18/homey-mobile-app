import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/responsive/adaptive_dialog.dart';
import '../../../../core/presentation/widgets/primary_button.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/recurring_checklist_entity.dart';
import '../cubit/budget_planner_cubit.dart';

/// Modal Tambah / Edit Item Checklist Rutinitas Gajian (Money Routing)
class AddEditRecurringChecklistSheet extends StatefulWidget {
  final String familyId;
  final String userId;
  final DateTime periodMonth;
  final RecurringChecklistEntity? existingItem;

  const AddEditRecurringChecklistSheet({
    super.key,
    required this.familyId,
    required this.userId,
    required this.periodMonth,
    this.existingItem,
  });

  static Future<void> show(
    BuildContext context, {
    required String familyId,
    required String userId,
    required DateTime periodMonth,
    RecurringChecklistEntity? existingItem,
  }) {
    final cubit = context.read<BudgetPlannerCubit>();
    return AdaptiveModal.show(
      context: context,
      maxWidth: 520,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: AddEditRecurringChecklistSheet(
          familyId: familyId,
          userId: userId,
          periodMonth: periodMonth,
          existingItem: existingItem,
        ),
      ),
    );
  }

  @override
  State<AddEditRecurringChecklistSheet> createState() =>
      _AddEditRecurringChecklistSheetState();
}

class _AddEditRecurringChecklistSheetState
    extends State<AddEditRecurringChecklistSheet> {
  late final TextEditingController _sourceCtrl;
  late final TextEditingController _destCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _sourceCtrl = TextEditingController(text: item?.sourceAccount ?? 'BTN');
    _destCtrl = TextEditingController(text: item?.destinationAccount ?? 'BCA');
    _titleCtrl = TextEditingController(text: item?.title ?? '');
    _amountCtrl = TextEditingController(
      text: (item != null && item.amount > 0)
          ? item.amount.round().toString()
          : '',
    );
    _notesCtrl = TextEditingController(text: item?.notes ?? '');
  }

  @override
  void dispose() {
    _sourceCtrl.dispose();
    _destCtrl.dispose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final source = _sourceCtrl.text.trim();
    final dest = _destCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(
          _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0.0;

    if (source.isEmpty || dest.isEmpty || title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rekening asal, tujuan, dan nama pos wajib diisi.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final routeGroup = 'TF $source ke $dest';
    final entity = RecurringChecklistEntity(
      id: widget.existingItem?.id ?? const Uuid().v4(),
      familyId: widget.familyId,
      periodMonth: HomeyFormatters.normalizePeriodMonth(widget.periodMonth),
      routeGroup: routeGroup,
      sourceAccount: source,
      destinationAccount: dest,
      title: title,
      amount: amount,
      paymentMethod: PaymentMethod.cashless,
      pocketId: widget.existingItem?.pocketId,
      isCompleted: widget.existingItem?.isCompleted ?? false,
      completedAt: widget.existingItem?.completedAt,
      completedBy: widget.existingItem?.completedBy,
      sortOrder: widget.existingItem?.sortOrder ?? 0,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      createdBy: widget.existingItem?.createdBy ?? widget.userId,
      updatedAt: DateTime.now(),
    );

    await context.read<BudgetPlannerCubit>().saveRecurringChecklist(entity);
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
                  child: Text(
                    isEdit ? 'Ubah Rutinitas Transfer' : 'Tambah Rutinitas Transfer',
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

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dari Rekening',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _sourceCtrl,
                        decoration: const InputDecoration(hintText: 'BTN'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ke Rekening',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _destCtrl,
                        decoration: const InputDecoration(hintText: 'BCA'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            const Text(
              'Peruntukan / Nama Pos',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                hintText: 'Contoh: Internet, IPL + Air, Emas Pegadaian',
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              'Nominal Transfer (Rp)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _amountCtrl,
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
                hintText: '0',
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              'Catatan (Opsional)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                hintText: 'Misal: Transfer tiap tanggal 2',
              ),
            ),
            const SizedBox(height: 20),

            PrimaryButton(
              text: isEdit ? 'Simpan Perubahan' : 'Simpan Rutinitas',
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
