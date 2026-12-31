import '../../domain/entities/budget_item_entity.dart';
import '../../domain/entities/payment_method.dart';

class BudgetItemModel extends BudgetItemEntity {
  const BudgetItemModel({
    required super.id,
    required super.familyId,
    super.pocketId,
    super.transactionId,
    required super.itemName,
    super.qty = 1,
    super.unit,
    super.unitPrice = 0,
    super.paymentMethod,
    super.dueDay,
    super.isPaid = false,
    super.notes,
    super.createdBy,
    required super.updatedAt,
  });

  static double _parseDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  factory BudgetItemModel.fromJson(Map<String, dynamic> json) {
    return BudgetItemModel(
      id: json['id'] as String,
      familyId: json['family_id'] as String,
      pocketId: json['pocket_id'] as String?,
      transactionId: json['transaction_id'] as String?,
      itemName: json['item_name'] as String? ?? 'Item',
      qty: _parseDouble(json['qty'], fallback: 1.0),
      unit: json['unit'] as String?,
      unitPrice: _parseDouble(json['unit_price']),
      paymentMethod:
          PaymentMethod.fromDbNullable(json['payment_method'] as String?),
      dueDay: json['due_day'] != null
          ? (json['due_day'] is num
              ? (json['due_day'] as num).toInt()
              : int.tryParse(json['due_day'].toString()))
          : null,
      isPaid: json['is_paid'] as bool? ?? false,
      notes: json['notes'] as String?,
      createdBy: json['created_by'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Payload untuk INSERT/UPSERT (kolom GENERATED `subtotal` tidak disertakan)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'family_id': familyId,
      'pocket_id': pocketId,
      'transaction_id': transactionId,
      'item_name': itemName,
      'qty': qty,
      'unit': unit,
      'unit_price': unitPrice,
      'payment_method': paymentMethod?.dbValue,
      'due_day': dueDay,
      'is_paid': isPaid,
      'notes': notes,
      if (createdBy != null && createdBy!.isNotEmpty) 'created_by': createdBy,
    };
  }

  factory BudgetItemModel.fromEntity(BudgetItemEntity entity) {
    return BudgetItemModel(
      id: entity.id,
      familyId: entity.familyId,
      pocketId: entity.pocketId,
      transactionId: entity.transactionId,
      itemName: entity.itemName,
      qty: entity.qty,
      unit: entity.unit,
      unitPrice: entity.unitPrice,
      paymentMethod: entity.paymentMethod,
      dueDay: entity.dueDay,
      isPaid: entity.isPaid,
      notes: entity.notes,
      createdBy: entity.createdBy,
      updatedAt: entity.updatedAt,
    );
  }
}
