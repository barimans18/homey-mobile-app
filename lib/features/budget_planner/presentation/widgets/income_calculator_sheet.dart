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

/// Modal Kalkulator Pendapatan Gabungan (Joint Income: Suami + Istri + Bersama)
/// Menghitung live: THP Suami, THP Istri, Total Joint Income, Gaji Lebih, dan Daily Safe-to-Spend.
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
  int _activeTab = 0; // 0: Suami, 1: Istri, 2: Bersama

  late int _hariKerjaSuami;
  late int _hariKerjaIstri;
  late int _daysInPeriod;

  // Suami
  late final TextEditingController _gajiPokokSuamiCtrl;
  late final TextEditingController _tunjanganHarianSuamiCtrl;
  late final TextEditingController _lemburSuamiCtrl;
  late final TextEditingController _gajiEstimasiSuamiCtrl;

  // Istri
  late final TextEditingController _gajiPokokIstriCtrl;
  late final TextEditingController _tunjanganHarianIstriCtrl;
  late final TextEditingController _lemburIstriCtrl;
  late final TextEditingController _gajiEstimasiIstriCtrl;

  // Bersama
  late final TextEditingController _pemasukanLainCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final base = widget.existingSettings ?? widget.prefillFromLatest;
    _hariKerjaSuami = base?.hariKerjaBulanIni ?? 22;
    _hariKerjaIstri = base?.hariKerjaIstri ?? 22;
    _daysInPeriod = base?.daysInPeriod ?? 30;

    _gajiPokokSuamiCtrl = TextEditingController(
      text: _formatInitAmount(base?.gajiPokok ?? 0),
    );
    _tunjanganHarianSuamiCtrl = TextEditingController(
      text: _formatInitAmount(base?.tunjanganHarian ?? 0),
    );
    _lemburSuamiCtrl = TextEditingController(
      text: _formatInitAmount(widget.existingSettings?.lembur ?? 0),
    );
    _gajiEstimasiSuamiCtrl = TextEditingController(
      text: _formatInitAmount(base?.gajiEstimasi ?? 0),
    );

    _gajiPokokIstriCtrl = TextEditingController(
      text: _formatInitAmount(base?.gajiPokokIstri ?? 0),
    );
    _tunjanganHarianIstriCtrl = TextEditingController(
      text: _formatInitAmount(base?.tunjanganHarianIstri ?? 0),
    );
    _lemburIstriCtrl = TextEditingController(
      text: _formatInitAmount(widget.existingSettings?.lemburIstri ?? 0),
    );
    _gajiEstimasiIstriCtrl = TextEditingController(
      text: _formatInitAmount(base?.gajiEstimasiIstri ?? 0),
    );

    _pemasukanLainCtrl = TextEditingController(
      text: _formatInitAmount(widget.existingSettings?.pemasukanLain ?? 0),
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

  double get _previewThpSuami =>
      _parseAmount(_gajiPokokSuamiCtrl) +
      (_hariKerjaSuami * _parseAmount(_tunjanganHarianSuamiCtrl)) +
      _parseAmount(_lemburSuamiCtrl);

  double get _previewThpIstri =>
      _parseAmount(_gajiPokokIstriCtrl) +
      (_hariKerjaIstri * _parseAmount(_tunjanganHarianIstriCtrl)) +
      _parseAmount(_lemburIstriCtrl);

  double get _previewJointThp =>
      _previewThpSuami + _previewThpIstri + _parseAmount(_pemasukanLainCtrl);

  double get _previewTotalEstimasi =>
      _parseAmount(_gajiEstimasiSuamiCtrl) +
      _parseAmount(_gajiEstimasiIstriCtrl);

  double get _previewLebih => _previewJointThp - _previewTotalEstimasi;
  double get _previewRemaining => _previewJointThp - widget.totalFixedExpenses;
  double get _previewDaily => _previewRemaining / _daysInPeriod;
  bool get _isDeficit => _previewRemaining < 0;

  @override
  void dispose() {
    _gajiPokokSuamiCtrl.dispose();
    _tunjanganHarianSuamiCtrl.dispose();
    _lemburSuamiCtrl.dispose();
    _gajiEstimasiSuamiCtrl.dispose();
    _gajiPokokIstriCtrl.dispose();
    _tunjanganHarianIstriCtrl.dispose();
    _lemburIstriCtrl.dispose();
    _gajiEstimasiIstriCtrl.dispose();
    _pemasukanLainCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final entity = IncomeSettingsEntity(
      id: widget.existingSettings?.id ?? const Uuid().v4(),
      familyId: widget.familyId,
      periodMonth: HomeyFormatters.normalizePeriodMonth(widget.periodMonth),
      hariKerjaBulanIni: _hariKerjaSuami,
      gajiPokok: _parseAmount(_gajiPokokSuamiCtrl),
      tunjanganHarian: _parseAmount(_tunjanganHarianSuamiCtrl),
      lembur: _parseAmount(_lemburSuamiCtrl),
      gajiEstimasi: _parseAmount(_gajiEstimasiSuamiCtrl),
      hariKerjaIstri: _hariKerjaIstri,
      gajiPokokIstri: _parseAmount(_gajiPokokIstriCtrl),
      tunjanganHarianIstri: _parseAmount(_tunjanganHarianIstriCtrl),
      lemburIstri: _parseAmount(_lemburIstriCtrl),
      gajiEstimasiIstri: _parseAmount(_gajiEstimasiIstriCtrl),
      pemasukanLain: _parseAmount(_pemasukanLainCtrl),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kalkulator Joint Income',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Gabungan pendapatan Suami + Istri untuk jatah harian',
                        style: TextStyle(
                          fontSize: 12,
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
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Live Joint Income Preview Banner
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
                    'Joint Income: ${HomeyFormatters.rupiah(_previewJointThp)} • Lebih: ${HomeyFormatters.rupiah(_previewLebih, showPlusSign: true)}',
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
                  const SizedBox(height: 2),
                  Text(
                    'Suami ${HomeyFormatters.rupiah(_previewThpSuami)} + Istri ${HomeyFormatters.rupiah(_previewThpIstri)}',
                    style: HomeyFormatters.tabular(
                      TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _isDeficit
                            ? AppColors.deficitText
                            : AppColors.cashText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Segmented Tab Switcher: Suami | Istri | Bersama (minHeight 44dp)
            _buildRoleTabSwitcher(),
            const SizedBox(height: 14),

            if (_activeTab == 0) ...[
              _buildIntegerStepperRow(
                label: 'Hari Kerja Suami Bulan Ini',
                value: _hariKerjaSuami,
                unit: 'hari',
                min: 0,
                max: 31,
                onChanged: (v) => setState(() => _hariKerjaSuami = v),
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Gaji Pokok Suami (Rp)',
                controller: _gajiPokokSuamiCtrl,
                hint: 'Contoh: 6000000',
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Tunjangan Harian Suami (Rp / hari)',
                controller: _tunjanganHarianSuamiCtrl,
                hint: 'Uang makan & transport harian',
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Lembur / Bonus Suami (Opsional, Rp)',
                controller: _lemburSuamiCtrl,
                hint: '0',
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Gaji Estimasi / Baseline Suami (Rp)',
                controller: _gajiEstimasiSuamiCtrl,
                hint: 'Patokan bulanan untuk hitung Gaji Lebih',
              ),
            ] else if (_activeTab == 1) ...[
              _buildIntegerStepperRow(
                label: 'Hari Kerja Istri Bulan Ini',
                value: _hariKerjaIstri,
                unit: 'hari',
                min: 0,
                max: 31,
                onChanged: (v) => setState(() => _hariKerjaIstri = v),
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Gaji Pokok / Pendapatan Istri (Rp)',
                controller: _gajiPokokIstriCtrl,
                hint: 'Contoh: 4500000',
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Tunjangan Harian Istri (Opsional, Rp / hari)',
                controller: _tunjanganHarianIstriCtrl,
                hint: '0 jika gaji bulanan tetap',
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Lembur / Bonus Istri (Opsional, Rp)',
                controller: _lemburIstriCtrl,
                hint: '0',
              ),
              const SizedBox(height: 12),
              _buildCurrencyField(
                label: 'Gaji Estimasi / Baseline Istri (Opsional, Rp)',
                controller: _gajiEstimasiIstriCtrl,
                hint: 'Patokan bulanan Istri',
              ),
            ] else ...[
              _buildCurrencyField(
                label: 'Pemasukan Tambahan Bersama (Opsional, Rp)',
                controller: _pemasukanLainCtrl,
                hint: 'Usaha sampingan, bonus, dividen bersama',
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
            ],
            const SizedBox(height: 20),

            PrimaryButton(
              text: 'Simpan Joint Income',
              isLoading: _isSaving,
              icon: Icons.check_circle_outline_rounded,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleTabSwitcher() {
    const tabs = [
      (0, 'Suami', Icons.person_outline_rounded),
      (1, 'Istri', Icons.person_2_outlined),
      (2, 'Bersama', Icons.group_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segmentedTrack,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: tabs.map((tab) {
          final isSelected = _activeTab == tab.$1;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _activeTab = tab.$1),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      isSelected ? Border.all(color: AppColors.border) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      tab.$3,
                      size: 16,
                      color: isSelected
                          ? AppColors.terracottaDeep
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        tab.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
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
