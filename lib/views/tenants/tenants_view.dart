import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../core/helpers.dart';
import '../widgets/common_widgets.dart';
import 'tenant_form_view.dart';
import 'boarding_houses_view.dart';

class TenantsPage extends StatefulWidget {
  final RentTrackController controller;
  const TenantsPage({super.key, required this.controller});
  @override
  State<TenantsPage> createState() => _TenantsPageState();
}

class _TenantsPageState extends State<TenantsPage> {
  String query = '';
  String houseId = '';
  bool inactive = false;
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final tenants = controller.findTenants(
      query: query,
      includeInactive: inactive,
      houseId: houseId.isEmpty ? null : houseId,
    );
    return PageList(
      children: [
        Heading(
          'Tenants',
          subtitle: '${controller.activeTenantCount} active boarders',
          action: IconButton.filled(
            onPressed: () => openPage(
              context,
              TenantForm(
                controller: controller,
                initialHouseId: houseId.isEmpty ? null : houseId,
              ),
            ),
            tooltip: 'Add tenant',
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () =>
              openPage(context, BoardingHousesPage(controller: controller)),
          icon: const Icon(Icons.apartment_outlined),
          label: const Text('Manage boarding houses'),
        ),
        if (controller.boardingHouses.length > 1) ...[
          const SizedBox(height: 12),
          BoardingHousePicker(
            houses: controller.boardingHouses,
            value: houseId,
            onChanged: (value) => setState(() => houseId = value),
            includeAll: true,
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() {
            query = v;
          }),
          decoration: const InputDecoration(
            hintText: 'Search name or room',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Include inactive'),
          value: inactive,
          onChanged: (v) => setState(() {
            inactive = v;
          }),
        ),
        const SizedBox(height: 8),
        if (tenants.isEmpty)
          const EmptyState(
            icon: Icons.people_outline,
            title: 'No tenants found',
            message: 'Add a tenant or change your search.',
          ),
        ...tenants.map((t) {
          final balance = controller.balanceForTenant(t.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: paleBlue,
                        foregroundColor: blue,
                        child: Text(t.name.substring(0, 1).toUpperCase()),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              '${controller.houseName(t.houseId)} · Room ${t.room}${t.active ? '' : ' · Inactive'}',
                              style: const TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit ${t.name}',
                        onPressed: () => openPage(
                          context,
                          TenantForm(controller: controller, tenant: t),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ValueRow('Monthly rent', money(t.rent)),
                  ValueRow('Balance', money(balance), bold: true),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
