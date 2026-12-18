import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/renttrack_controller.dart';
import '../widgets/common_widgets.dart';
import 'landlord_plan_view.dart';

class AccountPage extends StatelessWidget {
  final RentTrackController controller;
  final String? cloudEmail;
  final String? houseCode;
  final Future<void> Function()? cloudSignOut;
  const AccountPage({
    super.key,
    required this.controller,
    this.cloudEmail,
    this.houseCode,
    this.cloudSignOut,
  });
  @override
  Widget build(BuildContext context) => PageList(
    children: [
      const Heading('Account'),
      Panel(
        child: Column(
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: paleBlue,
              child: Icon(Icons.person_outline, color: blue, size: 36),
            ),
            const SizedBox(height: 12),
            Text(
              controller.displayName,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              cloudEmail ??
                  (controller.landlord
                      ? 'Landlord · Sample account'
                      : 'Boarder · Sample account'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      if (controller.landlord) ...[
        Panel(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(
                Icons.workspace_premium_outlined,
                color: blue,
              ),
              title: const Text('Landlord plan'),
              subtitle: Text(controller.hasPro ? 'Pro · Demo' : 'Basic · Free'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () =>
                  openPage(context, LandlordPlanPage(controller: controller)),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
      if (houseCode case final String code) ...[
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Boarding house code',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SelectableText(code),
              const SizedBox(height: 8),
              const InfoNote(
                text: 'Add the boarder’s sign-in email under Tenants, then share this code with them.',
              ),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('House code copied.')),
                  );
                },
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Copy code'),
              ),
            ],
          ),
        ),
        if (controller.canLoadSamples) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: controller.busy
                ? null
                : () async {
                    try {
                      await controller.loadClassroomSamples();
                    } catch (error) {
                      if (context.mounted) showError(context, error);
                    }
                  },
            child: const Text('Load classroom sample data'),
          ),
        ],
      ],
      if (cloudEmail == null)
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Local demo',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
              SizedBox(height: 12),
              InfoNote(
                icon: Icons.save_outlined,
                text: 'Changes stay on this device. Demo accounts are for exploring the app.',
              ),
              SizedBox(height: 16),
              InfoNote(
                icon: Icons.cloud_outlined,
                text: 'Firebase connection pending. Sign-in, cloud sync and push notifications will be added when configured.',
              ),
            ],
          ),
        ),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        onPressed: controller.busy ? null : cloudSignOut ?? controller.signOut,
        icon: const Icon(Icons.logout_rounded),
        label: Text(cloudEmail == null ? 'Switch demo account' : 'Sign out'),
      ),
    ],
  );
}
