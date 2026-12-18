import 'package:appdev_finalproject/app.dart';
import 'package:appdev_finalproject/controllers/renttrack_controller.dart';
import 'package:appdev_finalproject/models/landlord_plan.dart';
import 'package:appdev_finalproject/models/payment.dart';
import 'package:appdev_finalproject/models/tenant.dart';
import 'package:appdev_finalproject/models/utility_meter.dart';
import 'package:appdev_finalproject/services/local_rent_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late RentTrackController controller;
  late LocalRentRepository repository;
  const dina = Tenant(
    id: 'dina',
    name: 'Dina Tan',
    room: '104',
    email: 'dina@example.test',
    rent: 300000,
  );

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    repository = LocalRentRepository(SharedPreferencesAsync());
    controller = RentTrackController(repository);
    await controller.load();
    controller.signIn('landlord');
    await controller.saveTenant(dina);
  });

  tearDown(() => controller.dispose());

  test(
    'shared water splits exact cents and keeps its allocation after publishing',
    () async {
      const rates = {Utility.electricity: 1200, Utility.water: 4000};
      const electricity = MeterReadings(previous: 100000, current: 145200);
      const water = MeterReadings(previous: 20000, current: 28000);
      final december = DateTime(2030, 12);
      final january = DateTime(2031, 1);
      await expectLater(controller.saveUtilityRates(rates), throwsStateError);
      expect(
        () => controller.createBillDraft(
          tenantId: dina.id,
          month: december,
          due: december,
          charges: {'Rent': 300000},
          electricityReadings: electricity,
        ),
        throwsStateError,
      );
      await controller.selectDemoPlan(LandlordPlan.pro);
      await controller.saveUtilityRates(rates);
      await expectLater(
        controller.saveSharedWater(
          month: december,
          readings: const MeterReadings(previous: 30, current: 20),
          boarderIds: {dina.id},
        ),
        throwsStateError,
      );
      await controller.saveSharedWater(
        month: december,
        readings: water,
        boarderIds: {'ana', 'ben', dina.id},
      );
      final split = controller.sharedWaterMonth(december)!;
      expect(split.meter.amount, 32000);
      expect(split.shares, {'ana': 10667, 'ben': 10667, dina.id: 10666});
      final draft = controller.createBillDraft(
        tenantId: dina.id,
        month: december,
        due: december,
        charges: {'Rent': 300000},
        electricityReadings: electricity,
      );
      expect(draft.charges['Electricity'], 54240);
      expect(draft.charges['Water'], 10666);
      expect(draft.meterCharges.keys, [Utility.electricity]);
      expect(draft.total, 364906);
      await controller.selectDemoPlan(LandlordPlan.basic);
      await expectLater(controller.publish(draft), throwsStateError);
      await controller.selectDemoPlan(LandlordPlan.pro);
      await controller.publish(draft);
      await expectLater(
        controller.saveSharedWater(
          month: december,
          readings: water,
          boarderIds: {dina.id},
        ),
        throwsStateError,
      );
      await controller.recordPayment(
        draft.id,
        Payment('utility-demo', 10000, DateTime.now()),
      );
      await controller.saveUtilityRates({
        Utility.water: 5000,
        Utility.electricity: 1350,
      });

      final reopened = RentTrackController(repository);
      addTearDown(reopened.dispose);
      await reopened.load();
      reopened.signIn('landlord');
      final previous = reopened.previousMonthElectricity(dina, january);
      expect(previous?.readings.current, 145200);
      expect(previous?.rate, 1200);
      expect(
        reopened.previousMonthElectricity(dina, DateTime(2031, 2)),
        isNull,
      );
      expect(reopened.utilityRates[Utility.electricity], 1350);
      final anaDraft = reopened.createBillDraft(
        tenantId: 'ana',
        month: december,
        due: december,
        charges: {'Rent': 300000, 'Electricity': 20000},
      );
      expect(anaDraft.charges['Water'], 10667);
      expect(anaDraft.sharedWater?.meter.rate, 4000);
      expect(anaDraft.charges['Electricity'], 20000);
      await reopened.publish(anaDraft);
      final eligibleMonth = reopened.sharedWaterMonth(december);
      expect(eligibleMonth?.shares, split.shares);
      await reopened.saveSharedWater(
        month: january,
        readings: const MeterReadings(previous: 28000, current: 28000),
        boarderIds: {dina.id},
      );
      final nextDraft = reopened.createBillDraft(
        tenantId: dina.id,
        month: january,
        due: january,
        charges: {'Rent': 300000},
        electricityReadings: const MeterReadings(
          previous: 145200,
          current: 145230,
        ),
      );
      expect(nextDraft.charges['Electricity'], 41); // 0.03 × ₱13.50 rounds up.
      expect(nextDraft.charges['Water'], 0);
      reopened.signIn(dina.id);
      expect(reopened.utilityRates, isEmpty);
      expect(reopened.sharedWaterMonth(december), isNull);
      await expectLater(reopened.saveUtilityRates(rates), throwsStateError);
      final published = reopened.bill(draft.id);
      expect(published.total, 364906);
      expect(published.balance, 354906);
      expect(published.meterCharges[Utility.electricity]?.rate, 1200);
      expect(published.sharedWater?.boarderCount, 3);
      expect(published.sharedWater?.meter.readings.current, 28000);
    },
  );

  testWidgets(
    'Pro landlord calculates charges and boarder sees usage on published bill',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await controller.selectDemoPlan(LandlordPlan.pro);
      await controller.saveTenant(
        const Tenant(
          id: 'ella',
          name: 'Ella Reyes',
          room: '105',
          email: 'ella@example.test',
          rent: 300000,
        ),
      );
      await tester.pumpWidget(RentTrackApp(controller: controller));

      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> enter(String label, String value) async {
        final field = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == label,
        );
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field, value);
        await tester.pumpAndSettle();
      }

      await tap('Create bill');
      await tap('Set utility rates');
      await enter('Electricity rate', '12.50');
      await enter('Water rate', '40');
      await tap('Save rates');
      await tap('Set shared water');
      await enter('Previous water reading', '20');
      await enter('Current water reading', '28');
      expect(find.text('Dina Tan · Room 104'), findsOneWidget);
      expect(find.text('Ella Reyes · Room 105'), findsOneWidget);
      expect(find.text('₱320'), findsOneWidget);
      expect(find.text('₱160'), findsOneWidget);
      await tap('Save water split');
      final tenantField = find.byType(DropdownButtonFormField<Tenant>);
      await tester.ensureVisible(tenantField);
      await tester.pumpAndSettle();
      await tester.tap(tenantField);
      await tester.pumpAndSettle();
      await tap('Dina Tan · 104');
      await enter('Previous electricity reading', '100');
      await enter('Current electricity reading', '145.2');
      expect(find.text('₱565'), findsOneWidget);
      expect(find.text('₱160'), findsOneWidget);
      await tap('Review bill');
      expect(find.text('₱3,725'), findsOneWidget);
      await tap('Publish bill');
      expect(find.text('Bill details'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      controller.signIn(dina.id);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bills'));
      await tester.pumpAndSettle();
      final bill = controller.bills.single;
      final billTile = find.ancestor(
        of: find.text('₱3,725'),
        matching: find.byType(InkWell),
      );
      await tester.ensureVisible(billTile);
      await tester.pumpAndSettle();
      await tester.tap(billTile);
      await tester.pumpAndSettle();
      expect(find.textContaining('45.2 kWh × ₱12.50 per kWh'), findsOneWidget);
      expect(find.textContaining('8 m³ × ₱40 per m³'), findsOneWidget);
      expect(
        find.textContaining('₱320 split among 2 boarders'),
        findsOneWidget,
      );
      expect(bill.total, 372500);
      expect(tester.takeException(), isNull);
    },
  );
}
