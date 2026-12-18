import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controllers/renttrack_controller.dart';
import 'views/widgets/common_widgets.dart';
import 'views/auth/welcome_view.dart';
import 'views/home/home_shell.dart';

class RentTrackApp extends StatelessWidget {
  final RentTrackController? controller;
  final Widget? homeOverride;
  final String? cloudEmail;
  final String? houseCode;
  final Future<void> Function()? cloudSignOut;
  final bool ready;
  final String? error;
  final VoidCallback? retry;
  const RentTrackApp({
    super.key,
    this.controller,
    this.homeOverride,
    this.cloudEmail,
    this.houseCode,
    this.cloudSignOut,
    this.ready = true,
    this.error,
    this.retry,
  }) : assert(controller != null || homeOverride != null);
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RentTrack',
    debugShowCheckedModeBanner: false,
    builder: (context, child) => Actions(
      actions: <Type, Action<Intent>>{
        EditableTextTapOutsideIntent:
            CallbackAction<EditableTextTapOutsideIntent>(
              onInvoke: (intent) {
                intent.focusNode.unfocus();
                return null;
              },
            ),
      },
      child: child!,
    ),
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        brightness: Brightness.light,
        primary: blue,
        surface: Colors.white,
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        foregroundColor: ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glassWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Color(0xffdceaff),
      ),
      dividerTheme: const DividerThemeData(color: line),
    ),
    home: homeOverride ?? buildHome(),
  );

  Widget buildHome() {
    final controller = this.controller!;
    return !ready
        ? Scaffold(
            body: Center(
              child: error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(error!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: retry,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
            ),
          )
        : AnimatedBuilder(
            animation: controller,
            builder: (context, _) => controller.signedIn
                ? HomeShell(
                    key: ValueKey(controller.viewer),
                    controller: controller,
                    cloudEmail: cloudEmail,
                    houseCode: houseCode,
                    cloudSignOut: cloudSignOut,
                  )
                : Welcome(controller: controller),
          );
  }
}
