import 'package:equatable/equatable.dart';
import 'payment_method.dart';

/// Entity Daftar Belanja Terpisah (`shopping_items`) terhubung dengan Pos Anak (Gamila)
class ShoppingItemEntity extends Equatable {
  final String id;
  final String familyId;
  final String sourceType; // 'manual', 'kids_budget', 'pocket_budget', 'meal_plan'
  final String? pocketId;
  final String? budgetItemId;
  final String itemName;
  final double qty;
  final String? unit;
  final double estimatedUnitPrice;
  final PaymentMethod paymentMethod;
  final bool isPurchased;
  final DateTime? purchasedAt;
  final String? purchasedBy;
  final String? notes;
  final String? createdBy;
  final DateTime updatedAt;

  const ShoppingItemEntity({
    required this.id,
    required this.familyId,
    this.sourceType = 'manual',
    this.pocketId,
    this.budgetItemId,
    required this.itemName,
    this.qty = 1,
    this.unit,
    this.estimatedUnitPrice = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.isPurchased = false,
    this.purchasedAt,
    this.purchasedBy,
    this.notes,
    this.createdBy,
    required this.updatedAt,
  });

  double get estimatedTotal =>
      double.parse((qty * estimatedUnitPrice).toStringAsFixed(2));

  ShoppingItemEntity copyWith({
    String? id,
    String? familyId,
    String? sourceType,
    String? pocketId,
    String? budgetItemId,
    String? itemName,
    double? qty,
    String? unit,
    double? estimatedUnitPrice,
    PaymentMethod? paymentMethod,
    bool? isPurchased,
    DateTime? purchasedAt,
    bool clearPurchasedAt = false,
    String? purchasedBy,
    bool clearPurchasedBy = false,
    String? notes,
    String? createdBy,
    DateTime? updatedAt,
  }) {
    return ShoppingItemEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      sourceType: sourceType ?? this.sourceType,
      pocketId: pocketId ?? this.pocketId,
      budgetItemId: budgetItemId ?? this.budgetItemId,
      itemName: itemName ?? this.itemName,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      estimatedUnitPrice: estimatedUnitPrice ?? this.estimatedUnitPrice,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isPurchased: isPurchased ?? this.isPurchased,
      purchasedAt: clearPurchasedAt ? null : (purchasedAt ?? this.purchasedAt),
      purchasedBy: clearPurchasedBy ? null : (purchasedBy ?? this.purchasedBy),
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        familyId,
        sourceType,
        pocketId,
        budgetItemId,
        itemName,
        qty,
        unit,
        estimatedUnitPrice,
        paymentMethod,
        isPurchased,
        purchasedAt,
        purchasedBy,
        notes,
        createdBy,
        updatedAt,
      ];
}
