import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/payment.dart';
import '../widgets/common_widgets.dart';
import '../widgets/date_fields.dart';

class PaymentForm extends StatefulWidget {
  final RentTrackController controller;
  final String billId;
  const PaymentForm({
    super.key,
    required this.controller,
    required this.billId,
  });
  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final paymentId = uid();
  DateTime date = day(DateTime.now());
  bool saving = false;
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm payment'),
        content: Text(
          'Record ${money(parseMoney(amount.text)!)} received on ${dateLabel(date)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() {
      saving = true;
    });
    try {
      await widget.controller.recordPayment(
        widget.billId,
        Payment(paymentId, parseMoney(amount.text)!, date),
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
  Widget build(BuildContext context) {
    final b = widget.controller.bill(widget.billId);
    return FormPage(
      title: 'Record payment',
      children: [
        Heading(b.tenantName, subtitle: monthLabel(b.month)),
        Panel(child: ValueRow('Balance', money(b.balance), bold: true)),
        const SizedBox(height: 24),
        Form(
          key: form,
          child: TextFormField(
            controller: amount,
            autofocus: false,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount received',
              prefixIcon: PesoPrefix(),
            ),
            validator: (v) {
              final cents = parseMoney(v ?? '');
              return cents == null || cents <= 0 || cents > b.balance
                  ? 'Enter ₱0.01 to ${money(b.balance)}'
                  : null;
            },
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              amount.text = amountInput(b.balance);
            },
            child: const Text('Use full balance'),
          ),
        ),
        const SizedBox(height: 10),
        DateButton(
          label: 'Payment date',
          value: dateLabel(date),
          onTap: () async {
            final selected = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(2020),
              lastDate: day(DateTime.now()),
            );
            if (selected != null && mounted) {
              setState(() {
                date = selected;
              });
            }
          },
        ),
        const SizedBox(height: 24),
        const InfoNote(
          text: 'Partial payments are supported. The remaining balance updates after saving.',
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: saving ? null : submit,
          icon: const Icon(Icons.check_rounded),
          label: Text(saving ? 'Saving…' : 'Save payment'),
        ),
      ],
    );
  }
}
