import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/landlord_plan.dart';
import '../widgets/common_widgets.dart';
import 'utility_rates_view.dart';

class LandlordPlanPage extends StatefulWidget {
  final RentTrackController controller;
  const LandlordPlanPage({super.key, required this.controller});

  @override
  State<LandlordPlanPage> createState() => _LandlordPlanPageState();
}

class _LandlordPlanPageState extends State<LandlordPlanPage> {
  DateTime? selectedMonth;

  Future<void> simulateUpgrade() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activate demo Pro?'),
        content: const Text(
          'Try monthly reports and metered utility billing. This is a simulated subscription with no real charge.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Activate demo Pro'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await changePlan(LandlordPlan.pro);
    }
  }

  Future<void> changePlan(LandlordPlan plan) async {
    try {
      await widget.controller.selectDemoPlan(plan);
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Widget planCard({
    required String name,
    required String price,
    required String benefit,
    required bool current,
  }) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (current)
              const Text(
                'Current plan',
                style: TextStyle(color: blue, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          price,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(benefit, style: const TextStyle(color: muted)),
      ],
    ),
  );

  Widget report(RentTrackController controller) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final months = {currentMonth, ...controller.billingMonths}.toList()
      ..sort((a, b) => b.compareTo(a));
    final month = selectedMonth ?? currentMonth;
    final totals = controller.monthlyReport(month);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly report',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<DateTime>(
            key: ValueKey(month),
            initialValue: month,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Billing month'),
            items: months
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(monthLabel(item)),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => selectedMonth = value),
          ),
          const SizedBox(height: 12),
          ValueRow('Total billed', money(totals.billed)),
          ValueRow('Paid toward these bills', money(totals.paid)),
          ValueRow('Outstanding', money(totals.balance), bold: true),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      return FormPage(
        title: 'Landlord plan',
        children: [
          if (controller.landlord) ...[
            const SizedBox(height: 16),
            planCard(
              name: 'Basic',
              price: 'Free',
              benefit: 'Manage tenants, bills, payments and reminders.',
              current: !controller.hasPro,
            ),
            const SizedBox(height: 12),
            planCard(
              name: 'Pro',
              price: '${money(LandlordPlan.proMonthlyPrice)} / month',
              benefit: 'Monthly reports, individual electricity, and shared water billing.',
              current: controller.hasPro,
            ),
            const SizedBox(height: 16),
            if (controller.hasPro) ...[
              report(controller),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    openPage(context, UtilityRatesPage(controller: controller)),
                icon: const Icon(Icons.speed_outlined),
                label: const Text('Utility rates'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: controller.busy
                    ? null
                    : () => changePlan(LandlordPlan.basic),
                child: const Text('Reset to Basic'),
              ),
            ] else
              FilledButton.icon(
                onPressed: controller.busy ? null : simulateUpgrade,
                icon: const Icon(Icons.workspace_premium_outlined),
                label: const Text('Simulate upgrade'),
              ),
          ] else
            const InfoNote(text: 'Plans are available to landlords.'),
        ],
      );
    },
  );
}
