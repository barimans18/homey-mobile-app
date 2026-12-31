import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/recurring_checklist_entity.dart';

class RecurringChecklistModel extends RecurringChecklistEntity {
  const RecurringChecklistModel({
    required super.id,
    required super.familyId,
    required super.periodMonth,
    required super.routeGroup,
    required super.sourceAccount,
    required super.destinationAccount,
    required super.title,
    super.amount = 0,
    super.paymentMethod = PaymentMethod.cashless,
    super.pocketId,
    super.isCompleted = false,
    super.completedAt,
    super.completedBy,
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

  factory RecurringChecklistModel.fromJson(Map<String, dynamic> json) {
    final parsedMonth = json['period_month'] != null
        ? DateTime.tryParse(json['period_month'].toString()) ?? DateTime.now()
        : DateTime.now();

    return RecurringChecklistModel(
      id: json['id'] as String,
      familyId: json['family_id'] as String,
      periodMonth: HomeyFormatters.normalizePeriodMonth(parsedMonth),
      routeGroup: json['route_group'] as String? ?? 'Transfer Rutin',
      sourceAccount: json['source_account'] as String? ?? 'Rekening Utama',
      destinationAccount: json['destination_account'] as String? ?? 'Tujuan',
      title: json['title'] as String? ?? 'Transfer',
      amount: _parseDouble(json['amount']),
      paymentMethod: PaymentMethod.fromDb(json['payment_method'] as String?),
      pocketId: json['pocket_id'] as String?,
      isCompleted: json['is_completed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'].toString())
          : null,
      completedBy: json['completed_by'] as String?,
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
      'route_group': routeGroup,
      'source_account': sourceAccount,
      'destination_account': destinationAccount,
      'title': title,
      'amount': amount,
      'payment_method': paymentMethod.dbValue,
      'pocket_id': pocketId,
      'is_completed': isCompleted,
      'completed_at': completedAt?.toIso8601String(),
      'completed_by': completedBy,
      'sort_order': sortOrder,
      'notes': notes,
      if (createdBy != null && createdBy!.isNotEmpty) 'created_by': createdBy,
    };
  }

  factory RecurringChecklistModel.fromEntity(RecurringChecklistEntity entity) {
    return RecurringChecklistModel(
      id: entity.id,
      familyId: entity.familyId,
      periodMonth: entity.periodMonth,
      routeGroup: entity.routeGroup,
      sourceAccount: entity.sourceAccount,
      destinationAccount: entity.destinationAccount,
      title: entity.title,
      amount: entity.amount,
      paymentMethod: entity.paymentMethod,
      pocketId: entity.pocketId,
      isCompleted: entity.isCompleted,
      completedAt: entity.completedAt,
      completedBy: entity.completedBy,
      sortOrder: entity.sortOrder,
      notes: entity.notes,
      createdBy: entity.createdBy,
      updatedAt: entity.updatedAt,
    );
  }
}
