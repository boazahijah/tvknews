import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/news_card.dart';

/// On-device "Saved stories" list. A saved card is stored in full, so it stays
/// readable offline even after the pipeline deletes it from Supabase (after
/// 7 days). Newest saved stories come first.
class SavedStoriesStore {
  const SavedStoriesStore._();

  static const String storageKey = 'tvk_news_saved_v1';
  static const int maxSaved = 200;

  static Future<List<NewsCard>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) return const <NewsCard>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <NewsCard>[];

      final cards = <NewsCard>[];
      final seen = <String>{};
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final rawCard = entry['card'];
        if (rawCard is! Map) continue;
        final card = NewsCard.fromJson(Map<String, dynamic>.from(rawCard));
        if (card.id.isEmpty || !seen.add(card.id)) continue;
        cards.add(card);
        if (cards.length >= maxSaved) break;
      }
      return cards;
    } catch (error) {
      debugPrint('Could not read saved stories: $error');
      return const <NewsCard>[];
    }
  }

  static Future<Set<String>> savedIds() async {
    final cards = await loadAll();
    return cards.map((card) => card.id).toSet();
  }

  static Future<bool> isSaved(String id) async {
    if (id.isEmpty) return false;
    final cards = await loadAll();
    return cards.any((card) => card.id == id);
  }

  /// Adds [card] when it is not saved yet, or removes it when it is.
  /// Returns the new saved state (`true` = saved).
  static Future<bool> toggle(NewsCard card) async {
    final current = (await loadAll()).toList();
    final index = current.indexWhere((entry) => entry.id == card.id);
    if (index >= 0) {
      current.removeAt(index);
      await _save(current);
      return false;
    }
    await _insert(current, card);
    return true;
  }

  /// Removes the story with [id] if present.
  static Future<void> remove(String id) async {
    final current = (await loadAll()).toList();
    final before = current.length;
    current.removeWhere((entry) => entry.id == id);
    if (current.length != before) await _save(current);
  }

  static Future<void> _insert(List<NewsCard> current, NewsCard card) async {
    current.removeWhere((entry) => entry.id == card.id);
    current.insert(0, card);
    if (current.length > maxSaved) {
      current.removeRange(maxSaved, current.length);
    }
    await _save(current);
  }

  static Future<void> _save(List<NewsCard> cards) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode([
        for (final card in cards)
          {
            'saved_at': DateTime.now().toUtc().toIso8601String(),
            'card': card.toJson(),
          },
      ]);
      await prefs.setString(storageKey, payload);
    } catch (error) {
      debugPrint('Could not save stories: $error');
    }
  }
}
