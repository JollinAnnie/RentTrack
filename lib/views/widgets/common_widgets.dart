import 'package:flutter/material.dart';

import '../../core/helpers.dart';
import '../../models/bill.dart';

const blue = Color(0xFF1565C0);
const paleBlue = Color(0xFFE3F2FD);
const ink = Color(0xFF102A4B);
const muted = Color(0xFF4E6886);
const background = Color(0xFFF8FCFF);
const line = Color(0xFFDCEAF6);

const glassWhite = Color(0xD9FFFFFF);

class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    super.key,
    required this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.extendBody = false,
  });

  final PreferredSizeWidget appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final bool extendBody;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFAFDFF), Color(0xFFEDF7FF), Color(0xFFF6FBFF)],
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(1, -.82),
            radius: .85,
            colors: [Color(0xA9BBDEFB), Color(0x00BBDEFB)],
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-1, .90),
            radius: .8,
            colors: [Color(0x79BBDEFB), Color(0x00BBDEFB)],
          ),
        ),
      ),
      Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: body,
        bottomNavigationBar: bottomNavigationBar,
        extendBody: extendBody,
      ),
    ],
  );
}

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'RentTrack logo',
    image: true,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2685DC), Color(0xFF0D47A1)],
        ),
        borderRadius: BorderRadius.circular(size * .28),
      ),
      child: CustomPaint(painter: _LogoPainter()),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(14, 29)
        ..lineTo(32, 14)
        ..lineTo(50, 29)
        ..lineTo(50, 49)
        ..lineTo(14, 49)
        ..close(),
      paint,
    );
    for (final row in [(31.0, 40.0), (38.0, 36.0), (45.0, 32.0)]) {
      canvas.drawLine(Offset(24, row.$1), Offset(row.$2, row.$1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PageList extends StatelessWidget {
  final List<Widget> children;
  const PageList({super.key, required this.children});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
    children: children,
  );
}

class Heading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  const Heading(this.title, {super.key, this.subtitle, this.action});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.6,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: const TextStyle(color: muted)),
              ],
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xF5FFFFFF), Color(0xC1FFFFFF)],
      ),
      border: Border.all(color: Colors.white),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10255285),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

/// A persistent currency label, independent of a field's label/focus state.
class PesoPrefix extends StatelessWidget {
  const PesoPrefix({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 48,
    child: Center(
      child: Text('₱', style: TextStyle(color: muted, fontSize: 16)),
    ),
  );
}

class InfoNote extends StatelessWidget {
  final String text;
  final IconData icon;
  const InfoNote({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: muted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            textAlign: TextAlign.start,
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
              applyHeightToLastDescent: false,
            ),
            style: const TextStyle(color: muted, height: 1.5, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final Widget? action;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, size: 48, color: blue),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted),
        ),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

class StatusPill extends StatelessWidget {
  final Bill bill;
  const StatusPill(this.bill, {super.key});
  @override
  Widget build(BuildContext context) {
    final late = bill.overdue(DateTime.now());
    final color = bill.balance == 0
        ? const Color(0xFF15734C)
        : late
        ? const Color(0xFFB13535)
        : blue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        late ? 'Overdue' : bill.status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class BillTile extends StatelessWidget {
  final Bill bill;
  final bool landlord;
  final String? houseName;
  final VoidCallback onTap;
  const BillTile({
    super.key,
    required this.bill,
    required this.landlord,
    this.houseName,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: glassWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 46,
                decoration: BoxDecoration(
                  color: paleBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.receipt_long_outlined, color: blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      landlord ? bill.tenantName : monthLabel(bill.month),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      landlord
                          ? [
                              ?houseName,
                              'Room ${bill.room}',
                              monthLabel(bill.month),
                            ].join(' · ')
                          : 'Due ${dateLabel(bill.due)}',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          money(bill.balance),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        StatusPill(bill),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
    ),
  );
}

class ValueRow extends StatelessWidget {
  final String label, value;
  final bool bold;
  final Widget? leading;
  const ValueRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.leading,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: leading == null
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (leading case final icon?) ...[icon, const SizedBox(width: 10)],
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? ink : muted,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

void showError(BuildContext context, Object error) {
  final message = error is StateError
      ? error.message.toString()
      : 'Could not save. Please try again.';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

void openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

class FormPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const FormPage({super.key, required this.title, required this.children});
  @override
  Widget build(BuildContext context) => GlassScaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: PageList(children: children),
        ),
      ),
    ),
  );
}
