import 'package:flutter/material.dart';

import '../../core/helpers.dart';
import '../widgets/common_widgets.dart';

class DateButton extends StatelessWidget {
  final String label, value;
  final VoidCallback onTap;
  const DateButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.all(16),
      backgroundColor: Colors.white,
    ),
    child: Row(
      children: [
        const Icon(Icons.calendar_today_outlined, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const Icon(Icons.expand_more_rounded),
      ],
    ),
  );
}

class MonthPicker extends StatefulWidget {
  final DateTime selected;
  const MonthPicker({super.key, required this.selected});
  @override
  State<MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<MonthPicker> {
  late int year = widget.selected.year;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Billing month'),
    content: SizedBox(
      width: 300,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous year',
                  onPressed: year <= 2020
                      ? null
                      : () => setState(() {
                          year--;
                        }),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '$year',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next year',
                  onPressed: year >= 2099
                      ? null
                      : () => setState(() {
                          year++;
                        }),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 4,
              runSpacing: 6,
              children: List.generate(
                12,
                (i) => SizedBox(
                  width: 72,
                  child: TextButton(
                    onPressed: () =>
                        Navigator.pop(context, DateTime(year, i + 1)),
                    child: Text(months[i]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
    ],
  );
}
