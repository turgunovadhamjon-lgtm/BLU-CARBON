import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'utils/app_constants.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  // Flutter "binding" Firebase'dan oldin tayyor bo'lishi shart.
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase'ni joriy platforma sozlamalari bilan ishga tushiramiz.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const BlueCeramikApp());
}

/// Ilovaning ildiz widgeti.
class BlueCeramikApp extends StatelessWidget {
  const BlueCeramikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // AuthGate kirish holatini va rolni tekshirib, kerakli ekranni ochadi.
      home: const AuthGate(),
    );
  }
}
