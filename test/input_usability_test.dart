import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:appdev_finalproject/app.dart';
import 'package:appdev_finalproject/controllers/renttrack_controller.dart';
import 'package:appdev_finalproject/services/local_rent_repository.dart';
import 'package:appdev_finalproject/views/bills/payment_form_view.dart';
import 'package:appdev_finalproject/views/widgets/common_widgets.dart';

Future<RentTrackController> openPayment(WidgetTester tester) async {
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
  await tester.pumpWidget(RentTrackApp(controller: controller));
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PaymentForm(controller: controller, billId: 'bill-ana'),
        ),
      );
  await tester.pumpAndSettle();
  return controller;
}

void expectVisiblePeso(WidgetTester tester) {
  final peso = find.text('₱');
  expect(peso, findsOneWidget);
  expect(peso.hitTestable(), findsOneWidget);
  // A zero-opacity prefix can still occupy space: check its painted visibility.
  peso.evaluate().single.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is Opacity) expect(widget.opacity, greaterThan(0));
    if (widget is FadeTransition) expect(widget.opacity.value, greaterThan(0));
    return true;
  });
}

void main() {
  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('peso remains visible and outside $kind dismisses keyboard', (
      tester,
    ) async {
      final controller = await openPayment(tester);
      final field = find.byType(TextField);
      expectVisiblePeso(tester);
      final focus = tester
          .widget<EditableText>(find.byType(EditableText))
          .focusNode;
      expect(focus.hasFocus, isFalse);
      await tester.tap(field, kind: kind);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expectVisiblePeso(tester);
      await tester.enterText(field, '100');
      await tester.tap(find.text('Balance'), kind: kind);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.widget<TextField>(field).controller!.text, '100');
      expectVisiblePeso(tester);
      // Outside buttons must still perform their action while dismissing input.
      await tester.tap(field, kind: kind);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use full balance'), kind: kind);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(tester.widget<TextField>(field).controller!.text, '1600');
      await tester.tap(field, kind: kind);
      await tester.enterText(field, '');
      await tester.tap(find.text('Balance'), kind: kind);
      await tester.pumpAndSettle();
      expectVisiblePeso(tester);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
  }

  testWidgets('information notes keep left text centered vertically with icons', (
    tester,
  ) async {
    const note =
        'Partial payments are supported. The remaining balance updates after saving.';
    for (final width in [320.0, 390.0]) {
      for (final scale in [1.0, 1.5]) {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    InfoNote(text: note),
                    SizedBox(height: 12),
                    InfoNote(text: 'Check the due date.'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(find.text(note)).textAlign, TextAlign.start);
        final icon = find.byIcon(Icons.info_outline).first;
        expect(tester.getTopLeft(icon).dx, 20);
        expect(
          tester.getTopLeft(find.text(note)).dx,
          tester.getTopRight(icon).dx + 10,
        );
        expect(
          tester.getCenter(icon).dy,
          closeTo(tester.getCenter(find.text(note)).dy, .5),
        );
        expect(
          tester.widget<Text>(find.text('Check the due date.')).textAlign,
          TextAlign.start,
        );
        expect(
          tester.getTopLeft(find.text('Check the due date.')).dx,
          tester.getTopLeft(find.text(note)).dx,
        );
        expect(
          tester.getCenter(find.byIcon(Icons.info_outline).last).dy,
          closeTo(tester.getCenter(find.text('Check the due date.')).dy, .5),
        );
        expect(tester.takeException(), isNull);
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}
