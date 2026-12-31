import 'package:equatable/equatable.dart';
import 'payment_method.dart';

/// Entity sub-item rincian anggaran (Qty x Harga Satuan) di dalam Pot atau Transaksi
class BudgetItemEntity extends Equatable {
  final String id;
  final String familyId;
  final String? pocketId;
  final String? transactionId;
  final String itemName;
  final double qty;
  final String? unit;
  final double unitPrice;
  final PaymentMethod? paymentMethod; // Null berarti mewarisi metode bayar Pot
  final int? dueDay; // Tanggal jatuh tempo bulanan (1-31), relevan untuk langganan
  final bool isPaid;
  final String? notes;
  final String? createdBy;
  final DateTime updatedAt;

  const BudgetItemEntity({
    required this.id,
    required this.familyId,
    this.pocketId,
    this.transactionId,
    required this.itemName,
    this.qty = 1,
    this.unit,
    this.unitPrice = 0,
    this.paymentMethod,
    this.dueDay,
    this.isPaid = false,
    this.notes,
    this.createdBy,
    required this.updatedAt,
  });

  /// Subtotal terhitung otomatis (dibulatkan 2 desimal selaras Postgres round(qty * unit_price, 2))
  double get subtotal => double.parse((qty * unitPrice).toStringAsFixed(2));

  BudgetItemEntity copyWith({
    String? id,
    String? familyId,
    String? pocketId,
    String? transactionId,
    String? itemName,
    double? qty,
    String? unit,
    double? unitPrice,
    PaymentMethod? paymentMethod,
    bool clearPaymentMethod = false,
    int? dueDay,
    bool clearDueDay = false,
    bool? isPaid,
    String? notes,
    String? createdBy,
    DateTime? updatedAt,
  }) {
    return BudgetItemEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      pocketId: pocketId ?? this.pocketId,
      transactionId: transactionId ?? this.transactionId,
      itemName: itemName ?? this.itemName,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      dueDay: clearDueDay ? null : (dueDay ?? this.dueDay),
      isPaid: isPaid ?? this.isPaid,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        familyId,
        pocketId,
        transactionId,
        itemName,
        qty,
        unit,
        unitPrice,
        paymentMethod,
        dueDay,
        isPaid,
        notes,
        createdBy,
        updatedAt,
      ];
}
