import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Handles FCM messages received while the app is in the background or
/// terminated.
///
/// The pipeline sends `notification` + `data: {"article_id": ...}` messages, so
/// Android shows the notification itself (on channel `tvk_news`, created in
/// `MainActivity.kt`). A top-level handler still has to be registered for
/// firebase_messaging to deliver data messages correctly.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('Background FCM handler could not initialize Firebase: $error');
  }
}

/// Owns Firebase Messaging setup and exposes simple streams of `article_id`
/// values for notification taps (deep links) and foreground arrivals.
///
/// If Firebase is not configured yet (no `google-services.json`), [start]
/// quietly leaves [firebaseReady] false and the rest of the app works normally.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final StreamController<String> _openController = StreamController<String>.broadcast();
  final StreamController<String> _foregroundController = StreamController<String>.broadcast();
  final List<String> _pendingOpen = <String>[];

  bool _started = false;
  bool _firebaseReady = false;

  /// True when [Firebase.initializeApp] succeeded.
  bool get firebaseReady => _firebaseReady;

  /// Emits the `article_id` when the user taps a notification.
  Stream<String> get onOpenArticle => _openController.stream;

  /// Emits the `article_id` when a notification arrives while the app is open.
  Stream<String> get onForegroundArticle => _foregroundController.stream;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (error) {
      debugPrint('Firebase is not configured yet; push notifications and analytics are off. ($error)');
      _firebaseReady = false;
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Android 13+ / iOS: asks for notification permission (no-op below 13).
      final settings = await messaging.requestPermission(alert: true, badge: true, sound: true);
      debugPrint('Notification permission status: ${settings.authorizationStatus}');

      await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      await messaging.subscribeToTopic(AppConfig.fcmTopic);

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // App launched from a terminated state by tapping a notification.
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }
    } catch (error) {
      debugPrint('Push notification setup failed: $error');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final articleId = articleIdFromMessage(message);
    if (articleId == null) return;
    _foregroundController.add(articleId);
  }

  void _handleNotificationTap(RemoteMessage message) {
    final articleId = articleIdFromMessage(message);
    if (articleId == null) return;
    if (_openController.hasListener) {
      _openController.add(articleId);
    } else {
      _pendingOpen.add(articleId);
    }
  }

  /// Reads `data.article_id` from an FCM message, or null when absent/empty.
  static String? articleIdFromMessage(RemoteMessage message) {
    final raw = message.data['article_id'];
    if (raw == null) return null;
    final value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  /// Returns (and clears) an article id that arrived before any listener was
  /// attached, e.g. the initial notification tap on cold start.
  String? takePendingArticle() {
    if (_pendingOpen.isEmpty) return null;
    return _pendingOpen.removeAt(0);
  }
}
