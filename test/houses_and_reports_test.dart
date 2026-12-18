import 'package:appdev_finalproject/app.dart';
import 'package:appdev_finalproject/controllers/renttrack_controller.dart';
import 'package:appdev_finalproject/models/landlord_plan.dart';
import 'package:appdev_finalproject/models/room_issue.dart';
import 'package:appdev_finalproject/models/tenant.dart';
import 'package:appdev_finalproject/models/utility_meter.dart';
import 'package:appdev_finalproject/services/local_rent_repository.dart';
import 'package:appdev_finalproject/services/local_room_issue_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late RentTrackController controller;
  late LocalRoomIssueRepository issues;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final preferences = SharedPreferencesAsync();
    issues = LocalRoomIssueRepository(preferences);
    controller = RentTrackController(
      LocalRentRepository(preferences),
      roomIssueRepository: issues,
    );
    await controller.load();
    controller.signIn('landlord');
    await controller.saveBoardingHouse(name: 'River House');
    await controller.saveTenant(
      Tenant(
        id: 'maya',
        name: 'Maya',
        room: '101',
        email: 'maya@example.test',
        rent: 300000,
        houseId: controller.boardingHouses.last.id,
      ),
    );
  });

  tearDown(() {
    controller.dispose();
    issues.dispose();
  });

  test('same room number can belong to different houses with separate water splits', () async {
    await controller.selectDemoPlan(LandlordPlan.pro);
    await controller.saveUtilityRates({
      Utility.water: 4000,
      Utility.electricity: 1200,
    });
    final houseId = controller.boardingHouses.last.id;
    final month = DateTime(2030, 1);
    expect(controller.findTenants(houseId: houseId).single.name, 'Maya');
    expect(
      controller.availableWaterBoarders(month, houseId: houseId).single.id,
      'maya',
    );
    await expectLater(
      controller.saveSharedWater(
        month: month,
        houseId: houseId,
        readings: const MeterReadings(previous: 0, current: 5000),
        boarderIds: {'ana'},
      ),
      throwsStateError,
    );
    await controller.saveSharedWater(
      month: month,
      houseId: houseId,
      readings: const MeterReadings(previous: 0, current: 5000),
      boarderIds: {'maya'},
    );
    await controller.saveSharedWater(
      month: month,
      readings: const MeterReadings(previous: 0, current: 1000),
      boarderIds: {'ana'},
    );
    final draft = controller.createBillDraft(
      tenantId: 'maya',
      month: month,
      due: month,
      charges: {'Rent': 300000},
    );
    expect(draft.charges['Water'], 20000);
    expect(draft.houseId, houseId);
    await controller.publish(draft);
    expect(controller.sharedWaterLocked(month, houseId: houseId), isTrue);
    expect(controller.sharedWaterLocked(month), isFalse);
    await controller.load();
    expect(
      controller.findBills(month: month, houseId: houseId).single.houseId,
      houseId,
    );
    expect(controller.houseName(houseId), 'River House');
  });

  testWidgets('editing a tenant can select the last house on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    for (var i = 1; i <= 10; i++) {
      await controller.saveBoardingHouse(name: 'Boarding House $i');
    }
    const longName = 'Riverside Garden Boarding House and Residential Annex';
    await controller.saveBoardingHouse(name: longName);
    final selectedHouse = controller.boardingHouses.last;
    await tester.pumpWidget(RentTrackApp(controller: controller));
    await tester.tap(find.byTooltip('Tenants'));
    await tester.pumpAndSettle();
    final edit = find.byTooltip('Edit Maya');
    final pageList = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(edit, 180, scrollable: pageList);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();

    expect(find.text('Edit tenant'), findsOneWidget);
    await tester.tap(find.text('River House'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    final bounds = tester.getRect(sheet);
    expect(bounds.top, greaterThan(0));
    expect(bounds.right, lessThanOrEqualTo(320));
    final choices = find.descendant(
      of: sheet,
      matching: find.byType(Scrollable),
    );
    final option = find.text(longName);
    await tester.scrollUntilVisible(option, 160, scrollable: choices);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();

    expect(sheet, findsNothing);
    expect(option, findsOneWidget);
    final save = find.text('Save tenant');
    await tester.scrollUntilVisible(save, 170, scrollable: pageList);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      controller.tenants.singleWhere((t) => t.id == 'maya').houseId,
      selectedHouse.id,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('boarder reports an issue and sees the landlord reply', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    controller.signIn('maya');
    await tester.pumpWidget(RentTrackApp(controller: controller));

    Future<void> tap(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> enter(String label, String value) async {
      final target = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == label,
      );
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.enterText(target, value);
    }

    await tap('Report a room issue');
    await tap('New room report');
    expect(find.text('River House · Room 101'), findsOneWidget);
    await enter('Subject', 'Leaking faucet');
    await enter('What happened?', 'Water is dripping under the sink.');
    await tap('Send report');
    expect(find.text('Leaking faucet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    controller.signIn('landlord');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Room reports'), 140);
    await tap('Room reports');
    await tap('Update report');
    await enter('Reply to boarder', 'I’ll check it tomorrow.');
    await tap('Save update');
    expect(find.text('I’ll check it tomorrow.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    controller.signIn('maya');
    await tester.pumpAndSettle();
    await tap('Report a room issue');
    expect(find.text('I’ll check it tomorrow.'), findsOneWidget);
    final own = await controller.watchRoomIssues().first;
    await expectLater(
      controller.updateRoomIssue(own.single.id, IssueStatus.resolved, ''),
      throwsStateError,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    controller.signIn('ana');
    await tester.pumpAndSettle();
    await tap('Report a room issue');
    expect(find.text('No reports yet'), findsOneWidget);
    expect(find.text('Sample room report'), findsOneWidget);
    expect(find.text('Loose door handle'), findsOneWidget);
    expect(find.text('Update report'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
