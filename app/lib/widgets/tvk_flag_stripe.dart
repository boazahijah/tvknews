import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Thin red–yellow–red ribbon echoing the TVK flag, used under the app bar and
/// at the top of each news card.
class TvkFlagStripe extends StatelessWidget {
  const TvkFlagStripe({super.key, this.height = defaultHeight});

  static const double defaultHeight = 6;

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: ColoredBox(color: AppTheme.tvkRed)),
          Expanded(flex: 5, child: ColoredBox(color: AppTheme.tvkYellow)),
          Expanded(flex: 3, child: ColoredBox(color: AppTheme.tvkRed)),
        ],
      ),
    );
  }
}
