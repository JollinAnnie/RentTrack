import 'dart:async';

import 'package:appdev_finalproject/app.dart';
import 'package:appdev_finalproject/views/auth/cloud_bootstrap_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAuth extends Fake implements FirebaseAuth {
  String? submittedEmail;
  String? submittedPassword;
  String? credentialError;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    submittedEmail = email;
    submittedPassword = password;
    if (credentialError case final code?) {
      throw FirebaseAuthException(code: code);
    }
    return _TestCredential();
  }
}

class _TestCredential extends Fake implements UserCredential {}

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

void main() {
  testWidgets('email sign-in warnings appear in red below the password', (
    tester,
  ) async {
    final auth = _TestAuth()..credentialError = 'invalid-credential';
    await tester.pumpWidget(RentTrackApp(homeOverride: LoginPage(auth: auth)));
    final email = _field('Email');
    final password = _field('Password');
    final signIn = find.widgetWithText(FilledButton, 'Sign in');

    Future<void> submit() async {
      await tester.ensureVisible(signIn);
      await tester.tap(signIn);
      await tester.pumpAndSettle();
    }

    void expectWarning(String text) {
      final warning = find.text(text);
      expect(warning, findsOneWidget);
      expect(
        tester.getTopLeft(warning).dy,
        greaterThan(tester.getBottomLeft(password).dy),
      );
      expect(
        tester.widget<Text>(warning).style?.color,
        Theme.of(tester.element(warning)).colorScheme.error,
      );
    }

    await tester.enterText(email, 'wrong-email');
    await tester.enterText(password, 'wrong-password');
    await submit();
    expectWarning('Enter a valid email.');
    expect(auth.submittedEmail, isNull);

    await tester.enterText(email, 'house@example.test');
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email.'), findsNothing);
    await submit();
    expectWarning('Check your email and password.');
    expect(auth.submittedEmail, 'house@example.test');

    await tester.enterText(password, 'new-password');
    await tester.pumpAndSettle();
    expect(find.text('Check your email and password.'), findsNothing);
  });

  testWidgets(
    'Google starts without email fields and prevents repeat requests',
    (tester) async {
      final result = Completer<void>();
      final auth = _TestAuth();
      var googleAttempts = 0;
      await tester.pumpWidget(
        RentTrackApp(
          homeOverride: LoginPage(
            auth: auth,
            signInWithGoogle: () {
              googleAttempts++;
              return result.future;
            },
          ),
        ),
      );

      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(googleAttempts, 1);
      expect(find.text('Connecting…'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(find.text('Enter a valid email.'), findsNothing);
      expect(auth.submittedEmail, isNull);

      result.completeError(
        StateError('Google sign-in could not finish. Try again.'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Google sign-in could not finish. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.enterText(_field('Email'), ' HOUSE@example.test ');
      await tester.enterText(_field('Password'), 'sample-password');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(auth.submittedEmail, 'house@example.test');
      expect(auth.submittedPassword, 'sample-password');
    },
  );

  testWidgets('sign-in actions fit on a small phone with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      RentTrackApp(
        homeOverride: LoginPage(
          auth: _TestAuth(),
          signInWithGoogle: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google').hitTestable(), findsOneWidget);
    final create = find.text('Create an account');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
