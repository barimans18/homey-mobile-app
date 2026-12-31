import 'package:equatable/equatable.dart';

/// Pengaturan pendapatan bulanan keluarga untuk kalkulator Gaji THP,
/// Gaji Estimasi, Gaji Lebih, dan pembagi Daily Safe-to-Spend.
class IncomeSettingsEntity extends Equatable {
  final String id;
  final String familyId;
  final DateTime periodMonth; // Dinormalisasi ke tanggal 1 tiap bulan
  final int hariKerjaBulanIni;
  final double gajiPokok;
  final double tunjanganHarian;
  final double lembur;
  final double pemasukanLain;
  final double gajiEstimasi;
  final int daysInPeriod;
  final String? notes;
  final String? updatedBy;
  final DateTime updatedAt;

  const IncomeSettingsEntity({
    required this.id,
    required this.familyId,
    required this.periodMonth,
    this.hariKerjaBulanIni = 22,
    this.gajiPokok = 0,
    this.tunjanganHarian = 0,
    this.lembur = 0,
    this.pemasukanLain = 0,
    this.gajiEstimasi = 0,
    this.daysInPeriod = 30,
    this.notes,
    this.updatedBy,
    required this.updatedAt,
  });

  /// Total Gaji Take-Home Pay (THP)
  double get gajiThp =>
      gajiPokok + (hariKerjaBulanIni * tunjanganHarian) + lembur + pemasukanLain;

  /// Selisih Gaji THP terhadap baseline Gaji Estimasi (bisa surplus atau minus)
  double get gajiLebih => gajiThp - gajiEstimasi;

  IncomeSettingsEntity copyWith({
    String? id,
    String? familyId,
    DateTime? periodMonth,
    int? hariKerjaBulanIni,
    double? gajiPokok,
    double? tunjanganHarian,
    double? lembur,
    double? pemasukanLain,
    double? gajiEstimasi,
    int? daysInPeriod,
    String? notes,
    String? updatedBy,
    DateTime? updatedAt,
  }) {
    return IncomeSettingsEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      periodMonth: periodMonth ?? this.periodMonth,
      hariKerjaBulanIni: hariKerjaBulanIni ?? this.hariKerjaBulanIni,
      gajiPokok: gajiPokok ?? this.gajiPokok,
      tunjanganHarian: tunjanganHarian ?? this.tunjanganHarian,
      lembur: lembur ?? this.lembur,
      pemasukanLain: pemasukanLain ?? this.pemasukanLain,
      gajiEstimasi: gajiEstimasi ?? this.gajiEstimasi,
      daysInPeriod: daysInPeriod ?? this.daysInPeriod,
      notes: notes ?? this.notes,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        familyId,
        periodMonth,
        hariKerjaBulanIni,
        gajiPokok,
        tunjanganHarian,
        lembur,
        pemasukanLain,
        gajiEstimasi,
        daysInPeriod,
        notes,
        updatedBy,
        updatedAt,
      ];
}
