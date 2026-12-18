import 'package:flutter/material.dart';

import '../widgets/common_widgets.dart';

class EntryPage extends StatelessWidget {
  const EntryPage({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF0F6FF), Color(0xFFFFFFFF), Color(0xFFEEF5FF)],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(.92, -.88),
              radius: .82,
              colors: [Color(0x666FA9F4), Color(0x24A8CEFF), Color(0x00A8CEFF)],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-.95, .86),
              radius: .84,
              colors: [Color(0x5978AAEF), Color(0x22A8CEFF), Color(0x00A8CEFF)],
            ),
          ),
        ),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 432),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xBDFFFFFF),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xF2FFFFFF)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F365A8F),
                        blurRadius: 36,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            ExcludeSemantics(child: Logo(size: 42)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'RentTrack',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.4,
                                  color: ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
