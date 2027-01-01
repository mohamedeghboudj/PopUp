import 'package:flutter/material.dart';

import 'app/popup_app.dart';
import 'core/config/demo_config.dart';
import 'core/services/firebase_pilot_messaging_service.dart';
import 'features/account/connected_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final messaging = await FirebasePilotMessagingService.create();
  if (connectedEnabled) {
    runApp(ConnectedApp(messaging: messaging));
    return;
  }
  runApp(PopUpApp(messaging: messaging));
}
