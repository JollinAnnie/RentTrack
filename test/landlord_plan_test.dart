import 'package:appdev_finalproject/app.dart';
import 'package:appdev_finalproject/controllers/renttrack_controller.dart';
import 'package:appdev_finalproject/models/landlord_plan.dart';
import 'package:appdev_finalproject/models/payment.dart';
import 'package:appdev_finalproject/services/local_rent_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('landlord can simulate Pro and see reports from Account', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final repository = LocalRentRepository(SharedPreferencesAsync());
    final controller = RentTrackController(repository);
    addTearDown(controller.dispose);
    await controller.load();
    controller.signIn('landlord');

    await tester.pumpWidget(RentTrackApp(controller: controller));
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Landlord plan'));
    await tester.pumpAndSettle();
    expect(find.text('₱149 / month'), findsOneWidget);
    expect(find.text('Monthly report'), findsNothing);

    await tester.tap(find.text('Simulate upgrade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.hasPro, isFalse);
    await tester.tap(find.text('Simulate upgrade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activate demo Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly report'), findsOneWidget);
    expect(find.text('₱10,850'), findsOneWidget);
    expect(find.text('₱5,700'), findsOneWidget);
    // The upgrade itself creates no payment and the report follows bill payments.
    expect(controller.bill('bill-ana').paid, 200000);
    await controller.recordPayment(
      'bill-ana',
      Payment('new-p', 10000, DateTime.now()),
    );
    await tester.pumpAndSettle();
    expect(find.text('₱5,600'), findsOneWidget);

    final reopened = RentTrackController(repository);
    addTearDown(reopened.dispose);
    await reopened.load();
    reopened.signIn('ana');
    expect(reopened.hasPro, isFalse);
    expect(() => reopened.monthlyReport(DateTime.now()), throwsStateError);
    await expectLater(
      reopened.selectDemoPlan(LandlordPlan.pro),
      throwsStateError,
    );
    reopened.signIn('landlord');
    expect(reopened.hasPro, isTrue);

    await tester.scrollUntilVisible(
      find.text('Reset to Basic').hitTestable(),
      120,
    );
    await tester.tap(find.text('Reset to Basic'));
    await tester.pumpAndSettle();
    expect(controller.hasPro, isFalse);
    await tester.scrollUntilVisible(find.text('Simulate upgrade'), -120);
    expect(find.text('Monthly report'), findsNothing);
    expect((await repository.load())!.landlordPlan, LandlordPlan.basic);
    expect(controller.bill('bill-ana').paid, 210000);
    expect(tester.takeException(), isNull);
  });
}
