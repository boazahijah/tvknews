import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/app_config.dart';
import '../services/ads_service.dart';

/// 320x50 AdMob banner pinned to the bottom of the home feed and the
/// full-screen article (`செய்தி`) page.
///
/// Uses Google's official test ad unit (see [AppConfig]) and collapses to zero
/// height when ads are disabled, not initialised, or fail to load.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    if (!AppConfig.showBannerAds || !AdsService.isInitialized) return;

    final banner = BannerAd(
      adUnitId: AppConfig.admobAndroidBannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) return;
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner ad failed to load (${error.code}): ${error.message}');
          if (!mounted) return;
          setState(() {
            _loaded = false;
            if (identical(_bannerAd, ad)) _bannerAd = null;
          });
          ad.dispose();
        },
      ),
    );
    _bannerAd = banner;
    banner.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _bannerAd;
    if (!AppConfig.showBannerAds || !_loaded || ad == null) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      child: SizedBox(
        height: AdSize.banner.height.toDouble(),
        child: Center(child: AdWidget(ad: ad)),
      ),
    );
  }
}
