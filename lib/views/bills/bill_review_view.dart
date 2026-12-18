import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/bill.dart';
import '../widgets/common_widgets.dart';
import 'bill_charge_rows.dart';
import 'bill_detail_view.dart';

class BillReview extends StatefulWidget {
  final RentTrackController controller;
  final Bill draft;
  const BillReview({super.key, required this.controller, required this.draft});
  @override
  State<BillReview> createState() => _BillReviewState();
}

class _BillReviewState extends State<BillReview> {
  bool saving = false;
  Future<void> publish() async {
    setState(() {
      saving = true;
    });
    try {
      await widget.controller.publish(widget.draft);
      if (!mounted) return;
      Navigator.popUntil(context, (r) => r.isFirst);
      openPage(
        context,
        BillDetail(controller: widget.controller, billId: widget.draft.id),
      );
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
    final b = widget.draft;
    return FormPage(
      title: 'Review bill',
      children: [
        Heading(
          b.tenantName,
          subtitle:
              '${widget.controller.houseName(b.houseId)} · Room ${b.room} · ${monthLabel(b.month)}',
        ),
        Panel(
          child: Column(
            children: [
              ValueRow('Due date', dateLabel(b.due)),
              const Divider(),
              ...billChargeRows(b),
              const Divider(),
              ValueRow('Total', money(b.total), bold: true),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const InfoNote(
          text: 'Check the details. Published charges cannot be edited.',
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: saving ? null : publish,
          icon: const Icon(Icons.check_rounded),
          label: Text(saving ? 'Publishing…' : 'Publish bill'),
        ),
      ],
    );
  }
}
