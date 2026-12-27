/// Build-time configuration supplied with `--dart-define`.
///
/// Example:
/// ```
/// flutter run \
///   --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=<anon-or-publishable-key>
/// ```
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// True when both Supabase values were provided at build time.
  static bool get hasSupabaseConfig =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  /// FCM topic shared with the news pipeline (`.github/workflows/fetch_news.yml`).
  static const String fcmTopic = 'tvk_news';

  /// Number of cards kept in the `shared_preferences` cache, per feed.
  static const int cacheCardLimit = 20;

  /// Number of cards requested from Supabase per feed.
  static const int feedFetchLimit = 20;

  /// Google's official **test** AdMob IDs (safe for development).
  /// Replace both with real AdMob IDs before publishing the app.
  static const String admobAndroidAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String admobAndroidBannerUnitId = 'ca-app-pub-3940256099942544/6300978111';

  /// Set to false to hide the banner slot completely, e.g. store-screenshot
  /// builds: `--dart-define=SHOW_BANNER_ADS=false`.
  static const bool showBannerAds = bool.fromEnvironment('SHOW_BANNER_ADS', defaultValue: true);
}
