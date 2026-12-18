import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/bill.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';
import 'bill_charge_rows.dart';
import 'payment_form_view.dart';

class BillDetail extends StatelessWidget {
  final RentTrackController controller;
  final String billId;
  const BillDetail({super.key, required this.controller, required this.billId});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final bill = controller.bills
          .where((bill) => bill.id == billId)
          .firstOrNull;
      if (bill == null) {
        return const FormPage(
          title: 'Bill details',
          children: [InfoNote(text: 'This bill is no longer available.')],
        );
      }
      final payments = [...bill.payments]
        ..sort((a, b) => b.date.compareTo(a.date));
      final canRecord = controller.landlord && bill.balance > 0;
      return GlassScaffold(
        appBar: AppBar(
          title: const Text(
            'Bill details',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: PageList(
                children: [
                  _BillBalance(
                    bill: bill,
                    house: controller.houseName(bill.houseId),
                    showBoarder: controller.landlord,
                  ),
                  const SizedBox(height: 22),
                  const SectionTitle('Bill breakdown'),
                  const SizedBox(height: 9),
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        ...billChargeRows(bill, decorated: true),
                        ValueRow('Bill total', money(bill.total), bold: true),
                        if (bill.paid > 0) ...[
                          ValueRow('Paid', money(bill.paid)),
                          ValueRow('Balance', money(bill.balance), bold: true),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (canRecord) ...[
                    FilledButton.icon(
                      onPressed: controller.busy
                          ? null
                          : () => openPage(
                              context,
                              PaymentForm(
                                controller: controller,
                                billId: bill.id,
                              ),
                            ),
                      icon: const Icon(Icons.add_card_outlined),
                      label: const Text('Record payment'),
                    ),
                    const SizedBox(height: 10),
                    const InfoNote(
                      text: 'Record a payment you have already received.',
                    ),
                    const SizedBox(height: 20),
                  ],
                  const SectionTitle('Payment history'),
                  const SizedBox(height: 9),
                  if (payments.isEmpty)
                    const BlueListTile(
                      icon: Icons.schedule_rounded,
                      title: 'No payments recorded yet.',
                      color: Color(0xFFF4F9FF),
                    ),
                  for (final payment in payments) ...[
                    BlueListTile(
                      icon: Icons.check_circle_outline_rounded,
                      title: dateLabel(payment.date),
                      subtitle: 'Ref ${payment.id}',
                      trailing: Text(
                        money(payment.amount),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: deepBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _BillBalance extends StatelessWidget {
  const _BillBalance({
    required this.bill,
    required this.house,
    required this.showBoarder,
  });

  final Bill bill;
  final String house;
  final bool showBoarder;

  @override
  Widget build(BuildContext context) => BalancePanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            house,
            'Room ${bill.room}',
            if (showBoarder) bill.tenantName,
          ].join(' · '),
          style: const TextStyle(color: muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 9,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${monthLabel(bill.month)} bill',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -.65,
              ),
            ),
            StatusPill(bill),
          ],
        ),
        const SizedBox(height: 17),
        const Text(
          'Balance due',
          style: TextStyle(color: muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        Text(
          money(bill.balance),
          style: const TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.35,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              color: deepBlue,
              size: 17,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Due ${dateLabel(bill.due)}',
                style: const TextStyle(color: muted),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
