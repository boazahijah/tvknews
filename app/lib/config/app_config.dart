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

  /// Real AdMob IDs for Arasiyal Seithi (`com.tvknews.tvk_news`).
  ///
  /// Keep [admobAndroidAppId] in sync with `AndroidManifest.xml`. For local
  /// development without serving real ads, temporarily switch both values to
  /// Google's official test IDs (listed in docs/PLAY_STORE_RELEASE.md §2);
  /// never ship those — the Play release script refuses test IDs.
  static const String admobAndroidAppId = 'ca-app-pub-6011745360835714~3165865445';
  static const String admobAndroidBannerUnitId = 'ca-app-pub-6011745360835714/3663403941';

  /// Set to false to hide the banner slot completely, e.g. store-screenshot
  /// builds: `--dart-define=SHOW_BANNER_ADS=false`.
  static const bool showBannerAds = bool.fromEnvironment('SHOW_BANNER_ADS', defaultValue: true);
}
