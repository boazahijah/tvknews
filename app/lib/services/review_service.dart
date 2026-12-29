import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks engaged readers to rate Arasiyal Seithi using Google Play's In-App Review
/// API. Google Play shows its own bottom card (1–5 stars + optional comment)
/// over the feed; submitting updates the Play Store rating without leaving the
/// app.
///
/// Guidelines followed (Google Play In-App Review API):
///  - no custom pre-prompt questions and no "rate us" button triggers it;
///  - only after the app has been opened on several different days and enough
///    stories have been read (defaults: 3 days, 8 stories);
///  - asked at most once every 30 days. Play does not tell apps whether the
///    user actually reviewed, so the cooldown applies either way and Play's
///    own quota hides the card if the user already reviewed;
///  - silent on failure and when Play's quota hides the card.
///
/// Testing on a Play-distributed build: the thresholds can be lowered with
/// `--dart-define=REVIEW_MIN_DAYS=1 --dart-define=REVIEW_MIN_CARDS=1` so the
/// card can be checked without waiting days. Production builds use the
/// defaults.
///
/// Google Play only shows the card for apps installed from the Play Store
/// (internal testing track, closed/open testing or production). On a
/// sideloaded APK the request completes without showing anything.
class ReviewService {
  const ReviewService._();

  static const int minDaysUsed = int.fromEnvironment('REVIEW_MIN_DAYS', defaultValue: 3);
  static const int minCardsRead = int.fromEnvironment('REVIEW_MIN_CARDS', defaultValue: 8);
  static const Duration cooldown = Duration(days: 30);

  static const String daysUsedKey = 'tvk_news_review_days_v1';
  static const String cardsReadKey = 'tvk_news_review_cards_v1';
  static const String lastAskedKey = 'tvk_news_review_last_asked_v1';

  static bool _asking = false;

  /// Records a launch by adding today's date to the list of days the app was
  /// opened. Multiple launches on the same day count once.
  static Future<void> recordSession({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _dayStamp(now ?? DateTime.now());
      final days = prefs.getStringList(daysUsedKey) ?? <String>[];
      if (days.contains(today)) return;
      days.add(today);
      // Only the count matters; keep the stored list short.
      final trimmed = days.length > 30 ? days.sublist(days.length - 30) : days;
      await prefs.setStringList(daysUsedKey, trimmed);
    } catch (error) {
      debugPrint('Could not record the review session: $error');
    }
  }

  /// Records one story read. The counter is capped so it never overflows.
  static Future<void> recordCardRead() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = prefs.getInt(cardsReadKey) ?? 0;
      if (count < 1000) {
        await prefs.setInt(cardsReadKey, count + 1);
      }
    } catch (error) {
      debugPrint('Could not record a card read for reviews: $error');
    }
  }

  /// Pure eligibility check: 3 different days, 8 stories, 30-day cooldown.
  static bool isEligible({
    required int daysUsed,
    required int cardsRead,
    DateTime? lastAsked,
    DateTime? now,
  }) {
    if (daysUsed < minDaysUsed || cardsRead < minCardsRead) return false;
    if (lastAsked == null) return true;
    return (now ?? DateTime.now()).difference(lastAsked) >= cooldown;
  }

  /// Asks Google Play to show the in-app review card when the reader is
  /// eligible. Returns true only when a request was actually sent to Play.
  static Future<bool> maybeAskForReview({DateTime? now}) async {
    if (_asking) return false;
    _asking = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final daysUsed = (prefs.getStringList(daysUsedKey) ?? const <String>[]).length;
      final cardsRead = prefs.getInt(cardsReadKey) ?? 0;
      final lastMs = prefs.getInt(lastAskedKey);
      final lastAsked = lastMs == null ? null : DateTime.fromMillisecondsSinceEpoch(lastMs);
      final current = now ?? DateTime.now();

      if (!isEligible(daysUsed: daysUsed, cardsRead: cardsRead, lastAsked: lastAsked, now: current)) {
        return false;
      }
      if (!Platform.isAndroid) return false;

      final review = InAppReview.instance;
      if (!await review.isAvailable()) {
        debugPrint('In-app review is not available on this device.');
        return false;
      }

      // Mark before showing so a silent failure (e.g. sideloaded install or
      // Play quota) still respects the cooldown.
      await prefs.setInt(lastAskedKey, current.millisecondsSinceEpoch);
      await review.requestReview();
      return true;
    } catch (error) {
      debugPrint('In-app review request failed: $error');
      return false;
    } finally {
      _asking = false;
    }
  }

  static String _dayStamp(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
