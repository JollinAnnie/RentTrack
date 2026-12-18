import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/shared_water.dart';
import '../../models/utility_meter.dart';
import '../widgets/common_widgets.dart';

class SharedWaterPage extends StatefulWidget {
  const SharedWaterPage({
    super.key,
    required this.controller,
    required this.month,
    this.houseId = 'main',
  });

  final RentTrackController controller;
  final DateTime month;
  final String houseId;

  @override
  State<SharedWaterPage> createState() => _SharedWaterPageState();
}

class _SharedWaterPageState extends State<SharedWaterPage> {
  final form = GlobalKey<FormState>();
  RentTrackController get controller => widget.controller;
  SharedWaterMonth? get saved =>
      controller.sharedWaterMonth(widget.month, houseId: widget.houseId);
  late final previous = TextEditingController(
    text: formatReading(
      saved?.meter.readings.previous ??
          controller
              .sharedWaterMonth(
                DateTime(widget.month.year, widget.month.month - 1),
                houseId: widget.houseId,
              )
              ?.meter
              .readings
              .current,
    ),
  );
  late final current = TextEditingController(
    text: formatReading(saved?.meter.readings.current),
  );
  late final boarders = controller.availableWaterBoarders(
    widget.month,
    houseId: widget.houseId,
  );
  late final selected = {
    for (final tenant in boarders)
      if (saved?.shares.containsKey(tenant.id) ?? true) tenant.id,
  };
  bool saving = false;

  static String formatReading(int? value) =>
      value == null ? '' : MeterReadings.format(value);

  @override
  void dispose() {
    previous.dispose();
    current.dispose();
    super.dispose();
  }

  MeterReadings? get validReadings {
    final from = MeterReadings.parse(previous.text);
    final to = MeterReadings.parse(current.text);
    if (from == null || to == null || to < from) return null;
    return MeterReadings(previous: from, current: to);
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await controller.saveSharedWater(
        month: widget.month,
        readings: validReadings!,
        boarderIds: selected,
        houseId: widget.houseId,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        showError(context, error);
        setState(() => saving = false);
      }
    }
  }

  Widget totals(SharedWaterMonth water) {
    final values = water.shares.values.toList()..sort();
    final minimum = money(values.first);
    final maximum = money(values.last);
    final share = minimum == maximum ? minimum : '$minimum–$maximum';
    return Panel(
      child: Column(
        children: [
          ValueRow(
            'Usage',
            '${MeterReadings.format(water.meter.readings.usage)} m³',
          ),
          ValueRow('Rate per m³', money(water.meter.rate)),
          ValueRow('Total water charge', money(water.meter.amount), bold: true),
          ValueRow('Boarders included', '${values.length}'),
          ValueRow('Share per boarder', share),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rate = controller.utilityRates[Utility.water];
    final locked = controller.sharedWaterLocked(
      widget.month,
      houseId: widget.houseId,
    );
    final readings = validReadings;
    final estimate = readings != null && rate != null && selected.isNotEmpty
        ? SharedWaterMonth.split(
            MeterCharge(readings: readings, rate: rate),
            selected,
          )
        : null;
    const numberInput = TextInputType.numberWithOptions(decimal: true);
    const invalidReading = 'Enter a reading with up to 3 decimal places.';
    return FormPage(
      title: 'Shared water meter',
      children: [
        Heading(
          monthLabel(widget.month),
          subtitle: controller.houseName(widget.houseId),
        ),
        if (locked && saved != null) ...[
          totals(saved!),
          const SizedBox(height: 12),
          const InfoNote(text: 'This split is locked because a bill uses it.'),
        ] else if (rate == null)
          const InfoNote(text: 'Set the water rate to calculate a split.')
        else if (boarders.isEmpty)
          const InfoNote(
            text: 'No active boarders without a bill for this month.',
          )
        else ...[
          InfoNote(
            text:
                'Enter the house meter readings in m³. Rate: ${money(rate)} per m³.',
          ),
          const SizedBox(height: 16),
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: previous,
                  keyboardType: numberInput,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Previous water reading',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) => MeterReadings.parse(value ?? '') == null
                      ? invalidReading
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: current,
                  keyboardType: numberInput,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Current water reading',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final to = MeterReadings.parse(value ?? '');
                    final from = MeterReadings.parse(previous.text);
                    if (to == null) return invalidReading;
                    if (from != null && to < from) {
                      return 'Must be at least the previous reading.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Split equally among',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                for (final tenant in boarders)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${tenant.name} · Room ${tenant.room}'),
                    value: selected.contains(tenant.id),
                    onChanged: saving
                        ? null
                        : (include) => setState(() {
                            if (include == true) {
                              selected.add(tenant.id);
                            } else {
                              selected.remove(tenant.id);
                            }
                          }),
                  ),
                if (estimate != null) ...[
                  const SizedBox(height: 12),
                  totals(estimate),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: saving || selected.isEmpty ? null : save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(saving ? 'Saving…' : 'Save water split'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
