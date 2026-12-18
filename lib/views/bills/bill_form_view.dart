import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/tenant.dart';
import '../../models/utility_meter.dart';
import '../account/utility_rates_view.dart';
import '../widgets/common_widgets.dart';
import 'bill_review_view.dart';
import 'shared_water_view.dart';
import '../tenants/tenant_form_view.dart';
import '../tenants/boarding_houses_view.dart';
import '../widgets/date_fields.dart';
import '../widgets/form_validators.dart';

class BillForm extends StatefulWidget {
  final RentTrackController controller;
  const BillForm({super.key, required this.controller});
  @override
  State<BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<BillForm> {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{
    for (final s in ['Rent', 'Electricity', 'Water', 'Internet', 'Other'])
      s: TextEditingController(text: '0'),
  };
  final previousElectricity = TextEditingController();
  final currentElectricity = TextEditingController();
  bool useMeters = true;
  late String houseId = widget.controller.boardingHouses.first.id;
  bool get metered => useMeters && widget.controller.hasUtilityRates;
  bool automaticCharge(String label) =>
      (metered && label == Utility.electricity.label) ||
      (label == Utility.water.label &&
          widget.controller
                  .sharedWaterMonth(month, houseId: houseId)
                  ?.shareFor(tenant?.id) !=
              null);

  Tenant? tenant;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime due = day(DateTime.now()).add(const Duration(days: 7));
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    previousElectricity.dispose();
    currentElectricity.dispose();
    super.dispose();
  }

  Future<void> chooseMonth() async {
    final result = await showDialog<DateTime>(
      context: context,
      builder: (_) => MonthPicker(selected: month),
    );
    if (result != null && result != month && mounted) {
      setState(() {
        month = result;
        loadPreviousReadings();
      });
    }
  }

  void loadPreviousReadings() {
    final selected = tenant;
    final last = selected == null
        ? null
        : widget.controller
              .previousMonthElectricity(selected, month)
              ?.readings
              .current;
    previousElectricity.text = last == null ? '' : MeterReadings.format(last);
    currentElectricity.clear();
  }

  Future<void> openRates() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => UtilityRatesPage(controller: widget.controller),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> openSharedWater() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SharedWaterPage(
          controller: widget.controller,
          month: month,
          houseId: houseId,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> chooseDue() async {
    final result = await showDatePicker(
      context: context,
      initialDate: due,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (result != null && mounted) {
      setState(() {
        due = result;
      });
    }
  }

  void review() {
    if (!form.currentState!.validate()) return;
    final charges = {
      for (final entry in fields.entries)
        entry.key: automaticCharge(entry.key)
            ? 0
            : parseMoney(entry.value.text)!,
    };
    try {
      final draft = widget.controller.createBillDraft(
        tenantId: tenant!.id,
        month: month,
        due: due,
        charges: charges,
        electricityReadings: metered
            ? MeterReadings(
                previous: MeterReadings.parse(previousElectricity.text)!,
                current: MeterReadings.parse(currentElectricity.text)!,
              )
            : null,
      );
      openPage(
        context,
        BillReview(controller: widget.controller, draft: draft),
      );
    } catch (e) {
      showError(context, e);
    }
  }

  Widget electricityMeter() {
    const utility = Utility.electricity;
    final rate = widget.controller.utilityRates[utility]!;
    final previous = MeterReadings.parse(previousElectricity.text);
    final current = MeterReadings.parse(currentElectricity.text);
    final meter = previous != null && current != null && current >= previous
        ? MeterCharge(
            readings: MeterReadings(previous: previous, current: current),
            rate: rate,
          )
        : null;
    final decimal = const TextInputType.numberWithOptions(decimal: true);
    const invalidReading = 'Enter a reading with up to 3 decimal places.';
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${utility.label} (${utility.unit})',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '${money(rate)} per ${utility.unit}',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: previousElectricity,
            keyboardType: decimal,
            decoration: InputDecoration(
              labelText: 'Previous ${utility.label.toLowerCase()} reading',
            ),
            onChanged: (_) => setState(() {}),
            validator: (value) => MeterReadings.parse(value ?? '') == null
                ? invalidReading
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: currentElectricity,
            keyboardType: decimal,
            decoration: InputDecoration(
              labelText: 'Current ${utility.label.toLowerCase()} reading',
            ),
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final reading = MeterReadings.parse(value ?? '');
              if (reading == null) return invalidReading;
              final previousReading = MeterReadings.parse(
                previousElectricity.text,
              );
              if (previousReading != null && reading < previousReading) {
                return 'Must be at least the previous reading.';
              }
              return null;
            },
          ),
          if (meter != null) ...[
            const SizedBox(height: 8),
            ValueRow(
              '${MeterReadings.format(meter.readings.usage)} ${utility.unit} used',
              money(meter.amount),
              bold: true,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final houses = widget.controller.boardingHouses;
    final tenants = widget.controller.activeTenants
        .where((t) => t.houseId == houseId)
        .toList();
    final water = widget.controller.sharedWaterMonth(month, houseId: houseId);
    final share = water?.shareFor(tenant?.id);
    return FormPage(
      title: 'Create bill',
      children: [
        if (houses.length > 1) ...[
          BoardingHousePicker(
            houses: houses,
            value: houseId,
            onChanged: (value) {
              if (value == houseId) return;
              setState(() {
                houseId = value;
                tenant = null;
                for (final field in fields.values) {
                  field.text = '0';
                }
                loadPreviousReadings();
              });
            },
          ),
          const SizedBox(height: 16),
        ],
        if (tenants.isEmpty)
          EmptyState(
            icon: Icons.person_add_alt_1_outlined,
            title: 'Add a tenant first',
            message: 'An active tenant is needed to create a bill.',
            action: FilledButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TenantForm(
                      controller: widget.controller,
                      initialHouseId: houseId,
                    ),
                  ),
                );
                if (mounted) setState(() {});
              },
              child: const Text('Add tenant'),
            ),
          )
        else
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<Tenant>(
                  key: ValueKey(houseId),
                  isExpanded: true,
                  initialValue: tenant,
                  decoration: const InputDecoration(
                    labelText: 'Tenant',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: tenants
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            '${t.name} · ${t.room}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  validator: (v) => v == null ? 'Select a tenant' : null,
                  onChanged: (v) => setState(() {
                    tenant = v;
                    fields['Rent']!.text = amountInput(v!.rent);
                    loadPreviousReadings();
                  }),
                ),
                const SizedBox(height: 20),
                DateButton(
                  label: 'Billing month',
                  value: monthLabel(month),
                  onTap: chooseMonth,
                ),
                const SizedBox(height: 12),
                DateButton(
                  label: 'Due date',
                  value: dateLabel(due),
                  onTap: chooseDue,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Charges',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                if (widget.controller.hasPro) ...[
                  if (widget.controller.hasUtilityRates)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Calculate electricity from meter'),
                      value: useMeters,
                      onChanged: (value) => setState(() => useMeters = value),
                    ),
                  TextButton.icon(
                    onPressed: openRates,
                    icon: const Icon(Icons.speed_outlined),
                    label: Text(
                      widget.controller.hasUtilityRates
                          ? 'Edit utility rates'
                          : 'Set utility rates',
                    ),
                  ),
                  if (widget.controller.hasUtilityRates)
                    TextButton.icon(
                      onPressed: openSharedWater,
                      icon: const Icon(Icons.water_drop_outlined),
                      label: Text(
                        water == null
                            ? 'Set shared water'
                            : 'View shared water',
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
                ...fields.entries
                    .where((entry) => !automaticCharge(entry.key))
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: TextFormField(
                          controller: e.value,
                          validator: moneyCheck,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: e.key,
                            prefixIcon: const PesoPrefix(),
                          ),
                        ),
                      ),
                    ),
                if (metered) ...[
                  electricityMeter(),
                  const SizedBox(height: 12),
                ],
                if (share != null)
                  Panel(
                    child: ValueRow(
                      'Shared water',
                      money(share.amount),
                      bold: true,
                    ),
                  )
                else if (!widget.controller.hasPro)
                  const InfoNote(
                    text: 'Enter each tenant’s share of utilities in pesos.',
                  )
                else if (widget.controller.hasUtilityRates &&
                    (water == null || tenant != null))
                  InfoNote(
                    text: water == null
                        ? 'Set shared water for this month or enter a manual amount.'
                        : 'This boarder is outside the shared water split.',
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: review,
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Review bill'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
