import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import 'brand_accent_bar.dart';
import 'brand_mark.dart';

/// The branded Tamil story card shared as a PNG image (360×450 logical pixels,
/// rendered at 3× = 1080×1350 for WhatsApp / Status / Instagram).
///
/// It deliberately uses the fixed light brand palette and never loads network
/// images, so the exported image is always crisp, readable and quick to make.
class StoryShareCard extends StatelessWidget {
  const StoryShareCard({super.key, required this.card});

  static const Size logicalSize = Size(360, 450);
  static const double capturePixelRatio = 3.0;

  final NewsCard card;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.categoryColor(card.category);
    final categoryLabel = NewsCategories.labelFor(card.category);
    final sourceName = card.sourceName.trim();

    return SizedBox(
      width: logicalSize.width,
      height: logicalSize.height,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8EF), Color(0xFFFFEED4)],
          ),
        ),
        child: Stack(
          children: [
            // Soft brand-coloured circles behind the story text.
            Positioned(
              right: -46,
              top: 92,
              child: Container(
                width: 164,
                height: 164,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.tvkYellow.withValues(alpha: 0.22),
                ),
              ),
            ),
            Positioned(
              left: -56,
              bottom: 40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.tvkRed.withValues(alpha: 0.07),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _ShareHeader(),
                const BrandAccentBar(height: 5),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  categoryLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatTamilRelativeTime(card.publishedAt),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.tamilHeadline,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 19.5,
                                  fontWeight: FontWeight.w800,
                                  height: 1.4,
                                  color: AppTheme.ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: Text(
                                  card.tamilSummary,
                                  maxLines: 20,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.8,
                                    height: 1.62,
                                    color: AppTheme.body,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.tvkYellowBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.article_outlined, size: 14, color: AppTheme.muted),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  sourceName.isEmpty ? 'மூலம்: ${TamilTexts.appName}' : 'மூலம்: $sourceName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                    color: AppTheme.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatTamilDate(card.publishedAt),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const BrandAccentBar(height: 6),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareHeader extends StatelessWidget {
  const _ShareHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFCB1C2A), Color(0xFF8A0E1B)],
        ),
      ),
      child: Row(
        children: [
          const BrandMark(size: 38),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TamilTexts.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    height: 1.16,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 1),
                // Scale down just enough when the longer tagline shares the
                // row with the "தமிழ் செய்தி" pill instead of clipping it.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    TamilTexts.appTagline,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: AppTheme.tvkYellow,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.34)),
            ),
            child: const Text(
              'தமிழ் செய்தி',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
