import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_radii.dart';
import '../../../../core/presentation/responsive/adaptive_dialog.dart';
import '../../../../core/presentation/widgets/primary_button.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/income_settings_entity.dart';
import '../cubit/budget_planner_cubit.dart';

/// Modal Kalkulator Pendapatan Dinamis & Simulasi Daily Safe-to-Spend
/// Menghitung live: Gaji THP, Gaji Estimasi, Gaji Lebih, dan deteksi defisit sebelum disimpan.
class IncomeCalculatorSheet extends StatefulWidget {
  final String familyId;
  final String userId;
  final DateTime periodMonth;
  final IncomeSettingsEntity? existingSettings;
  final IncomeSettingsEntity? prefillFromLatest;
  final double totalFixedExpenses;

  const IncomeCalculatorSheet({
    super.key,
    required this.familyId,
    required this.userId,
    required this.periodMonth,
    this.existingSettings,
    this.prefillFromLatest,
    required this.totalFixedExpenses,
  });

  static Future<void> show(
    BuildContext context, {
    required String familyId,
    required String userId,
    required DateTime periodMonth,
    IncomeSettingsEntity? existingSettings,
    IncomeSettingsEntity? prefillFromLatest,
    required double totalFixedExpenses,
  }) {
    final cubit = context.read<BudgetPlannerCubit>();
    return AdaptiveModal.show(
      context: context,
      maxWidth: 560,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: IncomeCalculatorSheet(
          familyId: familyId,
          userId: userId,
          periodMonth: periodMonth,
          existingSettings: existingSettings,
          prefillFromLatest: prefillFromLatest,
          totalFixedExpenses: totalFixedExpenses,
        ),
      ),
    );
  }

  @override
  State<IncomeCalculatorSheet> createState() => _IncomeCalculatorSheetState();
}

class _IncomeCalculatorSheetState extends State<IncomeCalculatorSheet> {
  late int _hariKerja;
  late int _daysInPeriod;
  late final TextEditingController _gajiPokokCtrl;
  late final TextEditingController _tunjanganHarianCtrl;
  late final TextEditingController _lemburCtrl;
  late final TextEditingController _pemasukanLainCtrl;
  late final TextEditingController _gajiEstimasiCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final base = widget.existingSettings ?? widget.prefillFromLatest;
    _hariKerja = base?.hariKerjaBulanIni ?? 22;
    _daysInPeriod = base?.daysInPeriod ?? 30;
    _gajiPokokCtrl = TextEditingController(
      text: _formatInitAmount(base?.gajiPokok ?? 0),
    );
    _tunjanganHarianCtrl = TextEditingController(
      text: _formatInitAmount(base?.tunjanganHarian ?? 0),
    );
    _lemburCtrl = TextEditingController(
      text: _formatInitAmount(widget.existingSettings?.lembur ?? 0),
    );
    _pemasukanLainCtrl = TextEditingController(
      text: _formatInitAmount(widget.existingSettings?.pemasukanLain ?? 0),
    );
    _gajiEstimasiCtrl = TextEditingController(
      text: _formatInitAmount(base?.gajiEstimasi ?? 0),
    );
  }

  String _formatInitAmount(double value) {
    if (value <= 0) return '';
    return value.round().toString();
  }

  double _parseAmount(TextEditingController ctrl) {
    final cleaned = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }

  double get _previewThp =>
      _parseAmount(_gajiPokokCtrl) +
      (_hariKerja * _parseAmount(_tunjanganHarianCtrl)) +
      _parseAmount(_lemburCtrl) +
      _parseAmount(_pemasukanLainCtrl);

  double get _previewLebih => _previewThp - _parseAmount(_gajiEstimasiCtrl);
  double get _previewRemaining => _previewThp - widget.totalFixedExpenses;
  double get _previewDaily => _previewRemaining / _daysInPeriod;
  bool get _isDeficit => _previewRemaining < 0;

  @override
  void dispose() {
    _gajiPokokCtrl.dispose();
    _tunjanganHarianCtrl.dispose();
    _lemburCtrl.dispose();
    _pemasukanLainCtrl.dispose();
    _gajiEstimasiCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final entity = IncomeSettingsEntity(
      id: widget.existingSettings?.id ?? const Uuid().v4(),
      familyId: widget.familyId,
      periodMonth: HomeyFormatters.normalizePeriodMonth(widget.periodMonth),
      hariKerjaBulanIni: _hariKerja,
      gajiPokok: _parseAmount(_gajiPokokCtrl),
      tunjanganHarian: _parseAmount(_tunjanganHarianCtrl),
      lembur: _parseAmount(_lemburCtrl),
      pemasukanLain: _parseAmount(_pemasukanLainCtrl),
      gajiEstimasi: _parseAmount(_gajiEstimasiCtrl),
      daysInPeriod: _daysInPeriod,
      updatedBy: widget.userId,
      updatedAt: DateTime.now(),
    );

    await context.read<BudgetPlannerCubit>().saveIncomeSettings(entity);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
                const Expanded(
                  child: Text(
                    'Kalkulator Pendapatan Dinamis',
                    style: TextStyle(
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
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Live Simulation Preview Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _isDeficit
                    ? AppColors.deficitSurface
                    : AppColors.cashSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isDeficit ? AppColors.error : AppColors.accentGreen,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isDeficit
                        ? 'Simulasi Defisit Bulanan'
                        : 'Estimasi Jatah Makan & Jajan / Hari',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _isDeficit
                          ? AppColors.deficitText
                          : AppColors.cashText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _isDeficit
                          ? '-${HomeyFormatters.rupiah(_previewRemaining.abs())} (${HomeyFormatters.rupiah(_previewDaily)} / hari)'
                          : '${HomeyFormatters.rupiah(_previewDaily)} / hari',
                      style: HomeyFormatters.tabular(
                        TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _isDeficit
                              ? AppColors.deficitText
                              : AppColors.cashText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'THP: ${HomeyFormatters.rupiah(_previewThp)} • Lebih: ${HomeyFormatters.rupiah(_previewLebih, showPlusSign: true)}',
                    style: HomeyFormatters.tabular(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _isDeficit
                            ? AppColors.deficitText
                            : AppColors.cashText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Stepper Hari Kerja Bulan Ini (44x44 tap targets)
            _buildIntegerStepperRow(
              label: 'Hari Kerja Bulan Ini',
              value: _hariKerja,
              unit: 'hari',
              min: 0,
              max: 31,
              onChanged: (v) => setState(() => _hariKerja = v),
            ),
            const SizedBox(height: 12),

            _buildCurrencyField(
              label: 'Gaji Pokok (Rp)',
              controller: _gajiPokokCtrl,
              hint: 'Contoh: 6000000',
            ),
            const SizedBox(height: 12),
            _buildCurrencyField(
              label: 'Tunjangan Harian / Uang Makan-Transport (Rp / hari)',
              controller: _tunjanganHarianCtrl,
              hint: 'Contoh: 75000',
            ),
            const SizedBox(height: 12),
            _buildCurrencyField(
              label: 'Lembur (Opsional, Rp)',
              controller: _lemburCtrl,
              hint: '0',
            ),
            const SizedBox(height: 12),
            _buildCurrencyField(
              label: 'Pemasukan Lain / Tambahan (Opsional, Rp)',
              controller: _pemasukanLainCtrl,
              hint: '0',
            ),
            const SizedBox(height: 12),
            _buildCurrencyField(
              label: 'Gaji Estimasi / Baseline Patokan (Rp)',
              controller: _gajiEstimasiCtrl,
              hint: 'Dipakai menghitung Gaji Lebih',
            ),
            const SizedBox(height: 12),

            _buildIntegerStepperRow(
              label: 'Pembagi Harian (Default 30 hari)',
              value: _daysInPeriod,
              unit: 'hari',
              min: 1,
              max: 31,
              onChanged: (v) => setState(() => _daysInPeriod = v),
            ),
            const SizedBox(height: 20),

            PrimaryButton(
              text: 'Simpan Simulasi Pendapatan',
              isLoading: _isSaving,
              icon: Icons.check_circle_outline_rounded,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntegerStepperRow({
    required String label,
    required int value,
    required String unit,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.remove_rounded, size: 20),
            tooltip: 'Kurangi',
            onPressed: value > min ? () => onChanged(value - 1) : null,
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 64,
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: HomeyFormatters.tabular(
                const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            tooltip: 'Tambah',
            onPressed: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyField({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          style: HomeyFormatters.tabular(
            const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}
