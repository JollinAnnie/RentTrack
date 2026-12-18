import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../account/account_view.dart';
import '../alerts/alerts_view.dart';
import '../bills/bills_view.dart';
import '../tenants/tenants_view.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';
import 'dashboard_view.dart';

class HomeShell extends StatefulWidget {
  final RentTrackController controller;
  final String? cloudEmail;
  final String? houseCode;
  final Future<void> Function()? cloudSignOut;
  const HomeShell({
    super.key,
    required this.controller,
    this.cloudEmail,
    this.houseCode,
    this.cloudSignOut,
  });
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;

  void select(int index) => setState(() => selected = index);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final tabs = [
      (label: 'Home', icon: Icons.home_outlined, active: Icons.home_rounded),
      (
        label: 'Bills',
        icon: Icons.receipt_long_outlined,
        active: Icons.receipt_long_rounded,
      ),
      if (controller.landlord)
        (
          label: 'Tenants',
          icon: Icons.groups_outlined,
          active: Icons.groups_rounded,
        ),
      (
        label: 'Alerts',
        icon: Icons.notifications_none_rounded,
        active: Icons.notifications_rounded,
      ),
      (
        label: 'Account',
        icon: Icons.person_outline_rounded,
        active: Icons.person_rounded,
      ),
    ];
    final pages = <Widget>[
      Dashboard(controller: controller, openBills: () => select(1)),
      BillsPage(controller: controller),
      if (controller.landlord) TenantsPage(controller: controller),
      AlertsPage(controller: controller),
      AccountPage(
        controller: controller,
        cloudEmail: widget.cloudEmail,
        houseCode: widget.houseCode,
        cloudSignOut: widget.cloudSignOut,
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return GlassScaffold(
      extendBody: !wide,
      appBar: AppBar(
        title: const Row(
          children: [
            ExcludeSemantics(child: Logo(size: 33)),
            SizedBox(width: 9),
            Flexible(
              child: Text(
                'RentTrack',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: selected,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: select,
                destinations: [
                  for (final tab in tabs)
                    NavigationRailDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.active, color: deepBlue),
                      label: Text(tab.label),
                    ),
                ],
              ),
            if (wide) const VerticalDivider(width: 1),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: selected == 0 ? 640 : 960,
                  ),
                  child: pages[selected],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(14, 5, 14, 7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14285686),
                      blurRadius: 16,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                    child: Material(
                      color: glassWhite,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: Colors.white),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: NavigationBar(
                        selectedIndex: selected,
                        height: 60,
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        indicatorColor: const Color(0xFFD7ECFF),
                        indicatorShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        labelBehavior:
                            NavigationDestinationLabelBehavior.alwaysHide,
                        onDestinationSelected: select,
                        destinations: [
                          for (final tab in tabs)
                            NavigationDestination(
                              icon: Icon(tab.icon, color: muted, size: 23),
                              selectedIcon: Icon(
                                tab.active,
                                color: deepBlue,
                                size: 23,
                              ),
                              label: tab.label,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
