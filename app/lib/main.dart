import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config/tamil_texts.dart';
import 'screens/home_screen.dart';
import 'services/ads_service.dart';
import 'services/analytics_service.dart';
import 'services/notification_service.dart';
import 'services/review_service.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Read-only Supabase access (values supplied with --dart-define). If they are
  // missing or invalid the app shows a Tamil setup screen instead of crashing.
  await SupabaseService.initialize();

  // Optional Firebase (FCM + Analytics). It activates itself once
  // android/app/google-services.json is present; until then the app simply runs
  // without push notifications and analytics.
  await NotificationService.instance.start();
  AnalyticsService.setEnabled(NotificationService.instance.firebaseReady);

  // AdMob with Google's official test IDs (see AppConfig).
  await AdsService.initialize();

  // Counts today as a day the app was used (for the in-app review prompt).
  await ReviewService.recordSession();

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
      home: HomeScreen(),
    );
  }
}
