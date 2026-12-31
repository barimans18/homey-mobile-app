import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/income_settings_entity.dart';

class IncomeSettingsModel extends IncomeSettingsEntity {
  const IncomeSettingsModel({
    required super.id,
    required super.familyId,
    required super.periodMonth,
    super.hariKerjaBulanIni = 22,
    super.gajiPokok = 0,
    super.tunjanganHarian = 0,
    super.lembur = 0,
    super.pemasukanLain = 0,
    super.gajiEstimasi = 0,
    super.daysInPeriod = 30,
    super.notes,
    super.updatedBy,
    required super.updatedAt,
  });

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  factory IncomeSettingsModel.fromJson(Map<String, dynamic> json) {
    final parsedMonth = json['period_month'] != null
        ? DateTime.tryParse(json['period_month'].toString()) ?? DateTime.now()
        : DateTime.now();

    return IncomeSettingsModel(
      id: json['id'] as String,
      familyId: json['family_id'] as String,
      periodMonth: HomeyFormatters.normalizePeriodMonth(parsedMonth),
      hariKerjaBulanIni: (json['hari_kerja_bulan_ini'] is num)
          ? (json['hari_kerja_bulan_ini'] as num).toInt()
          : int.tryParse(json['hari_kerja_bulan_ini']?.toString() ?? '') ?? 22,
      gajiPokok: _parseDouble(json['gaji_pokok']),
      tunjanganHarian: _parseDouble(json['tunjangan_harian']),
      lembur: _parseDouble(json['lembur']),
      pemasukanLain: _parseDouble(json['pemasukan_lain']),
      gajiEstimasi: _parseDouble(json['gaji_estimasi']),
      daysInPeriod: (json['days_in_period'] is num)
          ? (json['days_in_period'] as num).toInt()
          : int.tryParse(json['days_in_period']?.toString() ?? '') ?? 30,
      notes: json['notes'] as String?,
      updatedBy: json['updated_by'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Payload untuk INSERT/UPSERT ke Supabase (kolom GENERATED tidak disertakan)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'family_id': familyId,
      'period_month': HomeyFormatters.periodMonthToIso(periodMonth),
      'hari_kerja_bulan_ini': hariKerjaBulanIni,
      'gaji_pokok': gajiPokok,
      'tunjangan_harian': tunjanganHarian,
      'lembur': lembur,
      'pemasukan_lain': pemasukanLain,
      'gaji_estimasi': gajiEstimasi,
      'days_in_period': daysInPeriod,
      'notes': notes,
      if (updatedBy != null && updatedBy!.isNotEmpty) 'updated_by': updatedBy,
    };
  }

  factory IncomeSettingsModel.fromEntity(IncomeSettingsEntity entity) {
    return IncomeSettingsModel(
      id: entity.id,
      familyId: entity.familyId,
      periodMonth: entity.periodMonth,
      hariKerjaBulanIni: entity.hariKerjaBulanIni,
      gajiPokok: entity.gajiPokok,
      tunjanganHarian: entity.tunjanganHarian,
      lembur: entity.lembur,
      pemasukanLain: entity.pemasukanLain,
      gajiEstimasi: entity.gajiEstimasi,
      daysInPeriod: entity.daysInPeriod,
      notes: entity.notes,
      updatedBy: entity.updatedBy,
      updatedAt: entity.updatedAt,
    );
  }
}
