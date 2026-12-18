import 'package:flutter/material.dart';

import '../../core/helpers.dart';
import '../../models/bill.dart';
import '../../models/utility_meter.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';

Iterable<Widget> billChargeRows(Bill bill, {bool decorated = false}) sync* {
  final metered = bill.meterCharges.map(
    (utility, charge) =>
        MapEntry(utility.label, (unit: utility.unit, charge: charge)),
  );
  for (final entry in bill.charges.entries) {
    final meter = metered[entry.key];
    final shared = entry.key == Utility.water.label ? bill.sharedWater : null;
    if (entry.value > 0 || meter != null || shared != null) {
      yield ValueRow(
        shared != null ? 'Shared water' : entry.key,
        money(entry.value),
        leading: decorated
            ? BlueIconTile(_chargeIcon(entry.key), size: 34)
            : null,
      );
    }
    if (shared != null) {
      yield Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          '${MeterReadings.format(shared.meter.readings.usage)} m³ × '
          '${money(shared.meter.rate)} per m³\n'
          '${money(shared.meter.amount)} split among ${shared.boarderCount} '
          '${shared.boarderCount == 1 ? 'boarder' : 'boarders'}',
          style: const TextStyle(color: muted, fontSize: 12),
        ),
      );
      yield const SizedBox(height: 6);
    }
    if (meter != null) {
      final readings = meter.charge.readings;
      yield Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          '${MeterReadings.format(readings.usage)} ${meter.unit} × '
          '${money(meter.charge.rate)} per ${meter.unit}\n'
          'Meter: ${MeterReadings.format(readings.previous)} → '
          '${MeterReadings.format(readings.current)} ${meter.unit}',
          style: const TextStyle(color: muted, fontSize: 12),
        ),
      );
      yield const SizedBox(height: 6);
    }
    if (decorated && (entry.value > 0 || meter != null || shared != null)) {
      yield const Divider(height: 1);
    }
  }
}

IconData _chargeIcon(String label) => switch (label) {
  'Rent' => Icons.home_outlined,
  'Electricity' => Icons.bolt_rounded,
  'Water' => Icons.water_drop_outlined,
  'Internet' => Icons.wifi_rounded,
  _ => Icons.receipt_long_outlined,
};
