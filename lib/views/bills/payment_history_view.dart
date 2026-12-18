import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';
import 'bill_detail_view.dart';

class PaymentHistoryPage extends StatelessWidget {
  const PaymentHistoryPage({super.key, required this.controller});

  final RentTrackController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final records = controller.recordedPayments;
      return FormPage(
        title: 'Payment history',
        children: [
          if (records.isEmpty)
            const EmptyState(
              icon: Icons.history_rounded,
              title: 'No payments recorded',
              message: 'Payments appear here after your landlord records them.',
            ),
          for (final item in records) ...[
            BlueListTile(
              icon: Icons.check_circle_outline_rounded,
              title: monthLabel(item.bill.month),
              subtitle: dateLabel(item.payment.date),
              trailing: Text(
                money(item.payment.amount),
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: deepBlue,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onTap: () => openPage(
                context,
                BillDetail(controller: controller, billId: item.bill.id),
              ),
            ),
            const SizedBox(height: 9),
          ],
        ],
      );
    },
  );
}
