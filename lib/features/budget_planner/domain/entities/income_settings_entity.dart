import 'package:equatable/equatable.dart';

/// Pengaturan pendapatan bulanan keluarga (Joint Income: Suami + Istri + Lainnya)
/// untuk kalkulasi Gaji THP, Gaji Estimasi, Gaji Lebih, dan Daily Safe-to-Spend.
class IncomeSettingsEntity extends Equatable {
  final String id;
  final String familyId;
  final DateTime periodMonth; // Dinormalisasi ke tanggal 1 tiap bulan

  // Komponen Pendapatan Suami
  final int hariKerjaBulanIni;
  final double gajiPokok;
  final double tunjanganHarian;
  final double lembur;
  final double gajiEstimasi;

  // Komponen Pendapatan Istri
  final int hariKerjaIstri;
  final double gajiPokokIstri;
  final double tunjanganHarianIstri;
  final double lemburIstri;
  final double gajiEstimasiIstri;

  // Tambahan & Pembagi Bersama
  final double pemasukanLain;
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
    this.gajiEstimasi = 0,
    this.hariKerjaIstri = 22,
    this.gajiPokokIstri = 0,
    this.tunjanganHarianIstri = 0,
    this.lemburIstri = 0,
    this.gajiEstimasiIstri = 0,
    this.pemasukanLain = 0,
    this.daysInPeriod = 30,
    this.notes,
    this.updatedBy,
    required this.updatedAt,
  });

  /// Total THP Suami
  double get gajiThpSuami =>
      gajiPokok + (hariKerjaBulanIni * tunjanganHarian) + lembur;

  /// Total THP Istri
  double get gajiThpIstri =>
      gajiPokokIstri + (hariKerjaIstri * tunjanganHarianIstri) + lemburIstri;

  /// Total Joint Income (THP Suami + THP Istri + Pemasukan Lain)
  double get gajiThp => gajiThpSuami + gajiThpIstri + pemasukanLain;

  /// Total Baseline Gaji Estimasi Bersama (Suami + Istri)
  double get totalGajiEstimasi => gajiEstimasi + gajiEstimasiIstri;

  /// Selisih Joint Income terhadap Total Gaji Estimasi Bersama
  double get gajiLebih => gajiThp - totalGajiEstimasi;

  IncomeSettingsEntity copyWith({
    String? id,
    String? familyId,
    DateTime? periodMonth,
    int? hariKerjaBulanIni,
    double? gajiPokok,
    double? tunjanganHarian,
    double? lembur,
    double? gajiEstimasi,
    int? hariKerjaIstri,
    double? gajiPokokIstri,
    double? tunjanganHarianIstri,
    double? lemburIstri,
    double? gajiEstimasiIstri,
    double? pemasukanLain,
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
      gajiEstimasi: gajiEstimasi ?? this.gajiEstimasi,
      hariKerjaIstri: hariKerjaIstri ?? this.hariKerjaIstri,
      gajiPokokIstri: gajiPokokIstri ?? this.gajiPokokIstri,
      tunjanganHarianIstri: tunjanganHarianIstri ?? this.tunjanganHarianIstri,
      lemburIstri: lemburIstri ?? this.lemburIstri,
      gajiEstimasiIstri: gajiEstimasiIstri ?? this.gajiEstimasiIstri,
      pemasukanLain: pemasukanLain ?? this.pemasukanLain,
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
        gajiEstimasi,
        hariKerjaIstri,
        gajiPokokIstri,
        tunjanganHarianIstri,
        lemburIstri,
        gajiEstimasiIstri,
        pemasukanLain,
        daysInPeriod,
        notes,
        updatedBy,
        updatedAt,
      ];
}
