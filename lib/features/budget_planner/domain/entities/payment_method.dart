/// Metode pembayaran yang digunakan untuk pemisahan Tunai vs. Cashless
enum PaymentMethod {
  cash('cash', 'Tunai'),
  cashless('cashless', 'Cashless');

  final String dbValue;
  final String label;

  const PaymentMethod(this.dbValue, this.label);

  static PaymentMethod fromDb(String? value) {
    if (value == 'cash') return PaymentMethod.cash;
    return PaymentMethod.cashless;
  }

  static PaymentMethod? fromDbNullable(String? value) {
    if (value == null || value.isEmpty) return null;
    if (value == 'cash') return PaymentMethod.cash;
    if (value == 'cashless') return PaymentMethod.cashless;
    return null;
  }
}

/// Jenis Pot anggaran rumah tangga
enum PocketType {
  regular('regular', 'Pot Reguler'),
  kids('kids', 'Kebutuhan Anak'),
  subscription('subscription', 'Langganan & Tagihan'),
  savings('savings', 'Tabungan Rutin');

  final String dbValue;
  final String label;

  const PocketType(this.dbValue, this.label);

  static PocketType fromDb(String? value) {
    for (final item in PocketType.values) {
      if (item.dbValue == value) return item;
    }
    return PocketType.regular;
  }
}
