import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/tenant.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_validators.dart';
import 'boarding_houses_view.dart';

class TenantForm extends StatefulWidget {
  final RentTrackController controller;
  final Tenant? tenant;
  final String? initialHouseId;
  const TenantForm({
    super.key,
    required this.controller,
    this.tenant,
    this.initialHouseId,
  });
  @override
  State<TenantForm> createState() => _TenantFormState();
}

class _TenantFormState extends State<TenantForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.tenant?.name);
  late final room = TextEditingController(text: widget.tenant?.room);
  late final email = TextEditingController(text: widget.tenant?.email);
  late final rent = TextEditingController(
    text: widget.tenant == null ? '' : amountInput(widget.tenant!.rent),
  );
  late bool active = widget.tenant?.active ?? true;
  late String houseId =
      widget.tenant?.houseId ??
      widget.initialHouseId ??
      widget.controller.boardingHouses.first.id;
  bool saving = false;
  @override
  void dispose() {
    for (final c in [name, room, email, rent]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (widget.tenant != null && widget.tenant!.active && !active) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Mark inactive?'),
          content: const Text(
            'Existing bills and payment history will stay. New bills cannot be created for this tenant.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Mark inactive'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }
    setState(() {
      saving = true;
    });
    try {
      await widget.controller.saveTenant(
        Tenant(
          id: widget.tenant?.id ?? uid(),
          name: name.text.trim(),
          room: room.text.trim(),
          email: email.text.trim(),
          rent: parseMoney(rent.text)!,
          active: active,
          houseId: houseId,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: widget.tenant == null ? 'Add tenant' : 'Edit tenant',
    children: [
      Form(
        key: form,
        child: Column(
          children: [
            BoardingHousePicker(
              houses: widget.controller.boardingHouses,
              value: houseId,
              onChanged: (value) => setState(() => houseId = value),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final count = widget.controller.boardingHouses.length;
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => HouseForm(controller: widget.controller),
                    ),
                  );
                  if (mounted &&
                      widget.controller.boardingHouses.length > count) {
                    setState(
                      () => houseId = widget.controller.boardingHouses.last.id,
                    );
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add boarding house'),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: name,
              validator: requiredText,
              textCapitalization: TextCapitalization.words,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: room,
              validator: requiredText,
              maxLength: 24,
              decoration: const InputDecoration(
                labelText: 'Room',
                prefixIcon: Icon(Icons.meeting_room_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  v == null ||
                      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
                  ? 'Enter a valid email'
                  : null,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: rent,
              validator: moneyCheck,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Monthly rent',
                prefixIcon: PesoPrefix(),
              ),
            ),
            const SizedBox(height: 16),
            if (widget.tenant != null)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active tenant'),
                value: active,
                onChanged: saving
                    ? null
                    : (v) => setState(() {
                        active = v;
                      }),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: saving ? null : save,
                icon: const Icon(Icons.check_rounded),
                label: Text(saving ? 'Saving…' : 'Save tenant'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      const InfoNote(
        text: 'Changing rent affects new bills. Published bills keep their original amounts.',
      ),
    ],
  );
}
