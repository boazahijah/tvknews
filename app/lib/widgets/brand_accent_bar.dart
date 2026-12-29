import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Thin smooth red-to-gold accent bar used under app bars, at the top of each
/// news card and on the share card. It is a continuous gradient — not a striped
/// flag ribbon — matching the original brand mark's palette.
class BrandAccentBar extends StatelessWidget {
  const BrandAccentBar({super.key, this.height = defaultHeight});

  static const double defaultHeight = 4;

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              AppTheme.tvkRedDark,
              AppTheme.tvkRed,
              AppTheme.tvkYellow,
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
      ),
    );
  }
}
