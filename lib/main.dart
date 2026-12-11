import 'package:flutter/material.dart';

import 'app/popup_app.dart';
import 'core/services/firebase_pilot_messaging_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Null unless built with --dart-define=POPUP_ENABLE_FCM=true and Firebase starts.
  final messaging = await FirebasePilotMessagingService.create();
  runApp(PopUpApp(messaging: messaging));
}
