import 'package:equatable/equatable.dart';
import 'payment_method.dart';

/// Entity Pot Anggaran (Pocket) seperti Pot 1 Dapur Pokok, Pot Gamila, Langganan, dll.
class PocketEntity extends Equatable {
  final String id;
  final String familyId;
  final DateTime periodMonth;
  final String name;
  final PocketType pocketType;
  final PaymentMethod paymentMethod;
  final double manualBudgetAmount;
  final bool isFixedExpense;
  final String? iconName;
  final int sortOrder;
  final String? notes;
  final String? createdBy;
  final DateTime updatedAt;

  const PocketEntity({
    required this.id,
    required this.familyId,
    required this.periodMonth,
    required this.name,
    this.pocketType = PocketType.regular,
    this.paymentMethod = PaymentMethod.cash,
    this.manualBudgetAmount = 0,
    this.isFixedExpense = true,
    this.iconName,
    this.sortOrder = 0,
    this.notes,
    this.createdBy,
    required this.updatedAt,
  });

  bool get isKidsPocket => pocketType == PocketType.kids;
  bool get isSubscriptionPocket => pocketType == PocketType.subscription;
  bool get isSavingsPocket => pocketType == PocketType.savings;

  PocketEntity copyWith({
    String? id,
    String? familyId,
    DateTime? periodMonth,
    String? name,
    PocketType? pocketType,
    PaymentMethod? paymentMethod,
    double? manualBudgetAmount,
    bool? isFixedExpense,
    String? iconName,
    int? sortOrder,
    String? notes,
    String? createdBy,
    DateTime? updatedAt,
  }) {
    return PocketEntity(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      periodMonth: periodMonth ?? this.periodMonth,
      name: name ?? this.name,
      pocketType: pocketType ?? this.pocketType,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      manualBudgetAmount: manualBudgetAmount ?? this.manualBudgetAmount,
      isFixedExpense: isFixedExpense ?? this.isFixedExpense,
      iconName: iconName ?? this.iconName,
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
        name,
        pocketType,
        paymentMethod,
        manualBudgetAmount,
        isFixedExpense,
        iconName,
        sortOrder,
        notes,
        createdBy,
        updatedAt,
      ];
}
