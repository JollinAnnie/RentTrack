import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app.dart';
import '../../config/firebase_config.dart';
import '../../controllers/renttrack_controller.dart';
import '../../models/rent_data.dart';
import '../../services/firestore_rent_repository.dart';
import '../../services/firestore_room_issue_repository.dart';
import '../../services/google_sign_in_service.dart';
import '../widgets/common_widgets.dart';
import 'entry_page.dart';

typedef CloudServices = ({
  FirebaseAuth auth,
  FirebaseFirestore database,
  GoogleSignInService google,
});

class CloudBootstrap extends StatefulWidget {
  const CloudBootstrap({super.key});

  @override
  State<CloudBootstrap> createState() => _CloudBootstrapState();
}

class _CloudBootstrapState extends State<CloudBootstrap> {
  late Future<CloudServices> startup = initialize();

  Future<CloudServices> initialize() async {
    final app = await Firebase.initializeApp(
      name: useFirebaseEmulator ? 'renttrack-emulator' : null,
      options: firebaseOptions(),
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    final database = FirebaseFirestore.instanceFor(app: app);
    database.settings = const Settings(persistenceEnabled: false);
    if (useFirebaseEmulator) {
      final host = firebaseEmulatorHost.isNotEmpty
          ? firebaseEmulatorHost
          : androidFirebase
          ? '10.0.2.2'
          : '127.0.0.1';
      await auth.useAuthEmulator(host, 9099, automaticHostMapping: false);
      database.useFirestoreEmulator(host, 8080, automaticHostMapping: false);
    }
    return (auth: auth, database: database, google: GoogleSignInService(auth));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<CloudServices>(
    future: startup,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return RentTrackApp(
          homeOverride: EntryPage(
            children: [
              const Heading('Firebase setup'),
              InfoNote(text: cloudError(snapshot.error!)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => setState(() => startup = initialize()),
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }
      if (snapshot.data case final CloudServices services) {
        return StreamBuilder<User?>(
          stream: services.auth.userChanges(),
          builder: (context, authState) {
            if (authState.hasError) {
              return RentTrackApp(
                homeOverride: EntryPage(
                  children: [
                    const Heading('Sign-in unavailable'),
                    InfoNote(text: cloudError(authState.error!)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: services.google.signOut,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              );
            }
            if (authState.connectionState == ConnectionState.waiting &&
                !authState.hasData) {
              return const RentTrackApp(homeOverride: CloudLoading());
            }
            final user = authState.data;
            if (user == null) {
              return RentTrackApp(
                homeOverride: LoginPage(
                  auth: services.auth,
                  signInWithGoogle: services.google.isAvailable
                      ? services.google.signIn
                      : null,
                ),
              );
            }
            if (!user.emailVerified) {
              return RentTrackApp(
                homeOverride: VerifyEmailPage(
                  auth: services.auth,
                  user: user,
                  signOut: services.google.signOut,
                ),
              );
            }
            return CloudWorkspace(
              key: ValueKey(user.uid),
              services: services,
              user: user,
            );
          },
        );
      }
      return const RentTrackApp(homeOverride: CloudLoading());
    },
  );
}

String cloudError(Object error) {
  if (error is StateError) return error.message.toString();
  if (error is FirebaseException) {
    return switch (error.code) {
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'user-not-found' ||
      'wrong-password' => 'Check your email and password.',
      'invalid-email' => 'Enter a valid email address.',
      'weak-password' => 'Choose a stronger password.',
      'email-already-in-use' =>
        'This email already has an account. Sign in or reset the password.',
      'operation-not-allowed' || 'configuration-not-found' =>
        'Enable email and password sign-in in Firebase Authentication.',
      'network-request-failed' || 'unavailable' =>
        'Firebase is unreachable. Check your connection and try again.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'permission-denied' => 'Cloud access was denied. Check the house code and ask your landlord to link your email.',
      _ => 'Firebase could not complete this request (${error.code}).',
    };
  }
  return 'Something went wrong. Please try again.';
}

class CloudLoading extends StatelessWidget {
  const CloudLoading({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

enum _LoginAction { email, google, reset }

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.auth, this.signInWithGoogle});
  final FirebaseAuth auth;
  final Future<void> Function()? signInWithGoogle;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool creating = false;
  bool hidePassword = true;
  _LoginAction? pending;
  String? message;
  String? credentialError;
  bool get busy => pending != null;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> run(_LoginAction method, Future<void> Function() action) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      pending = method;
      message = null;
      credentialError = null;
    });
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final incorrectCredentials =
          method == _LoginAction.email &&
          !creating &&
          error is FirebaseAuthException &&
          const {
            'invalid-credential',
            'invalid-email',
            'invalid-login-credentials',
            'user-not-found',
            'wrong-password',
          }.contains(error.code);
      setState(() {
        if (incorrectCredentials) {
          credentialError = cloudError(error);
        } else {
          message = cloudError(error);
        }
      });
    } finally {
      if (mounted) setState(() => pending = null);
    }
  }

  String get address => email.text.trim().toLowerCase();
  bool get validEmail =>
      RegExp(r'^[^\s@/]+@[^\s@/]+\.[^\s@/]+$').hasMatch(address);

  void clearCredentialError(String _) {
    if (credentialError != null) setState(() => credentialError = null);
  }

  Future<void> submit() async {
    if (busy) return;
    if (creating && !form.currentState!.validate()) return;
    if (!creating && (!validEmail || password.text.isEmpty)) {
      setState(() {
        message = null;
        credentialError = !validEmail
            ? 'Enter a valid email.'
            : 'Enter your password.';
      });
      return;
    }
    await run(_LoginAction.email, () async {
      if (creating) {
        final result = await widget.auth.createUserWithEmailAndPassword(
          email: address,
          password: password.text,
        );
        await result.user!.sendEmailVerification();
      } else {
        await widget.auth.signInWithEmailAndPassword(
          email: address,
          password: password.text,
        );
      }
    });
  }

  Future<void> resetPassword() async {
    if (!validEmail) {
      setState(() {
        credentialError = null;
        message = 'Enter your sign-in email first.';
      });
      return;
    }
    await run(_LoginAction.reset, () async {
      try {
        await widget.auth.sendPasswordResetEmail(email: address);
      } on FirebaseAuthException catch (error) {
        if (error.code != 'user-not-found') rethrow;
      }
      if (mounted) {
        setState(
          () => message =
              'If that account exists, a reset link will arrive by email.',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => EntryPage(
    children: [
      Heading(
        creating ? 'Create account' : 'Sign in',
        subtitle: creating ? null : 'Manage your rent, bills, and payments.',
      ),
      if (widget.signInWithGoogle case final google?) ...[
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF1F1F1F),
            side: const BorderSide(color: Color(0xFF747775)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          onPressed: busy ? null : () => run(_LoginAction.google, google),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (pending == _LoginAction.google)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Image.asset(
                  'assets/auth/google-g.png',
                  width: 18,
                  height: 18,
                  excludeFromSemantics: true,
                ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  pending == _LoginAction.google
                      ? 'Connecting…'
                      : 'Continue with Google',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(child: Divider()),
              Flexible(
                flex: 6,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'or use email',
                    style: TextStyle(color: muted),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              Expanded(child: Divider()),
            ],
          ),
        ),
      ],
      if (message != null) ...[
        Semantics(liveRegion: true, child: InfoNote(text: message!)),
        const SizedBox(height: 14),
      ],
      AutofillGroup(
        child: Form(
          key: form,
          child: Column(
            children: [
              TextFormField(
                controller: email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: creating
                    ? (_) => validEmail ? null : 'Enter a valid email.'
                    : null,
                onChanged: clearCredentialError,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: password,
                enabled: !busy,
                obscureText: hidePassword,
                autofillHints: [
                  creating ? AutofillHints.newPassword : AutofillHints.password,
                ],
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: hidePassword ? 'Show password' : 'Hide password',
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: busy
                        ? null
                        : () => setState(() => hidePassword = !hidePassword),
                  ),
                ),
                validator: creating
                    ? (value) => (value?.length ?? 0) < 6
                          ? 'Use at least 6 characters.'
                          : null
                    : null,
                onChanged: clearCredentialError,
                onFieldSubmitted: (_) => submit(),
              ),
              if (credentialError case final warning?)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        warning,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      if (!creating)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: busy ? null : resetPassword,
            child: Text(
              pending == _LoginAction.reset ? 'Sending…' : 'Forgot password?',
            ),
          ),
        )
      else
        const SizedBox(height: 16),
      FilledButton(
        onPressed: busy ? null : submit,
        child: Text(
          pending == _LoginAction.email
              ? 'Please wait…'
              : creating
              ? 'Create account'
              : 'Sign in',
        ),
      ),
      const SizedBox(height: 4),
      TextButton(
        onPressed: busy
            ? null
            : () => setState(() {
                creating = !creating;
                message = null;
                credentialError = null;
              }),
        child: Text(
          creating ? 'Already have an account? Sign in' : 'Create an account',
          textAlign: TextAlign.center,
        ),
      ),
    ],
  );
}

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({
    super.key,
    required this.auth,
    required this.user,
    required this.signOut,
  });
  final FirebaseAuth auth;
  final User user;
  final Future<void> Function() signOut;
  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  bool busy = false;
  String? message;

  Future<void> verify({required bool resend}) async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (resend) {
        await widget.user.sendEmailVerification();
        if (mounted) setState(() => message = 'Verification link sent.');
      } else {
        await widget.user.reload();
        if (widget.auth.currentUser?.emailVerified == true) {
          await widget.auth.currentUser!.getIdToken(true);
        } else if (mounted) {
          setState(
            () => message =
                'Open the verification link in your email, then try again.',
          );
        }
      }
    } catch (error) {
      if (mounted) setState(() => message = cloudError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => EntryPage(
    children: [
      Heading('Verify your email', subtitle: widget.user.email),
      InfoNote(
        text: message ?? 'Open the verification link sent to your email.',
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: busy ? null : () => verify(resend: false),
        child: const Text('I verified my email'),
      ),
      TextButton(
        onPressed: busy ? null : () => verify(resend: true),
        child: const Text('Resend email'),
      ),
      TextButton(
        onPressed: busy ? null : widget.signOut,
        child: const Text('Sign out'),
      ),
    ],
  );
}

class CloudWorkspace extends StatefulWidget {
  const CloudWorkspace({super.key, required this.services, required this.user});
  final CloudServices services;
  final User user;
  @override
  State<CloudWorkspace> createState() => _CloudWorkspaceState();
}

class _CloudWorkspaceState extends State<CloudWorkspace> {
  final house = TextEditingController();
  RentTrackController? ledger;
  StreamSubscription<RentData?>? boarderUpdates;
  bool landlord = true;
  bool busy = false;
  String? message;

  @override
  void dispose() {
    unawaited(boarderUpdates?.cancel());
    ledger?.dispose();
    house.dispose();
    super.dispose();
  }

  Future<void> openWorkspace() async {
    if (busy) return;
    final owner = landlord ? widget.user.uid : house.text.trim();
    if (owner.isEmpty ||
        owner.contains('/') ||
        owner.length > 128 ||
        owner == '.' ||
        owner == '..') {
      setState(
        () => message = 'Enter the boarding house code from your landlord.',
      );
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    final email = widget.user.email!.trim().toLowerCase();
    final repository = FirestoreRentRepository(
      widget.services.database,
      owner,
      boarderEmail: landlord ? null : email,
    );
    final controller = RentTrackController(
      repository,
      roomIssueRepository: FirestoreRoomIssueRepository(
        repository.house,
        widget.user.uid,
      ),
    );
    try {
      await widget.user.getIdToken(true);
      await controller.load();
      controller.signIn(
        landlord ? 'landlord' : controller.demoAccounts.single.id,
      );
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() => ledger = controller);
      if (!landlord) {
        boarderUpdates = repository.watchBoarder().listen((data) {
          if (!mounted || !identical(ledger, controller)) return;
          if (data == null) {
            leaveBoarder(
              'Your landlord removed access to this boarding house.',
            );
          } else {
            try {
              controller.applyBoarderSnapshot(data);
            } catch (error) {
              leaveBoarder(cloudError(error));
            }
          }
        }, onError: (Object error) => leaveBoarder(cloudError(error)));
      }
    } catch (error) {
      controller.dispose();
      if (mounted) setState(() => message = cloudError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void leaveBoarder(String reason) {
    if (!mounted) return;
    unawaited(boarderUpdates?.cancel());
    boarderUpdates = null;
    final previous = ledger;
    setState(() {
      ledger = null;
      message = reason;
    });
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ledger case final RentTrackController controller) {
      return RentTrackApp(
        key: ObjectKey(controller),
        controller: controller,
        cloudEmail: widget.user.email,
        houseCode: landlord ? widget.user.uid : null,
        cloudSignOut: widget.services.google.signOut,
      );
    }
    return RentTrackApp(
      homeOverride: EntryPage(
        children: [
          Heading('Open RentTrack', subtitle: widget.user.email),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Landlord')),
              ButtonSegment(value: false, label: Text('Boarder')),
            ],
            selected: {landlord},
            onSelectionChanged: busy
                ? null
                : (values) => setState(() {
                    landlord = values.single;
                    message = null;
                  }),
          ),
          if (!landlord) ...[
            const SizedBox(height: 18),
            TextField(
              controller: house,
              decoration: const InputDecoration(
                labelText: 'Boarding house code',
              ),
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 16),
            InfoNote(text: message!),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: busy ? null : openWorkspace,
            child: Text(busy ? 'Opening…' : 'Open dashboard'),
          ),
          TextButton(
            onPressed: busy ? null : widget.services.google.signOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
