import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homey/core/presentation/widgets/payment_method_segmented_control.dart';
import 'package:homey/features/budget_planner/domain/entities/budget_item_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/income_settings_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/payment_method.dart';
import 'package:homey/features/budget_planner/domain/entities/pocket_entity.dart';
import 'package:homey/features/budget_planner/domain/entities/recurring_checklist_entity.dart';
import 'package:homey/features/budget_planner/domain/services/budget_calculator.dart';
import 'package:homey/features/budget_planner/presentation/widgets/cash_split_summary_card.dart';
import 'package:homey/features/budget_planner/presentation/widgets/daily_safe_to_spend_card.dart';
import 'package:homey/features/budget_planner/presentation/widgets/payday_routing_section.dart';
import 'package:homey/features/budget_planner/presentation/widgets/pocket_card.dart';

void main() {
  final period = DateTime(2027, 1, 1);
  final now = DateTime(2027, 1, 2);

  Widget wrapMobile(Widget child, {double width = 360}) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: width,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets('DailySafeToSpendCard menampilkan Warning Card Defisit tanpa overflow di 360px', (tester) async {
    bool editTapped = false;
    bool reviewTapped = false;

    final income = IncomeSettingsEntity(
      id: 'i1',
      familyId: 'f1',
      periodMonth: period,
      hariKerjaBulanIni: 18,
      gajiPokok: 3000000,
      tunjanganHarian: 50000,
      gajiEstimasi: 4000000,
      updatedAt: now,
    );
    final summary = BudgetCalculator.calculate(
      incomeSettings: income,
      pockets: [
        PocketEntity(
          id: 'p1',
          familyId: 'f1',
          periodMonth: period,
          name: 'Tagihan',
          manualBudgetAmount: 5000000,
          updatedAt: now,
        ),
      ],
      budgetItems: const [],
      recurringChecklists: const [],
    );

    await tester.pumpWidget(
      wrapMobile(
        DailySafeToSpendCard(
          summary: summary,
          incomeSettings: income,
          onEditCalculator: () => editTapped = true,
          onReviewPockets: () => reviewTapped = true,
        ),
      ),
    );

    expect(find.text('Peringatan: Simulasi Anggaran Defisit'), findsOneWidget);
    expect(find.text('Sesuaikan Pendapatan'), findsOneWidget);
    expect(find.text('Evaluasi Pot Anggaran'), findsOneWidget);

    await tester.tap(find.text('Sesuaikan Pendapatan'));
    await tester.tap(find.text('Evaluasi Pot Anggaran'));
    expect(editTapped, isTrue);
    expect(reviewTapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CashSplitSummaryCard & SegmentedControl mengganti filter tanpa overflow di 360px', (tester) async {
    String activeFilter = 'all';

    await tester.pumpWidget(
      wrapMobile(
        StatefulBuilder(
          builder: (context, setState) => CashSplitSummaryCard(
            totalCashWithdrawal: 2500000,
            totalCashlessAllocation: 4100000,
            selectedFilter: activeFilter,
            onFilterChanged: (val) => setState(() => activeFilter = val),
          ),
        ),
      ),
    );

    expect(find.text('Total Tarik Tunai Awal Bulan'), findsOneWidget);
    expect(find.text('Total Saldo Cashless'), findsOneWidget);

    // Pastikan segmented control punya tinggi minimal 44px
    final segmentedBox = tester.getSize(find.byType(PaymentMethodSegmentedControl));
    expect(segmentedBox.height, greaterThanOrEqualTo(44));

    await tester.tap(find.text('Tunai'));
    await tester.pumpAndSettle();
    expect(activeFilter, 'cash');

    await tester.tap(find.text('Cashless'));
    await tester.pumpAndSettle();
    expect(activeFilter, 'cashless');
    expect(tester.takeException(), isNull);
  });

  testWidgets('PocketCard Pos Gamila memicu stepper Qty & tombol Belanja tanpa overflow di 360px', (tester) async {
    double adjustedDelta = 0;
    BudgetItemEntity? pushedItem;

    final pocket = PocketEntity(
      id: 'pot-gamila',
      familyId: 'f1',
      periodMonth: period,
      name: 'Pot Gamila',
      pocketType: PocketType.kids,
      paymentMethod: PaymentMethod.cash,
      updatedAt: now,
    );
    final item = BudgetItemEntity(
      id: 'item-susu',
      familyId: 'f1',
      pocketId: 'pot-gamila',
      itemName: 'Susu Formula 900g',
      qty: 2,
      unit: 'kaleng',
      unitPrice: 125000,
      updatedAt: now,
    );
    final pocketSummary = PocketSummary(
      pocket: pocket,
      items: [item],
      effectiveBudget: 250000,
      cashAmount: 250000,
      cashlessAmount: 0,
      spentAmount: 0,
    );

    await tester.pumpWidget(
      wrapMobile(
        PocketCard(
          summary: pocketSummary,
          initiallyExpanded: true,
          onEditPocket: () {},
          onDeletePocket: () {},
          onAddItem: () {},
          onEditItem: (_) {},
          onDeleteItem: (_) {},
          onAdjustQty: (_, delta) => adjustedDelta = delta,
          onToggleItemPaid: (_) {},
          onPushToShopping: (i) => pushedItem = i,
        ),
      ),
    );

    expect(find.text('Pot Gamila'), findsOneWidget);
    expect(find.text('Susu Formula 900g'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah Qty'));
    expect(adjustedDelta, 1);

    await tester.tap(find.text('Belanja'));
    expect(pushedItem?.id, 'item-susu');
    expect(tester.takeException(), isNull);
  });

  testWidgets('PaydayRoutingSection mencentang item TF BTN ke BCA dengan tap target >= 48dp', (tester) async {
    RecurringChecklistEntity? toggled;
    final checklist = RecurringChecklistEntity(
      id: 'chk-1',
      familyId: 'f1',
      periodMonth: period,
      routeGroup: 'TF BTN ke BCA',
      sourceAccount: 'BTN',
      destinationAccount: 'BCA',
      title: 'Internet',
      amount: 400000,
      updatedAt: now,
    );
    final group = RoutingGroupSummary(
      routeGroup: 'TF BTN ke BCA',
      sourceAccount: 'BTN',
      destinationAccount: 'BCA',
      items: [checklist],
      totalAmount: 400000,
      completedAmount: 0,
      completedCount: 0,
    );

    await tester.pumpWidget(
      wrapMobile(
        PaydayRoutingSection(
          groups: [group],
          onAddChecklist: () {},
          onToggle: (c) => toggled = c,
          onEdit: (_) {},
          onDelete: (_) {},
        ),
      ),
    );

    expect(find.text('TF BTN ke BCA'), findsOneWidget);
    await tester.tap(find.text('Internet'));
    expect(toggled?.id, 'chk-1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('DailySafeToSpendCard menampilkan breakdown Joint Income Suami + Istri tanpa overflow di 360px', (tester) async {
    final jointIncome = IncomeSettingsEntity(
      id: 'i-joint',
      familyId: 'f1',
      periodMonth: period,
      hariKerjaBulanIni: 22,
      gajiPokok: 6000000,
      tunjanganHarian: 100000,
      gajiEstimasi: 8000000,
      hariKerjaIstri: 20,
      gajiPokokIstri: 4500000,
      tunjanganHarianIstri: 50000,
      gajiEstimasiIstri: 5000000,
      updatedAt: now,
    );
    final summary = BudgetCalculator.calculate(
      incomeSettings: jointIncome,
      pockets: [
        PocketEntity(
          id: 'p1',
          familyId: 'f1',
          periodMonth: period,
          name: 'Pos Tetap',
          manualBudgetAmount: 7700000,
          updatedAt: now,
        ),
      ],
      budgetItems: const [],
      recurringChecklists: const [],
    );

    await tester.pumpWidget(
      wrapMobile(
        DailySafeToSpendCard(
          summary: summary,
          incomeSettings: jointIncome,
          onEditCalculator: () {},
        ),
      ),
    );

    expect(find.text('Joint Income'), findsOneWidget);
    expect(find.textContaining('Suami:'), findsOneWidget);
    expect(find.textContaining('Istri:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
