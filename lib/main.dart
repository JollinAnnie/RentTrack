import 'package:flutter/material.dart';

import 'config/firebase_config.dart';
import 'views/bootstrap_view.dart';
import 'views/auth/cloud_bootstrap_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(useFirebase ? const CloudBootstrap() : const Bootstrap());
}
