import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/news_card.dart';
import 'news_cache.dart';
import 'supabase_service.dart';

class FeedResult {
  const FeedResult({required this.cards, required this.fromCache, this.savedAt});

  final List<NewsCard> cards;

  /// True when the network fetch failed and cached cards are being shown.
  final bool fromCache;

  final DateTime? savedAt;
}

typedef CardsFetcher = Future<List<NewsCard>> Function({String? category, int limit});
typedef CardByIdFetcher = Future<NewsCard?> Function(String id);

/// Loads feeds from Supabase with a transparent "network first, cache fallback"
/// strategy. The fetchers are injectable so tests can run without Supabase.
class NewsRepository {
  NewsRepository({
    NewsCache? cache,
    CardsFetcher? fetchCards,
    CardByIdFetcher? fetchCardById,
  })  : _cache = cache ?? const NewsCache(),
        _fetchCards = fetchCards ?? SupabaseService.fetchCards,
        _fetchCardById = fetchCardById ?? SupabaseService.fetchCardById;

  final NewsCache _cache;
  final CardsFetcher _fetchCards;
  final CardByIdFetcher _fetchCardById;

  /// Fetches the newest 20 cards for [category] (or all categories when null).
  /// On network/server failure, falls back to the cached feed when available.
  Future<FeedResult> loadFeed(String? category) async {
    final cached = await _cache.load(category);
    try {
      final fresh = await _fetchCards(category: category, limit: AppConfig.feedFetchLimit);
      if (fresh.isNotEmpty) {
        await _cache.save(category, fresh);
      }
      return FeedResult(cards: fresh, fromCache: false, savedAt: DateTime.now().toUtc());
    } catch (error) {
      if (cached != null && cached.cards.isNotEmpty) {
        debugPrint('Using cached feed (${category ?? 'all'}) after fetch failure: $error');
        return FeedResult(cards: cached.cards, fromCache: true, savedAt: cached.savedAt);
      }
      rethrow;
    }
  }

  /// Resolves a notification's `article_id` to a card. Tries Supabase first,
  /// then every cached feed. Returns null when the card does not exist.
  Future<NewsCard?> findCard(String id) async {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return null;

    Object? networkError;
    StackTrace? networkStack;
    try {
      final card = await _fetchCardById(trimmed);
      if (card != null) return card;
    } catch (error, stack) {
      networkError = error;
      networkStack = stack;
    }

    final cached = await _cache.findById(trimmed);
    if (cached != null) return cached;
    if (networkError != null) {
      Error.throwWithStackTrace(networkError, networkStack!);
    }
    return null;
  }
}
