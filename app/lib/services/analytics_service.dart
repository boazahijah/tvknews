import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

import '../models/news_card.dart';

/// Firebase Analytics wrapper. Every call is a silent no-op until Firebase is
/// configured (google-services.json present), so the app works without it.
///
/// Events:
///  - `card_viewed`     — a news card became visible (feed swipe or deep link).
///  - `article_opened`  — the full-screen in-app article view was opened
///                        (notification deep link).
class AnalyticsService {
  const AnalyticsService._();

  static bool _enabled = false;

  static bool get isEnabled => _enabled;

  static void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  static Future<void> logCardViewed(NewsCard card) => _log('card_viewed', card);

  static Future<void> logArticleOpened(NewsCard card) => _log('article_opened', card);

  static Future<void> _log(String eventName, NewsCard card) async {
    if (!_enabled) return;
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: eventName,
        parameters: <String, Object>{
          'article_id': _clip(card.id, 100),
          'category': _clip(card.category, 100),
          'source_name': _clip(card.sourceName, 100),
        },
      );
    } catch (error) {
      debugPrint('Analytics event "$eventName" failed: $error');
    }
  }

  static String _clip(String value, int maxLength) =>
      value.length <= maxLength ? value : value.substring(0, maxLength);
}
