import 'package:flutter_test/flutter_test.dart';
import 'package:homey/features/budget_planner/domain/entities/budget_item_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/income_settings_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/payment_method.dart';
import 'package:homey/features/budget_planner/domain/entities/pocket_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/recurring_checklist_entity.dart';
import 'package:homey/features/budget_planner/domain/services/budget_calculator.dart';
import 'package:homey/features/finance/domain/entities/transaction_entity.dart';

void main() {
  final period = DateTime(2027, 1, 1);
  final now = DateTime(2027, 1, 2);

  group('BudgetCalculator - Bariman x Andhita 2027', () {
    test('menghitung Gaji THP, Gaji Lebih, Daily Safe-to-Spend, dan Tunai vs Cashless dengan akurat', () {
      final income = IncomeSettingsEntity(
        id: 'inc-1',
        familyId: 'fam-1',
        periodMonth: period,
        hariKerjaBulanIni: 22,
        gajiPokok: 6000000,
        tunjanganHarian: 100000, // 22 * 100rb = 2.200.000
        lembur: 300000,
        pemasukanLain: 500000,
        gajiEstimasi: 8000000,
        daysInPeriod: 30,
        updatedAt: now,
      );
      // Gaji THP = 6.000.000 + 2.200.000 + 300.000 + 500.000 = 9.000.000
      // Gaji Lebih = 9.000.000 - 8.000.000 = 1.000.000

      final potDapur = PocketEntity(
        id: 'pot-1',
        familyId: 'fam-1',
        periodMonth: period,
        name: 'Pot 1 Dapur Pokok',
        pocketType: PocketType.regular,
        paymentMethod: PaymentMethod.cash,
        sortOrder: 1,
        updatedAt: now,
      );
      final potGamila = PocketEntity(
        id: 'pot-gamila',
        familyId: 'fam-1',
        periodMonth: period,
        name: 'Pot Gamila',
        pocketType: PocketType.kids,
        paymentMethod: PaymentMethod.cash,
        sortOrder: 2,
        updatedAt: now,
      );
      final potLangganan = PocketEntity(
        id: 'pot-sub',
        familyId: 'fam-1',
        periodMonth: period,
        name: 'Langganan Bulanan',
        pocketType: PocketType.subscription,
        paymentMethod: PaymentMethod.cashless,
        sortOrder: 3,
        updatedAt: now,
      );
      final potManualBensin = PocketEntity(
        id: 'pot-bensin',
        familyId: 'fam-1',
        periodMonth: period,
        name: 'Pot 3 Bensin',
        pocketType: PocketType.regular,
        paymentMethod: PaymentMethod.cash,
        manualBudgetAmount: 500000, // tanpa sub-item, pakai manualBudgetAmount
        sortOrder: 4,
        updatedAt: now,
      );

      final items = [
        // Pot Dapur: 2 x 75.000 + 3 x 20.000 = 210.000 (cash)
        BudgetItemEntity(
          id: 'item-1',
          familyId: 'fam-1',
          pocketId: 'pot-1',
          itemName: 'Beras 5kg',
          qty: 2,
          unitPrice: 75000,
          updatedAt: now,
        ),
        BudgetItemEntity(
          id: 'item-2',
          familyId: 'fam-1',
          pocketId: 'pot-1',
          itemName: 'Minyak Goreng',
          qty: 3,
          unitPrice: 20000,
          updatedAt: now,
        ),
        // Pot Gamila: 4 x 125.000 (cash) + 2 x 95.000 (override cashless) = 690.000
        BudgetItemEntity(
          id: 'item-3',
          familyId: 'fam-1',
          pocketId: 'pot-gamila',
          itemName: 'Susu',
          qty: 4,
          unitPrice: 125000,
          updatedAt: now,
        ),
        BudgetItemEntity(
          id: 'item-4',
          familyId: 'fam-1',
          pocketId: 'pot-gamila',
          itemName: 'Pampers (Marketplace)',
          qty: 2,
          unitPrice: 95000,
          paymentMethod: PaymentMethod.cashless,
          updatedAt: now,
        ),
        // Langganan: 1 x 400.000 + 1 x 1.200.000 = 1.600.000 (cashless)
        BudgetItemEntity(
          id: 'item-5',
          familyId: 'fam-1',
          pocketId: 'pot-sub',
          itemName: 'Internet',
          qty: 1,
          unitPrice: 400000,
          updatedAt: now,
        ),
        BudgetItemEntity(
          id: 'item-6',
          familyId: 'fam-1',
          pocketId: 'pot-sub',
          itemName: 'IPL + Air + Listrik',
          qty: 1,
          unitPrice: 1200000,
          updatedAt: now,
        ),
      ];

      final checklists = [
        RecurringChecklistEntity(
          id: 'chk-1',
          familyId: 'fam-1',
          periodMonth: period,
          routeGroup: 'TF BTN ke BCA',
          sourceAccount: 'BTN',
          destinationAccount: 'BCA',
          title: 'Internet',
          amount: 400000,
          isCompleted: true,
          sortOrder: 1,
          updatedAt: now,
        ),
        RecurringChecklistEntity(
          id: 'chk-2',
          familyId: 'fam-1',
          periodMonth: period,
          routeGroup: 'TF BTN ke BCA',
          sourceAccount: 'BTN',
          destinationAccount: 'BCA',
          title: 'Emas Pegadaian',
          amount: 1000000,
          isCompleted: false,
          sortOrder: 2,
          updatedAt: now,
        ),
      ];

      final txList = [
        TransactionEntity(
          id: 'tx-1',
          familyId: 'fam-1',
          userId: 'user-1',
          type: 'expense',
          amount: 150000,
          category: 'Dapur & Makanan',
          title: 'Belanja Beras',
          paymentMethod: 'cash',
          pocketId: 'pot-1',
          transactionDate: now,
          createdAt: now,
        ),
      ];

      final summary = BudgetCalculator.calculate(
        incomeSettings: income,
        pockets: [potDapur, potGamila, potLangganan, potManualBensin],
        budgetItems: items,
        recurringChecklists: checklists,
        monthTransactions: txList,
      );

      // Total Fixed Expenses = 210.000 + 690.000 + 1.600.000 + 500.000 = 3.000.000
      // Remaining = 9.000.000 - 3.000.000 = 6.000.000
      // Daily Safe-to-Spend = 6.000.000 / 30 = 200.000
      // Cash Withdrawal = 210.000 + 500.000 (Susu) + 500.000 (Bensin) = 1.210.000
      // Cashless = 190.000 (Pampers override) + 1.600.000 (Langganan) = 1.790.000
      expect(summary.gajiThp, 9000000);
      expect(summary.gajiEstimasi, 8000000);
      expect(summary.gajiLebih, 1000000);
      expect(summary.totalFixedExpenses, 3000000);
      expect(summary.remainingMonthlyPool, 6000000);
      expect(summary.dailySafeToSpend, 200000);
      expect(summary.isDeficit, isFalse);
      expect(summary.deficitAmount, 0);
      expect(summary.totalCashWithdrawal, 1210000);
      expect(summary.totalCashlessAllocation, 1790000);

      // Realisasi pengeluaran di Pot 1
      final dapurSummary =
          summary.pocketSummaries.firstWhere((p) => p.pocket.id == 'pot-1');
      expect(dapurSummary.effectiveBudget, 210000);
      expect(dapurSummary.spentAmount, 150000);
      expect(dapurSummary.remainingAmount, 60000);

      // Pengelompokan Rutinitas Gajian
      expect(summary.routingGroups.length, 1);
      expect(summary.routingGroups.first.routeGroup, 'TF BTN ke BCA');
      expect(summary.routingGroups.first.totalAmount, 1400000);
      expect(summary.routingGroups.first.completedAmount, 400000);
      expect(summary.completedRoutingCount, 1);
      expect(summary.totalRoutingCount, 2);
    });

    test('mendeteksi defisit secara akurat ketika pos tetap melebihi Gaji THP', () {
      final income = IncomeSettingsEntity(
        id: 'inc-def',
        familyId: 'fam-1',
        periodMonth: period,
        hariKerjaBulanIni: 15,
        gajiPokok: 3000000,
        tunjanganHarian: 50000, // 750.000 -> THP 3.750.000
        gajiEstimasi: 4500000,
        daysInPeriod: 30,
        updatedAt: now,
      );

      final bigPocket = PocketEntity(
        id: 'pot-big',
        familyId: 'fam-1',
        periodMonth: period,
        name: 'Cicilan & Tagihan',
        pocketType: PocketType.subscription,
        paymentMethod: PaymentMethod.cashless,
        manualBudgetAmount: 4350000,
        updatedAt: now,
      );

      final summary = BudgetCalculator.calculate(
        incomeSettings: income,
        pockets: [bigPocket],
        budgetItems: const [],
        recurringChecklists: const [],
      );

      // 3.750.000 - 4.350.000 = -600.000 -> -20.000 / hari
      expect(summary.isDeficit, isTrue);
      expect(summary.deficitAmount, 600000);
      expect(summary.remainingMonthlyPool, -600000);
      expect(summary.dailySafeToSpend, -20000);
      expect(summary.gajiLebih, -750000);
    });

    test('menghitung Joint Income (Suami + Istri + Pemasukan Lain) dan Daily Safe-to-Spend bersama', () {
      final jointIncome = IncomeSettingsEntity(
        id: 'inc-joint',
        familyId: 'fam-1',
        periodMonth: period,
        // Suami: 6.000.000 + (22 * 100.000) + 300.000 = 8.500.000
        hariKerjaBulanIni: 22,
        gajiPokok: 6000000,
        tunjanganHarian: 100000,
        lembur: 300000,
        gajiEstimasi: 8000000,
        // Istri: 4.500.000 + (20 * 50.000) + 200.000 = 5.700.000
        hariKerjaIstri: 20,
        gajiPokokIstri: 4500000,
        tunjanganHarianIstri: 50000,
        lemburIstri: 200000,
        gajiEstimasiIstri: 5000000,
        // Tambahan bersama
        pemasukanLain: 800000,
        daysInPeriod: 30,
        updatedAt: now,
      );

      final fixedPocket = PocketEntity(
        id: 'pot-fixed',
        familyId: 'fam-1',
        periodMonth: period,
        name: 'Total Komitmen Tetap',
        manualBudgetAmount: 9000000,
        updatedAt: now,
      );

      final summary = BudgetCalculator.calculate(
        incomeSettings: jointIncome,
        pockets: [fixedPocket],
        budgetItems: const [],
        recurringChecklists: const [],
      );

      // Suami 8.500.000 + Istri 5.700.000 + Lain 800.000 = 15.000.000
      // Estimasi Bersama = 8.000.000 + 5.000.000 = 13.000.000 -> Lebih = +2.000.000
      // Sisa = 15.000.000 - 9.000.000 = 6.000.000 -> Daily = 200.000 / hari
      expect(summary.gajiThpSuami, 8500000);
      expect(summary.gajiThpIstri, 5700000);
      expect(summary.gajiThp, 15000000);
      expect(summary.gajiEstimasi, 13000000);
      expect(summary.gajiLebih, 2000000);
      expect(summary.remainingMonthlyPool, 6000000);
      expect(summary.dailySafeToSpend, 200000);
      expect(summary.isDeficit, isFalse);
    });
  });
}
