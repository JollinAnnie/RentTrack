import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const firebaseMode = String.fromEnvironment('RENTTRACK_MODE');
const firebaseEmulatorHost = String.fromEnvironment('RENTTRACK_EMULATOR_HOST');
const useFirebaseEmulator = firebaseMode == 'emulator';
bool get androidFirebase =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get useFirebase =>
    firebaseMode.isEmpty ? androidFirebase : firebaseMode != 'demo';

FirebaseOptions? firebaseOptions() {
  if (useFirebaseEmulator) {
    return const FirebaseOptions(
      apiKey: 'demo-key',
      appId: '1:100000000001:web:72656e74747261636b',
      messagingSenderId: '100000000001',
      projectId: 'demo-renttrack',
      authDomain: 'demo-renttrack.firebaseapp.com',
    );
  }
  if (androidFirebase) {
    return null; // The native app reads google-services.json.
  }
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  if (firebaseMode != 'firebase' ||
      [projectId, apiKey, appId, senderId].any((value) => value.isEmpty)) {
    throw StateError('Add the Firebase web settings from the setup guide.');
  }
  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
    authDomain: authDomain.isEmpty ? '$projectId.firebaseapp.com' : authDomain,
  );
}
