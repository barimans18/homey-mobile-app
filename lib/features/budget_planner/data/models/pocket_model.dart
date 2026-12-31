import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/pocket_entity.dart';

class PocketModel extends PocketEntity {
  const PocketModel({
    required super.id,
    required super.familyId,
    required super.periodMonth,
    required super.name,
    super.pocketType = PocketType.regular,
    super.paymentMethod = PaymentMethod.cash,
    super.manualBudgetAmount = 0,
    super.isFixedExpense = true,
    super.iconName,
    super.sortOrder = 0,
    super.notes,
    super.createdBy,
    required super.updatedAt,
  });

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  factory PocketModel.fromJson(Map<String, dynamic> json) {
    final parsedMonth = json['period_month'] != null
        ? DateTime.tryParse(json['period_month'].toString()) ?? DateTime.now()
        : DateTime.now();

    return PocketModel(
      id: json['id'] as String,
      familyId: json['family_id'] as String,
      periodMonth: HomeyFormatters.normalizePeriodMonth(parsedMonth),
      name: json['name'] as String? ?? 'Pot Baru',
      pocketType: PocketType.fromDb(json['pocket_type'] as String?),
      paymentMethod: PaymentMethod.fromDb(json['payment_method'] as String?),
      manualBudgetAmount: _parseDouble(json['manual_budget_amount']),
      isFixedExpense: json['is_fixed_expense'] as bool? ?? true,
      iconName: json['icon_name'] as String?,
      sortOrder: (json['sort_order'] is num)
          ? (json['sort_order'] as num).toInt()
          : int.tryParse(json['sort_order']?.toString() ?? '') ?? 0,
      notes: json['notes'] as String?,
      createdBy: json['created_by'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'family_id': familyId,
      'period_month': HomeyFormatters.periodMonthToIso(periodMonth),
      'name': name,
      'pocket_type': pocketType.dbValue,
      'payment_method': paymentMethod.dbValue,
      'manual_budget_amount': manualBudgetAmount,
      'is_fixed_expense': isFixedExpense,
      'icon_name': iconName,
      'sort_order': sortOrder,
      'notes': notes,
      if (createdBy != null && createdBy!.isNotEmpty) 'created_by': createdBy,
    };
  }

  factory PocketModel.fromEntity(PocketEntity entity) {
    return PocketModel(
      id: entity.id,
      familyId: entity.familyId,
      periodMonth: entity.periodMonth,
      name: entity.name,
      pocketType: entity.pocketType,
      paymentMethod: entity.paymentMethod,
      manualBudgetAmount: entity.manualBudgetAmount,
      isFixedExpense: entity.isFixedExpense,
      iconName: entity.iconName,
      sortOrder: entity.sortOrder,
      notes: entity.notes,
      createdBy: entity.createdBy,
      updatedAt: entity.updatedAt,
    );
  }
}
