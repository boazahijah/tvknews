import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../theme/app_theme.dart';

/// The Arasiyal Seithi app mark — the supplied stylised leader illustration on
/// a red-and-gold backdrop — shown beside the app name, in the About sheet,
/// on the splash and on the share card.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 38});

  static const String assetPath = 'assets/images/app_icon.png';

  /// Square edge length in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    return Semantics(
      image: true,
      label: '${TamilTexts.appName} சின்னம்',
      child: Container(
        width: size,
        height: size,
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppTheme.tvkRedDark.withValues(alpha: 0.20)),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
