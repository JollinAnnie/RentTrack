import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/firebase_config.dart';

class GoogleSignInService {
  GoogleSignInService(this.auth);

  final FirebaseAuth auth;
  Future<void>? _initialization;

  bool get isAvailable => kIsWeb || (androidFirebase && !useFirebaseEmulator);

  Future<void> signIn() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        await auth.signInWithPopup(provider);
        return;
      }

      final google = GoogleSignIn.instance;
      await (_initialization ??= google.initialize());
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError('Google did not finish signing you in. Try again.');
      }
      await auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on GoogleSignInException catch (error) {
      // Closing the account chooser is a normal way to return to the form.
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
          return;
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          throw StateError(
            'Google sign-in needs setup on this device. You can still sign in with email.',
          );
        default:
          throw StateError('Google sign-in could not finish. Try again.');
      }
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          return;
        case 'popup-blocked':
          throw StateError('Allow pop-ups for RentTrack and try again.');
        case 'operation-not-allowed':
        case 'configuration-not-found':
        case 'unauthorized-domain':
        case 'auth-domain-config-required':
          throw StateError(
            'Google sign-in needs setup here. You can still sign in with email.',
          );
        case 'account-exists-with-different-credential':
          throw StateError(
            'Use your original sign-in method for this email address.',
          );
        case 'invalid-credential':
          throw StateError(
            'Google could not verify your sign-in. Try again or use email.',
          );
        default:
          rethrow;
      }
    }
  }

  Future<void> signOut() async {
    try {
      // Clear the native account chooser session as well as the Firebase session.
      if (_initialization case final Future<void> initialization) {
        await initialization;
        await GoogleSignIn.instance.signOut();
      }
    } on Exception catch (error) {
      debugPrint(
        'Could not clear the Google sign-in session: ${error.runtimeType}',
      );
    } finally {
      await auth.signOut();
    }
  }
}
