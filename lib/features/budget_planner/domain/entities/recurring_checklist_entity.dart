import 'package:equatable/equatable.dart';
import 'payment_method.dart';

/// Entity Checklist Rutinitas Gajian (Auto-Checklist Money Routing antar rekening)
class RecurringChecklistEntity extends Equatable {
  final String id;
  final String familyId;
  final DateTime periodMonth;
  final String routeGroup; // Misal: 'TF BTN ke BCA'
  final String sourceAccount; // Misal: 'BTN'
  final String destinationAccount; // Misal: 'BCA'
  final String title; // Misal: 'Internet', 'IPL + Air', 'Emas Pegadaian'
  final double amount;
  final PaymentMethod paymentMethod;
  final String? pocketId;
  final bool isCompleted;
  final DateTime? completedAt;
  final String? completedBy;
  final int sortOrder;
  final String? notes;
  final String? createdBy;
  final DateTime updatedAt;

  const RecurringChecklistEntity({
    required this.id,
    required this.familyId,
    required this.periodMonth,
    required this.routeGroup,
    required this.sourceAccount,
    required this.destinationAccount,
    required this.title,
    this.amount = 0,
    this.paymentMethod = PaymentMethod.cashless,
    this.pocketId,
    this.isCompleted = false,
    this.completedAt,
    this.completedBy,
    this.sortOrder = 0,
    this.notes,
    this.createdBy,
    required this.updatedAt,
  });

  RecurringChecklistEntity copyWith({
    String? id,
    String? familyId,
    DateTime? periodMonth,
    String? routeGroup,
    String? sourceAccount,
    String? destinationAccount,
    String? title,
    double? amount,
    PaymentMethod? paymentMethod,
    String? pocketId,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    String? completedBy,
    bool clearCompletedBy = false,
    int? sortOrder,
    String? notes,
    String? createdBy,
    DateTime? updatedAt,
  }) {
    return RecurringChecklistEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      periodMonth: periodMonth ?? this.periodMonth,
      routeGroup: routeGroup ?? this.routeGroup,
      sourceAccount: sourceAccount ?? this.sourceAccount,
      destinationAccount: destinationAccount ?? this.destinationAccount,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      pocketId: pocketId ?? this.pocketId,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      completedBy: clearCompletedBy ? null : (completedBy ?? this.completedBy),
      sortOrder: sortOrder ?? this.sortOrder,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        familyId,
        periodMonth,
        routeGroup,
        sourceAccount,
        destinationAccount,
        title,
        amount,
        paymentMethod,
        pocketId,
        isCompleted,
        completedAt,
        completedBy,
        sortOrder,
        notes,
        createdBy,
        updatedAt,
      ];
}
