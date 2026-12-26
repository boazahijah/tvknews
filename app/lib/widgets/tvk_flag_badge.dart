import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The actual TVK flag artwork — red bands top and bottom, yellow band with
/// the two elephants and the Vaagai medallion — shown beside the app title and
/// in the About sheet.
///
/// The image is the public-domain (CC0) flag file from Wikimedia Commons,
/// bundled at `assets/images/tvk_flag.png`.
class TvkFlagBadge extends StatelessWidget {
  const TvkFlagBadge({super.key, this.width = 48, this.height = 32});

  static const String assetPath = 'assets/images/tvk_flag.png';

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height * 0.18);
    return Semantics(
      image: true,
      label: 'TVK கொடி',
      child: Container(
        width: width,
        height: height,
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppTheme.tvkRedDark.withValues(alpha: 0.28)),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}
