import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_theme.dart';
import 'firebase_options.dart';
import 'auth_gate.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await GoogleSignIn.instance.initialize(
    serverClientId:
        '413327806942-hpar449rslu3c73a9r59v76ikbef44qb.apps.googleusercontent.com',
  );

  await loadSavedTheme();

  await NotificationService.initialize();
  await NotificationService.requestPermission();
  await NotificationService.restoreDailyReminder();

  runApp(const FitnessTrackerApp());
}

class FitnessTrackerApp extends StatelessWidget {
  const FitnessTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, currentMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Fitness Tracker',
          theme: buildFitnessTheme(Brightness.light),
          darkTheme: buildFitnessTheme(Brightness.dark),
          themeMode: currentMode,
          home: const AuthGate(),
        );
      },
    );
  }
}
