import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../../models/bill.dart';
import '../../models/room_issue.dart';
import '../bills/bill_detail_view.dart';
import '../bills/bill_form_view.dart';
import '../bills/payment_history_view.dart';
import '../issues/room_issues_view.dart';
import '../tenants/boarding_houses_view.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.controller,
    required this.openBills,
  });

  final RentTrackController controller;
  final VoidCallback openBills;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  RentTrackController get controller => widget.controller;
  late final Stream<List<RoomIssue>>? reports =
      controller.roomIssueRepository == null
      ? null
      : controller.watchRoomIssues();

  void openBill(Bill bill) =>
      openPage(context, BillDetail(controller: controller, billId: bill.id));

  void openReports() =>
      openPage(context, RoomIssuesPage(controller: controller));

  @override
  Widget build(BuildContext context) {
    final landlord = controller.landlord;
    final boarder = controller.currentBoarder;
    final unpaid = controller.unpaidBills;
    final upcoming = unpaid.firstOrNull;
    final lastPayment = landlord
        ? null
        : controller.recordedPayments.firstOrNull;
    final balance = controller.outstandingBalance;
    final overdue = controller.overdueCount;
    final houses = controller.boardingHouses.length;
    final boarderName = controller.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    final canViewBill = !landlord && unpaid.length == 1;
    final balanceNote = switch ((landlord, upcoming)) {
      (_, null) => 'All caught up',
      (true, _) when overdue > 0 =>
        '$overdue overdue · ${unpaid.length} open bills',
      (true, _) =>
        'Across ${unpaid.length} unpaid ${unpaid.length == 1 ? 'bill' : 'bills'}',
      (false, final Bill bill) when overdue > 0 =>
        'Overdue since ${dateLabel(bill.due)}',
      (false, final Bill bill) when unpaid.length > 1 =>
        'Next due ${dateLabel(bill.due)}',
      (false, final Bill bill) => 'Due ${dateLabel(bill.due)}',
    };

    return PageList(
      children: [
        if (landlord) ...[
          Text(
            monthLabel(DateTime.now()),
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          landlord ? 'Your overview' : 'Hi, $boarderName',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        if (boarder != null) ...[
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.key_outlined, color: blue, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${controller.houseName(boarder.houseId)} · Room ${boarder.room}',
                  style: const TextStyle(color: muted),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        _BalanceSummary(
          landlord: landlord,
          amount: money(balance),
          note: balanceNote,
          showCalendar: !landlord && upcoming != null,
          action: canViewBill ? 'View bill' : 'View bills',
          onTap: canViewBill ? () => openBill(upcoming!) : widget.openBills,
        ),
        const SizedBox(height: 20),
        if (landlord) ...[
          const SectionTitle('This month'),
          const SizedBox(height: 9),
          _TilePair(
            first: _DashboardTile(
              title: money(controller.collectedThisMonth),
              subtitle: 'Collected',
              icon: Icons.trending_up_rounded,
            ),
            second: _DashboardTile(
              title: '${controller.activeTenantCount}',
              subtitle: 'Active boarders',
              icon: Icons.groups_outlined,
              lighter: true,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: SectionTitle('Manage')),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 42),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  side: const BorderSide(color: Color(0xFFBBDEFB)),
                  shape: const StadiumBorder(),
                ),
                onPressed: () =>
                    openPage(context, BillForm(controller: controller)),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create bill'),
              ),
            ],
          ),
          const SizedBox(height: 5),
          BlueListTile(
            icon: Icons.apartment_rounded,
            title: 'Boarding houses',
            subtitle: '$houses ${houses == 1 ? 'property' : 'properties'}',
            onTap: () =>
                openPage(context, BoardingHousesPage(controller: controller)),
          ),
          if (reports case final stream?) ...[
            const SizedBox(height: 8),
            StreamBuilder<List<RoomIssue>>(
              stream: stream,
              builder: (context, snapshot) {
                final open = snapshot.data
                    ?.where((issue) => issue.status != IssueStatus.resolved)
                    .length;
                return BlueListTile(
                  icon: Icons.forum_outlined,
                  title: 'Room reports',
                  subtitle: open == null
                      ? null
                      : '$open open ${open == 1 ? 'report' : 'reports'}',
                  onTap: openReports,
                );
              },
            ),
          ],
        ] else ...[
          const SectionTitle('Quick actions'),
          const SizedBox(height: 9),
          _TilePair(
            first: _DashboardTile(
              title: 'Payment history',
              icon: Icons.history_rounded,
              lighter: true,
              onTap: () =>
                  openPage(context, PaymentHistoryPage(controller: controller)),
            ),
            second: reports == null
                ? null
                : _DashboardTile(
                    title: 'Report a room issue',
                    icon: Icons.handyman_outlined,
                    onTap: openReports,
                  ),
          ),
          if (reports case final stream?) ...[
            const SizedBox(height: 18),
            const SectionTitle('Room reports'),
            const SizedBox(height: 9),
            StreamBuilder<List<RoomIssue>>(
              stream: stream,
              builder: (context, snapshot) {
                final issue = snapshot.data?.firstOrNull;
                return BlueListTile(
                  icon: Icons.forum_outlined,
                  title: issue?.subject ?? 'View room reports',
                  subtitle: issue?.reply.isNotEmpty == true
                      ? 'Landlord replied'
                      : issue == null
                      ? null
                      : dateLabel(issue.createdAt),
                  trailing: issue == null
                      ? null
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            color: paleBlue,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            child: Text(
                              issue.status.label,
                              style: const TextStyle(
                                color: deepBlue,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                  onTap: openReports,
                );
              },
            ),
          ],
          if (lastPayment case final item?) ...[
            const SizedBox(height: 12),
            BlueListTile(
              icon: Icons.check_circle_outline_rounded,
              title: 'Last payment',
              subtitle: dateLabel(item.payment.date),
              trailing: Text(
                money(item.payment.amount),
                style: const TextStyle(
                  color: deepBlue,
                  fontWeight: FontWeight.w800,
                ),
              ),
              color: const Color(0xFFF5FAFF),
              onTap: () => openBill(item.bill),
            ),
          ],
        ],
        if (unpaid.isNotEmpty) ...[
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(child: SectionTitle('Next to settle')),
              TextButton(
                onPressed: widget.openBills,
                child: const Text('View all'),
              ),
            ],
          ),
          ...unpaid
              .take(3)
              .map(
                (bill) => BillTile(
                  bill: bill,
                  landlord: landlord,
                  houseName: houses > 1
                      ? controller.houseName(bill.houseId)
                      : null,
                  onTap: () => openBill(bill),
                ),
              ),
        ],
      ],
    );
  }
}

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({
    required this.landlord,
    required this.amount,
    required this.note,
    required this.showCalendar,
    required this.action,
    required this.onTap,
  });

  final bool landlord, showCalendar;
  final String amount, note, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = landlord ? Colors.white : ink;
    final secondary = landlord ? const Color(0xFFE6F3FF) : muted;
    return BalancePanel(
      dark: landlord,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  landlord ? 'Outstanding balance' : 'Your balance',
                  style: TextStyle(
                    color: secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              BlueIconTile(
                landlord
                    ? Icons.account_balance_wallet_outlined
                    : Icons.receipt_long_outlined,
                size: 44,
                fill: Colors.white.withValues(alpha: landlord ? .20 : .70),
                foreground: landlord ? Colors.white : blue,
              ),
            ],
          ),
          Text(
            amount,
            style: TextStyle(
              color: foreground,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.5,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              if (showCalendar) ...[
                Icon(Icons.calendar_today_outlined, color: secondary, size: 15),
                const SizedBox(width: 7),
              ],
              Expanded(
                child: Text(note, style: TextStyle(color: secondary)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: landlord ? Colors.white : deepBlue,
              foregroundColor: landlord ? deepBlue : Colors.white,
              minimumSize: const Size(48, 42),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
            ),
            onPressed: onTap,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            iconAlignment: IconAlignment.end,
            label: Text(action),
          ),
        ],
      ),
    );
  }
}

class _TilePair extends StatelessWidget {
  const _TilePair({required this.first, required this.second});

  final Widget first;
  final Widget? second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.maxWidth;
      final useColumns =
          second != null &&
          available >= 238 &&
          MediaQuery.textScalerOf(context).scale(14) <= 21;
      final width = useColumns ? (available - 10) / 2 : available;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          SizedBox(width: width, child: first),
          if (second case final tile?) SizedBox(width: width, child: tile),
        ],
      );
    },
  );
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.title,
    required this.icon,
    this.subtitle,
    this.onTap,
    this.lighter = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final bool lighter;

  @override
  Widget build(BuildContext context) => Material(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: lighter
              ? const [Color(0xFFF7FBFF), Color(0xFFECF5FF)]
              : const [paleBlue, Color(0xFFF6FBFF)],
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: subtitle == null ? 102 : 112),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BlueIconTile(icon, size: 34, fill: Colors.white),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: subtitle == null ? 14 : 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle case final text?)
                Text(text, style: const TextStyle(color: muted, fontSize: 12)),
            ],
          ),
        ),
      ),
    ),
  );
}
