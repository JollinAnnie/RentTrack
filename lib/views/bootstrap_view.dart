import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../controllers/renttrack_controller.dart';
import '../services/local_rent_repository.dart';
import '../services/local_room_issue_repository.dart';

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late final issues = LocalRoomIssueRepository(SharedPreferencesAsync());
  late final RentTrackController controller = RentTrackController(
    LocalRentRepository(SharedPreferencesAsync()),
    roomIssueRepository: issues,
  );
  String? error;
  bool ready = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      error = null;
    });
    try {
      await controller.load();
      if (mounted) {
        setState(() {
          ready = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Saved data could not be opened. Please try again.';
        });
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    issues.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RentTrackApp(
    controller: controller,
    ready: ready,
    error: error,
    retry: load,
  );
}
