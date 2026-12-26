import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';

class CachedFeed {
  const CachedFeed({required this.cards, this.savedAt});

  final List<NewsCard> cards;
  final DateTime? savedAt;
}

/// Offline cache of the latest 20 cards per feed (all / each category),
/// stored as JSON in `shared_preferences`.
class NewsCache {
  const NewsCache();

  static const String keyPrefix = 'tvk_news_feed_v1_';

  static String _key(String? category) => '$keyPrefix${NewsCategories.feedKey(category)}';

  Future<void> save(String? category, List<NewsCard> cards) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'saved_at': DateTime.now().toUtc().toIso8601String(),
        'cards': cards.take(AppConfig.cacheCardLimit).map((card) => card.toJson()).toList(),
      });
      await prefs.setString(_key(category), payload);
    } catch (error) {
      debugPrint('Could not save news cache: $error');
    }
  }

  Future<CachedFeed?> load(String? category) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _decode(prefs.getString(_key(category)));
    } catch (error) {
      debugPrint('Could not read news cache: $error');
      return null;
    }
  }

  /// Searches every cached feed for a card with [id]. Used when a notification
  /// deep link arrives while offline.
  Future<NewsCard?> findById(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((key) => key.startsWith(keyPrefix)).toList();
      for (final key in keys) {
        final cached = _decode(prefs.getString(key));
        if (cached == null) continue;
        for (final card in cached.cards) {
          if (card.id == id) return card;
        }
      }
    } catch (error) {
      debugPrint('Could not search news cache: $error');
    }
    return null;
  }

  CachedFeed? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final rawCards = decoded['cards'];
      if (rawCards is! List) return null;

      final cards = <NewsCard>[];
      for (final entry in rawCards) {
        if (entry is Map) {
          cards.add(NewsCard.fromJson(Map<String, dynamic>.from(entry)));
        }
        if (cards.length >= AppConfig.cacheCardLimit) break;
      }
      final savedAt = DateTime.tryParse((decoded['saved_at'] ?? '').toString());
      return CachedFeed(cards: cards, savedAt: savedAt);
    } catch (error) {
      debugPrint('Ignoring corrupt news cache: $error');
      return null;
    }
  }
}
