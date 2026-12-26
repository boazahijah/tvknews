import 'ads_service.dart';
import 'analytics_service.dart';
import 'notification_service.dart';
import 'review_service.dart';
import 'supabase_service.dart';

/// Startup work that runs behind the animated splash screen:
/// Supabase (read-only news), optional Firebase (FCM + Analytics), AdMob and
/// the session counter used by the in-app review prompt.
///
/// Each service handles its own failure gracefully, so a missing Firebase
/// config or an offline device never blocks the feed or the splash.
class AppBootstrap {
  const AppBootstrap._();

  static Future<void> run() async {
    // Start the optional notification setup alongside the other services; it
    // is awaited with them before analytics is enabled.
    final notifications = NotificationService.instance.start();

    await Future.wait<void>([
      SupabaseService.initialize(),
      notifications,
      AdsService.initialize(),
      ReviewService.recordSession(),
    ]);

    AnalyticsService.setEnabled(NotificationService.instance.firebaseReady);
  }
}
