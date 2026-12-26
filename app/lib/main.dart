import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config/tamil_texts.dart';
import 'screens/startup_gate.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Draw the animated splash immediately. Supabase, optional Firebase, AdMob
  // and the review-session counter initialise behind it (see StartupGate and
  // AppBootstrap), so the native splash hands over quickly without blocking
  // the first Flutter frame on network/plugin startup.
  runApp(const TvkNewsApp());
}

class TvkNewsApp extends StatelessWidget {
  const TvkNewsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: TamilTexts.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const StartupGate(),
    );
  }
}
