import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../widgets/common_widgets.dart';
import '../bills/bill_detail_view.dart';

class AlertsPage extends StatelessWidget {
  final RentTrackController controller;
  const AlertsPage({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final now = day(DateTime.now());
    final alerts = controller.reminderBills;
    return PageList(
      children: [
        const Heading('Alerts', subtitle: 'Upcoming & overdue bills'),
        const InfoNote(
          text: 'In-app reminders · Due within 3 days or overdue. Paid bills clear automatically.',
        ),
        const SizedBox(height: 20),
        if (alerts.isEmpty)
          const EmptyState(
            icon: Icons.notifications_active_outlined,
            title: 'Nothing needs attention',
            message: 'New reminders will appear here.',
          ),
        ...alerts.map((b) {
          final days = day(b.due).difference(now).inDays;
          final message = days < 0
              ? '${-days} ${days == -1 ? 'day' : 'days'} overdue'
              : days == 0
              ? 'Due today'
              : 'Due in $days ${days == 1 ? 'day' : 'days'}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => openPage(
                  context,
                  BillDetail(controller: controller, billId: b.id),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        days < 0
                            ? Icons.error_outline
                            : Icons.schedule_outlined,
                        color: days < 0 ? const Color(0xFFB13535) : blue,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              controller.landlord
                                  ? '${b.tenantName} · Room ${b.room}'
                                  : monthLabel(b.month),
                              style: const TextStyle(color: muted),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              money(b.balance),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: muted),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
