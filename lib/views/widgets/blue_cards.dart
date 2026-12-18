import 'package:flutter/material.dart';

import 'common_widgets.dart';

const deepBlue = Color(0xFF0D47A1);

class BalancePanel extends StatelessWidget {
  const BalancePanel({super.key, required this.child, this.dark = false});

  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ring = Colors.white.withValues(alpha: dark ? .12 : .43);
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: dark ? const Color(0x38FFFFFF) : Colors.white,
          ),
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [deepBlue, blue, Color(0xFF1976D2)]
                : const [Color(0xFFF0F9FF), paleBlue, Color(0xFFBBDEFB)],
          ),
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -58,
              bottom: -105,
              child: IgnorePointer(
                child: Container(
                  width: 214,
                  height: 214,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ring, width: 26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: dark ? .05 : .18),
                        spreadRadius: 15,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.all(20), child: child),
          ],
        ),
      ),
    );
  }
}

class BlueIconTile extends StatelessWidget {
  const BlueIconTile(
    this.icon, {
    super.key,
    this.size = 38,
    this.fill = paleBlue,
    this.foreground = blue,
  });

  final IconData icon;
  final double size;
  final Color fill, foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(size * .32),
    ),
    child: Icon(icon, size: size * .54, color: foreground),
  );
}

class BlueListTile extends StatelessWidget {
  const BlueListTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color = glassWhite,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            BlueIconTile(icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (subtitle case final text?) ...[
                    const SizedBox(height: 3),
                    Text(
                      text,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing case final label?) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: label,
                ),
              ),
            ] else if (onTap != null)
              const Icon(Icons.chevron_right_rounded, color: muted),
          ],
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );
}
