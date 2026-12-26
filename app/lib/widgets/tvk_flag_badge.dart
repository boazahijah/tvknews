import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small rendition of the TVK flag — red bands top and bottom, yellow band in
/// the middle with the maroon Vaagai medallion — shown beside the app title.
class TvkFlagBadge extends StatelessWidget {
  const TvkFlagBadge({super.key, this.width = 42, this.height = 28});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'TVK கொடி',
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: const _TvkFlagPainter()),
      ),
    );
  }
}

class _TvkFlagPainter extends CustomPainter {
  const _TvkFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final radius = Radius.circular(h * 0.18);
    final flag = RRect.fromRectAndRadius(Offset.zero & size, radius);

    canvas.save();
    canvas.clipRRect(flag);

    // Red – yellow – red bands of the TVK flag.
    final bandHeight = h / 3;
    final redPaint = Paint()..color = AppTheme.tvkRed;
    final yellowPaint = Paint()..color = AppTheme.tvkYellow;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, bandHeight), redPaint);
    canvas.drawRect(Rect.fromLTWH(0, bandHeight, w, bandHeight), yellowPaint);
    canvas.drawRect(Rect.fromLTWH(0, bandHeight * 2, w, bandHeight), redPaint);

    // Maroon medallion with a gold rim, centred on the yellow band.
    final centre = Offset(w / 2, h / 2);
    final medallion = h * 0.27;
    canvas.drawCircle(centre, medallion, Paint()..color = AppTheme.tvkRedDark);
    canvas.drawCircle(
      centre,
      medallion * 0.82,
      Paint()
        ..color = AppTheme.tvkYellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.045,
    );

    // The real flag has 28 stars around the flower; at badge size a ring of
    // gold dots keeps the same reading.
    final starPaint = Paint()..color = AppTheme.tvkYellow;
    for (var i = 0; i < 10; i++) {
      final angle = (math.pi * 2 / 10) * i;
      final offset = Offset(
        centre.dx + math.cos(angle) * medallion * 0.58,
        centre.dy + math.sin(angle) * medallion * 0.58,
      );
      canvas.drawCircle(offset, h * 0.024, starPaint);
    }

    // Stylised Vaagai flower: five gold stamens fanning out from the base.
    final flowerBase = Offset(centre.dx, centre.dy + medallion * 0.36);
    final stamenPaint = Paint()
      ..color = AppTheme.tvkYellow
      ..strokeWidth = h * 0.04
      ..strokeCap = StrokeCap.round;
    for (final angle in const [-0.95, -0.48, 0.0, 0.48, 0.95]) {
      final tip = Offset(
        flowerBase.dx + math.sin(angle) * medallion * 0.9,
        flowerBase.dy - math.cos(angle) * medallion * 0.95,
      );
      canvas.drawLine(flowerBase, tip, stamenPaint);
    }
    canvas.drawCircle(flowerBase, h * 0.05, starPaint);

    canvas.restore();

    // Thin outline so the badge reads on any background.
    canvas.drawRRect(
      flag.deflate(0.5),
      Paint()
        ..color = AppTheme.tvkRedDark.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _TvkFlagPainter oldDelegate) => false;
}
