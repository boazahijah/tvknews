import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/app_config.dart';

/// Initialises the Google Mobile Ads SDK once at startup.
class AdsService {
  const AdsService._();

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static Future<void> initialize() async {
    if (!AppConfig.showBannerAds) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (error) {
      debugPrint('AdMob initialization failed; banner ads are disabled: $error');
      _initialized = false;
    }
  }
}
