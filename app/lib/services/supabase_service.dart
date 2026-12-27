import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/news_card.dart';
import '../models/story_report.dart';

/// Read-only access to `public.news_cards` using the Supabase anon key.
///
/// The table has RLS enabled with a public SELECT policy and no INSERT/UPDATE/
/// DELETE policies for anon, so the app can only read.
class SupabaseService {
  const SupabaseService._();

  static bool _isReady = false;

  /// True once [initialize] succeeded. When false, the UI shows a setup screen.
  static bool get isReady => _isReady;

  /// Lets widget tests render the feed without a real Supabase project.
  @visibleForTesting
  static void debugSetReady(bool value) {
    _isReady = value;
  }

  static const String _cardColumns =
      'id, original_url, source_name, category, tamil_headline, tamil_summary, '
      'image_url, image_source, published_at, created_at';

  static Future<void> initialize() async {
    if (_isReady) return;
    if (!AppConfig.hasSupabaseConfig) {
      debugPrint('Supabase is not configured (missing SUPABASE_URL / SUPABASE_ANON_KEY).');
      return;
    }
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl.trim(),
        // Accepts both the legacy anon key and the newer sb_publishable_... key.
        publishableKey: AppConfig.supabaseAnonKey.trim(),
        debug: false,
      );
      _isReady = true;
    } catch (error) {
      debugPrint('Supabase initialization failed: $error');
      _isReady = false;
    }
  }

  static SupabaseClient get _client => Supabase.instance.client;

  /// Latest cards, newest first. Optionally restricted to one exact category.
  static Future<List<NewsCard>> fetchCards({
    String? category,
    int limit = AppConfig.feedFetchLimit,
  }) async {
    final query = _client.from('news_cards').select(_cardColumns);
    final filtered = category == null ? query : query.eq('category', category);
    final rows = await filtered.order('published_at', ascending: false).limit(limit);
    return rows.map(NewsCard.fromJson).toList(growable: false);
  }

  /// One card by primary key, or null when it no longer exists.
  static Future<NewsCard?> fetchCardById(String id) async {
    final row = await _client.from('news_cards').select(_cardColumns).eq('id', id).maybeSingle();
    return row == null ? null : NewsCard.fromJson(row);
  }

  /// Inserts an anonymous problem report into `public.story_reports`.
  ///
  /// The table is insert-only for the anon role (no SELECT policy), so this
  /// sends the row and receives nothing back.
  static Future<void> insertStoryReport(StoryReport report) async {
    if (!_isReady) {
      throw StateError('Supabase is not configured');
    }
    await _client.from('story_reports').insert(report.toJson());
  }
}
