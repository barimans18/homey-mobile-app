/// Utilitas murni untuk menghitung durasi pernikahan (tahun/bulan) dan umur pasangan
class ImportantDatesUtil {
  ImportantDatesUtil._();

  /// Menghitung lama pernikahan dalam format ramah baca (mis. "3 tahun 5 bulan", "8 bulan", "12 hari")
  static String formatMarriageDuration(
    DateTime weddingDate, {
    DateTime? now,
  }) {
    final todayRef = now ?? DateTime.now();
    final today = DateTime(todayRef.year, todayRef.month, todayRef.day);
    final start = DateTime(
      weddingDate.year,
      weddingDate.month,
      weddingDate.day,
    );

    if (today.isBefore(start)) {
      final daysUntil = start.difference(today).inDays;
      return '$daysUntil hari lagi';
    }

    int years = today.year - start.year;
    int months = today.month - start.month;
    if (today.day < start.day) {
      months -= 1;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    if (years > 0 && months > 0) {
      return '$years thn $months bln';
    }
    if (years > 0) {
      return '$years tahun';
    }
    if (months > 0) {
      return '$months bulan';
    }

    final days = today.difference(start).inDays;
    if (days == 0) return 'Hari ini';
    return '$days hari';
  }

  /// Menghitung umur pasangan dari tanggal lahir (mis. "31 tahun")
  static String? formatAge(
    DateTime birthDate, {
    DateTime? now,
  }) {
    final todayRef = now ?? DateTime.now();
    final today = DateTime(todayRef.year, todayRef.month, todayRef.day);
    final birth = DateTime(birthDate.year, birthDate.month, birthDate.day);

    if (today.isBefore(birth)) return null;

    int years = today.year - birth.year;
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      years -= 1;
    }
    if (years < 0) return null;
    return '$years tahun';
  }
}
