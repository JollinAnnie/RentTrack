import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../widgets/common_widgets.dart';
import 'entry_page.dart';

class Welcome extends StatefulWidget {
  final RentTrackController controller;
  const Welcome({super.key, required this.controller});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  bool landlord = true;
  String? tenantId;

  @override
  Widget build(BuildContext context) => EntryPage(
    children: [
      const Heading(
        'Try the app',
        subtitle: 'Explore RentTrack with sample data.',
      ),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(
            value: true,
            label: Text('Landlord'),
            icon: Icon(Icons.home_work_outlined),
          ),
          ButtonSegment(
            value: false,
            label: Text('Boarder'),
            icon: Icon(Icons.person_outline),
          ),
        ],
        selected: {landlord},
        onSelectionChanged: (values) => setState(() {
          landlord = values.single;
        }),
      ),
      if (!landlord) ...[
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: tenantId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Sample boarder'),
          items: widget.controller.demoAccounts
              .map(
                (t) => DropdownMenuItem(
                  value: t.id,
                  child: Text(t.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => tenantId = value),
        ),
      ],
      const SizedBox(height: 24),
      FilledButton.icon(
        onPressed: !landlord && tenantId == null
            ? null
            : () => widget.controller.signIn(landlord ? 'landlord' : tenantId!),
        icon: const Icon(Icons.arrow_forward_rounded),
        label: const Text('Open dashboard'),
      ),
    ],
  );
}
