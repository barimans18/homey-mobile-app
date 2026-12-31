import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Utilitas pemformatan Rupiah, angka tabular, dan periode bulan (YYYY-MM-01)
class HomeyFormatters {
  HomeyFormatters._();

  static final NumberFormat _rupiahFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String rupiah(num value, {bool showPlusSign = false}) {
    final isNegative = value < 0;
    final formatted = _rupiahFormatter.format(value.abs());
    if (isNegative) return '-$formatted';
    if (showPlusSign && value > 0) return '+$formatted';
    return formatted;
  }

  /// Format kuantitas rapi: 2.0 -> "2", 1.5 -> "1,5"
  static String qty(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');
  }

  /// Normalisasi tanggal ke hari ke-1 bulan berjalan (konsisten dengan CHECK Postgres)
  static DateTime normalizePeriodMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  /// Geser bulan maju/mundur secara aman lintas batas tahun (mis. Jan 2027 - 1 -> Des 2026)
  static DateTime addMonths(DateTime date, int offset) {
    return DateTime(date.year, date.month + offset, 1);
  }

  /// Format ISO date YYYY-MM-01 untuk Postgres `date`
  static String periodMonthToIso(DateTime date) {
    final normalized = normalizePeriodMonth(date);
    return '${normalized.year.toString().padLeft(4, '0')}-'
        '${normalized.month.toString().padLeft(2, '0')}-01';
  }

  static bool isSameMonth(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month;
  }

  /// Style helper untuk angka tabular (wajib per docs/design_system.md Bagian 2)
  static TextStyle tabular(TextStyle base) {
    return base.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
