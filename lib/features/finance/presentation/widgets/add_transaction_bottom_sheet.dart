import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/responsive/adaptive_dialog.dart';
import '../../../../core/presentation/widgets/payment_method_segmented_control.dart';
import '../../../../core/presentation/widgets/primary_button.dart';
import '../../../../core/utils/currency_format.dart';
import '../../../budget_planner/domain/entities/pocket_entity.dart';
import '../../../budget_planner/presentation/cubit/budget_planner_cubit.dart';
import '../../../budget_planner/presentation/cubit/budget_planner_state.dart';
import '../../domain/entities/transaction_entity.dart';
import '../cubit/finance_cubit.dart';

class AddTransactionBottomSheet extends StatefulWidget {
  final String familyId;
  final String userId;

  const AddTransactionBottomSheet({
    super.key,
    required this.familyId,
    required this.userId,
  });

  static Future<void> show(
    BuildContext context, {
    required String familyId,
    required String userId,
  }) {
    final financeCubit = context.read<FinanceCubit>();
    BudgetPlannerCubit? budgetCubit;
    try {
      budgetCubit = context.read<BudgetPlannerCubit>();
    } catch (_) {
      budgetCubit = null;
    }

    return AdaptiveModal.show(
      context: context,
      maxWidth: 540,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: financeCubit),
          if (budgetCubit != null) BlocProvider.value(value: budgetCubit),
        ],
        child: AddTransactionBottomSheet(
          familyId: familyId,
          userId: userId,
        ),
      ),
    );
  }

  @override
  State<AddTransactionBottomSheet> createState() =>
      _AddTransactionBottomSheetState();
}

class _AddTransactionBottomSheetState extends State<AddTransactionBottomSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  String _type = 'expense'; // 'expense' atau 'income'
  String _paymentMethod = 'cashless'; // 'cash' atau 'cashless'
  String _selectedCategory = 'Dapur & Makanan';
  String? _selectedPocketId;
  bool _isLoading = false;

  final List<String> _expenseCategories = [
    'Dapur & Makanan',
    'Tagihan & Utilitas',
    'Kebutuhan Anak',
    'Belanja Rumah',
    'Transportasi',
    'Hiburan & Rekreasi',
    'Kesehatan',
    'Lainnya',
  ];

  final List<String> _incomeCategories = [
    'Gaji & Pendapatan',
    'Bonus & Tunjangan',
    'Bisnis Bersama',
    'Investasi',
    'Lainnya',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTypeChanged(String newType) {
    setState(() {
      _type = newType;
      _selectedCategory = newType == 'expense'
          ? _expenseCategories.first
          : _incomeCategories.first;
      if (newType == 'income') {
        _selectedPocketId = null;
      }
    });
  }

  Future<void> _submitTransaction() async {
    final title = _titleController.text.trim();
    final amountText = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = double.tryParse(amountText);

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan masukkan judul transaksi'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nominal harus lebih besar dari 0'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final newTransaction = TransactionEntity(
      id: const Uuid().v4(),
      familyId: widget.familyId,
      userId: widget.userId,
      type: _type,
      amount: amount,
      category: _selectedCategory,
      title: title,
      paymentMethod: _paymentMethod,
      pocketId: _type == 'expense' ? _selectedPocketId : null,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      transactionDate: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await context.read<FinanceCubit>().addTransaction(newTransaction);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _type == 'expense'
                ? 'Pengeluaran berhasil dicatat!'
                : 'Pemasukan berhasil dicatat!',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.accentGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final currentCategories =
        _type == 'expense' ? _expenseCategories : _incomeCategories;

    List<PocketEntity> availablePockets = const [];
    try {
      final budgetState = context.watch<BudgetPlannerCubit>().state;
      if (budgetState is BudgetPlannerLoaded) {
        availablePockets = budgetState.monthPockets;
      }
    } catch (_) {}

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
            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Catat Transaksi Kas',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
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

            // Type Segmented Toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.segmentedTrack,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTypeButton(
                      label: 'Pengeluaran',
                      typeValue: 'expense',
                      color: AppColors.terracottaDeep,
                      icon: Icons.arrow_upward_rounded,
                    ),
                  ),
                  Expanded(
                    child: _buildTypeButton(
                      label: 'Pemasukan',
                      typeValue: 'income',
                      color: AppColors.cashText,
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Metode Bayar: Tunai vs Cashless
            const Text(
              'Metode Bayar',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            PaymentMethodSegmentedControl(
              selectedValue: _paymentMethod,
              onChanged: (val) => setState(() => _paymentMethod = val),
            ),
            const SizedBox(height: 16),

            // Nominal Input
            const Text(
              'Nominal (Rp)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
                hintText: '0',
              ),
            ),
            const SizedBox(height: 14),

            // Judul Transaksi
            const Text(
              'Judul Transaksi',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: _type == 'expense'
                    ? 'Misal: Belanja Sayur & Daging'
                    : 'Misal: Gaji Bulanan Masuk',
                prefixIcon: const Icon(
                  Icons.edit_note_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            ),

            // Pilih Pot Anggaran (Opsional untuk Pengeluaran)
            if (_type == 'expense' && availablePockets.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Hubungkan ke Pot Anggaran (Opsional)',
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
                children: [
                  ChoiceChip(
                    label: const Text('Tanpa Pot'),
                    selected: _selectedPocketId == null,
                    onSelected: (v) {
                      if (v) setState(() => _selectedPocketId = null);
                    },
                  ),
                  ...availablePockets.map((pocket) {
                    final selected = _selectedPocketId == pocket.id;
                    return ChoiceChip(
                      label: Text(pocket.name),
                      selected: selected,
                      selectedColor: AppColors.cashSurface,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected
                            ? AppColors.cashText
                            : AppColors.textPrimary,
                      ),
                      onSelected: (v) {
                        if (v) {
                          setState(() {
                            _selectedPocketId = pocket.id;
                            _paymentMethod = pocket.paymentMethod.dbValue;
                          });
                        }
                      },
                    );
                  }),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // Kategori Chips
            const Text(
              'Kategori',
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
              children: currentCategories.map((cat) {
                final isSelected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  selectedColor: _type == 'expense'
                      ? AppColors.accentTerracotta.withValues(alpha: 0.16)
                      : AppColors.cashSurface,
                  backgroundColor: AppColors.background,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (_type == 'expense'
                            ? AppColors.terracottaDeep
                            : AppColors.cashText)
                        : AppColors.textPrimary,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? (_type == 'expense'
                            ? AppColors.terracottaDeep
                            : AppColors.cashText)
                        : AppColors.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedCategory = cat);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Catatan Opsional
            const Text(
              'Catatan Tambahan (Opsional)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Tulis keterangan tambahan...',
              ),
            ),
            const SizedBox(height: 20),

            PrimaryButton(
              text: 'Simpan ke Kas Bersama',
              isLoading: _isLoading,
              icon: Icons.check_circle_rounded,
              onPressed: _submitTransaction,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeButton({
    required String label,
    required String typeValue,
    required Color color,
    required IconData icon,
  }) {
    final isSelected = _type == typeValue;

    return InkWell(
      onTap: () => _onTypeChanged(typeValue),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
