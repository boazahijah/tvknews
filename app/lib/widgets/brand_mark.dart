import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../theme/app_theme.dart';

/// The original Arasiyal Seithi app mark (a fan of news cards with a gold
/// bookmark on a red gradient), shown beside the app name and in the About
/// sheet. It deliberately contains no party flag, party symbol, political
/// figure, government emblem or lettering.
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
