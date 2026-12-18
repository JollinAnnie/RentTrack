import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/utility_meter.dart';
import '../widgets/common_widgets.dart';

class UtilityRatesPage extends StatefulWidget {
  const UtilityRatesPage({super.key, required this.controller});

  final RentTrackController controller;

  @override
  State<UtilityRatesPage> createState() => _UtilityRatesPageState();
}

class _UtilityRatesPageState extends State<UtilityRatesPage> {
  final form = GlobalKey<FormState>();
  late final fields = {
    for (final utility in Utility.values)
      utility: TextEditingController(
        text: widget.controller.utilityRates[utility] == null
            ? ''
            : amountInput(widget.controller.utilityRates[utility]!),
      ),
  };
  bool saving = false;

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.controller.saveUtilityRates({
        for (final entry in fields.entries)
          entry.key: parseMoney(entry.value.text)!,
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        showError(context, error);
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: 'Utility rates',
    children: [
      const InfoNote(text: 'These rates apply to new metered bills.'),
      const SizedBox(height: 20),
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final utility in Utility.values) ...[
              TextFormField(
                controller: fields[utility],
                enabled: !saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '${utility.label} rate',
                  prefixIcon: const PesoPrefix(),
                  suffixText: '/ ${utility.unit}',
                ),
                validator: (value) => Utility.validRate(parseMoney(value ?? ''))
                    ? null
                    : 'Enter a rate from ₱0.01 to ₱9,999.99.',
              ),
              const SizedBox(height: 16),
            ],
            FilledButton.icon(
              onPressed: saving ? null : save,
              icon: const Icon(Icons.check_rounded),
              label: Text(saving ? 'Saving…' : 'Save rates'),
            ),
          ],
        ),
      ),
    ],
  );
}
