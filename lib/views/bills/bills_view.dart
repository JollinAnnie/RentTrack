import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../widgets/common_widgets.dart';
import '../tenants/boarding_houses_view.dart';
import 'bill_form_view.dart';
import 'bill_detail_view.dart';

class BillsPage extends StatefulWidget {
  final RentTrackController controller;
  const BillsPage({super.key, required this.controller});
  @override
  State<BillsPage> createState() => _BillsPageState();
}

class _BillsPageState extends State<BillsPage> {
  String query = '', filter = 'All';
  DateTime? month;
  String houseId = '';
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final periods = controller.billingMonths;
    final bills = controller.findBills(
      query: query,
      status: filter,
      month: month,
      houseId: houseId.isEmpty ? null : houseId,
    );
    return PageList(
      children: [
        Heading(
          'Bills',
          subtitle: 'Balances & payment history',
          action: controller.landlord
              ? IconButton.filled(
                  onPressed: () =>
                      openPage(context, BillForm(controller: controller)),
                  tooltip: 'Create bill',
                  icon: const Icon(Icons.add_rounded),
                )
              : null,
        ),
        TextField(
          onChanged: (v) => setState(() {
            query = v;
          }),
          decoration: const InputDecoration(
            hintText: 'Search bills',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 14),
        if (controller.boardingHouses.length > 1) ...[
          BoardingHousePicker(
            houses: controller.boardingHouses,
            value: houseId,
            onChanged: (value) => setState(() => houseId = value),
            includeAll: true,
          ),
          const SizedBox(height: 14),
        ],
        DropdownButtonFormField<DateTime?>(
          initialValue: month,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Billing month',
            prefixIcon: Icon(Icons.calendar_month_outlined),
          ),
          items: [
            const DropdownMenuItem<DateTime?>(
              value: null,
              child: Text('All months'),
            ),
            ...periods.map(
              (p) => DropdownMenuItem<DateTime?>(
                value: p,
                child: Text(monthLabel(p)),
              ),
            ),
          ],
          onChanged: (v) => setState(() {
            month = v;
          }),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: ['All', 'Unpaid', 'Partial', 'Paid', 'Overdue']
              .map(
                (s) => ChoiceChip(
                  label: Text(s),
                  selected: filter == s,
                  onSelected: (_) => setState(() {
                    filter = s;
                  }),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 20),
        if (bills.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No bills here',
            message: 'Try another filter or billing month.',
          ),
        ...bills.map(
          (b) => BillTile(
            bill: b,
            landlord: controller.landlord,
            houseName: controller.boardingHouses.length > 1
                ? controller.houseName(b.houseId)
                : null,
            onTap: () => openPage(
              context,
              BillDetail(controller: controller, billId: b.id),
            ),
          ),
        ),
      ],
    );
  }
}
