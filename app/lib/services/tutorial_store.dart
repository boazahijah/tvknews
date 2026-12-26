import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the one-time animated swipe tutorial has already been
/// shown on this device.
class TutorialStore {
  const TutorialStore._();

  static const String swipeTutorialKey = 'tvk_news_swipe_tutorial_seen_v1';

  static Future<bool> hasSeenSwipeTutorial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(swipeTutorialKey) ?? false;
    } catch (error) {
      debugPrint('Could not read the tutorial flag: $error');
      return false;
    }
  }

  static Future<void> markSwipeTutorialSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(swipeTutorialKey, true);
    } catch (error) {
      debugPrint('Could not save the tutorial flag: $error');
    }
  }
}
