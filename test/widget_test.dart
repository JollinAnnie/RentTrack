import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:appdev_finalproject/controllers/renttrack_controller.dart';
import 'package:appdev_finalproject/services/local_rent_repository.dart';
import 'package:appdev_finalproject/models/tenant.dart';
import 'package:appdev_finalproject/app.dart';

void main() {
  testWidgets('create, review, publish and record a partial payment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final controller = RentTrackController(
      LocalRentRepository(SharedPreferencesAsync()),
    );
    await controller.load();
    controller.signIn('landlord');
    await controller.saveTenant(
      const Tenant(
        id: 'dina',
        name: 'Dina Tan',
        room: '104',
        email: 'dina@example.test',
        rent: 300000,
      ),
    );
    await tester.pumpWidget(RentTrackApp(controller: controller));
    await tester.tap(find.text('Create bill'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<Tenant>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dina Tan · 104').last);
    await tester.pumpAndSettle();
    Finder input(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );
    await tester.ensureVisible(input('Electricity'));
    await tester.enterText(input('Electricity'), '450');
    await tester.ensureVisible(input('Water'));
    await tester.enterText(input('Water'), '150');
    await tester.ensureVisible(find.text('Review bill'));
    await tester.tap(find.text('Review bill'));
    await tester.pumpAndSettle();
    expect(find.text('₱3,600'), findsOneWidget);
    await tester.ensureVisible(find.text('Publish bill'));
    await tester.tap(find.text('Publish bill'));
    await tester.pumpAndSettle();
    expect(find.text('Bill details'), findsOneWidget);
    await tester.ensureVisible(find.text('Record payment'));
    await tester.tap(find.text('Record payment'));
    await tester.pumpAndSettle();
    await tester.enterText(input('Amount received'), '2000');
    await tester.ensureVisible(find.text('Save payment'));
    await tester.tap(find.text('Save payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(
      controller.bills.firstWhere((b) => b.tenantId == 'dina').balance,
      160000,
    );
    expect(
      controller.bills.firstWhere((b) => b.tenantId == 'dina').payments.length,
      1,
    );
    expect(find.text('Partial'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
  for (final width in [320.0, 390.0, 768.0]) {
    testWidgets('navigation and forms fit at $width px', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final controller = RentTrackController(
        LocalRentRepository(SharedPreferencesAsync()),
      );
      await controller.load();
      final original = FlutterError.onError!;
      FlutterError.onError = (details) {
        debugPrint(details.toString());
        original(details);
      };
      addTearDown(() {
        FlutterError.onError = original;
      });
      await tester.pumpWidget(RentTrackApp(controller: controller));
      await tester.tap(find.text('Open dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Your overview'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsNothing);
      expect(find.byTooltip('My account'), findsNothing);
      expect(tester.takeException(), isNull);
      for (final tab in ['Bills', 'Tenants', 'Alerts', 'Account', 'Home']) {
        await tester.tap(
          width >= 720 ? find.text(tab).last : find.byTooltip(tab),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text('Create bill'));
      await tester.pumpAndSettle();
      expect(find.text('Charges'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(
        width >= 720 ? find.text('Account').last : find.byTooltip('Account'),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Switch demo account'), 120);
      await tester.tap(find.text('Switch demo account'));
      await tester.pumpAndSettle();
      expect(find.text('Try the app'), findsOneWidget);
      expect(find.text('Your overview'), findsNothing);
      controller.dispose();
    });
  }
  testWidgets('large text stays usable on a phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final controller = RentTrackController(
      LocalRentRepository(SharedPreferencesAsync()),
    );
    await controller.load();
    controller.signIn('ana');
    final original = FlutterError.onError!;
    FlutterError.onError = (details) {
      debugPrint(details.toString());
      original(details);
    };
    addTearDown(() {
      FlutterError.onError = original;
    });
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(RentTrackApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Hi, Ana'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final history = find.text('Payment history');
    await tester.scrollUntilVisible(history, 140);
    await tester.pumpAndSettle();
    await tester.tap(history.hitTestable());
    await tester.pumpAndSettle();
    expect(history, findsOneWidget);
    final recorded = find.text('₱2,000');
    expect(recorded, findsOneWidget);
    expect(find.text('₱3,150'), findsNothing);
    await tester.tap(recorded);
    await tester.pumpAndSettle();
    expect(find.text('Bill breakdown'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bills'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    controller.dispose();
  });
}
