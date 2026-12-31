import '../../domain/entities/payment_method.dart';
import '../../domain/entities/shopping_item_entity.dart';

class ShoppingItemModel extends ShoppingItemEntity {
  const ShoppingItemModel({
    required super.id,
    required super.familyId,
    super.sourceType = 'manual',
    super.pocketId,
    super.budgetItemId,
    required super.itemName,
    super.qty = 1,
    super.unit,
    super.estimatedUnitPrice = 0,
    super.paymentMethod = PaymentMethod.cash,
    super.isPurchased = false,
    super.purchasedAt,
    super.purchasedBy,
    super.notes,
    super.createdBy,
    required super.updatedAt,
  });

  static double _parseDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  factory ShoppingItemModel.fromJson(Map<String, dynamic> json) {
    return ShoppingItemModel(
      id: json['id'] as String,
      familyId: json['family_id'] as String,
      sourceType: json['source_type'] as String? ?? 'manual',
      pocketId: json['pocket_id'] as String?,
      budgetItemId: json['budget_item_id'] as String?,
      itemName: json['item_name'] as String? ?? 'Item Belanja',
      qty: _parseDouble(json['qty'], fallback: 1.0),
      unit: json['unit'] as String?,
      estimatedUnitPrice: _parseDouble(json['estimated_unit_price']),
      paymentMethod: PaymentMethod.fromDb(json['payment_method'] as String?),
      isPurchased: json['is_purchased'] as bool? ?? false,
      purchasedAt: json['purchased_at'] != null
          ? DateTime.tryParse(json['purchased_at'].toString())
          : null,
      purchasedBy: json['purchased_by'] as String?,
      notes: json['notes'] as String?,
      createdBy: json['created_by'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Payload untuk INSERT/UPSERT (kolom GENERATED `estimated_total` tidak disertakan)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'family_id': familyId,
      'source_type': sourceType,
      'pocket_id': pocketId,
      'budget_item_id': budgetItemId,
      'item_name': itemName,
      'qty': qty,
      'unit': unit,
      'estimated_unit_price': estimatedUnitPrice,
      'payment_method': paymentMethod.dbValue,
      'is_purchased': isPurchased,
      'purchased_at': purchasedAt?.toIso8601String(),
      'purchased_by': purchasedBy,
      'notes': notes,
      if (createdBy != null && createdBy!.isNotEmpty) 'created_by': createdBy,
    };
  }

  factory ShoppingItemModel.fromEntity(ShoppingItemEntity entity) {
    return ShoppingItemModel(
      id: entity.id,
      familyId: entity.familyId,
      sourceType: entity.sourceType,
      pocketId: entity.pocketId,
      budgetItemId: entity.budgetItemId,
      itemName: entity.itemName,
      qty: entity.qty,
      unit: entity.unit,
      estimatedUnitPrice: entity.estimatedUnitPrice,
      paymentMethod: entity.paymentMethod,
      isPurchased: entity.isPurchased,
      purchasedAt: entity.purchasedAt,
      purchasedBy: entity.purchasedBy,
      notes: entity.notes,
      createdBy: entity.createdBy,
      updatedAt: entity.updatedAt,
    );
  }
}
