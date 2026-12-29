import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import 'app_settings_scope.dart';
import 'card_image.dart';
import 'category_pill.dart';
import 'brand_accent_bar.dart';

/// One self-contained Inshorts-style news card: the article's own image (when
/// present and data saver is off), category + relative time, the bold Tamil
/// headline, the complete Tamil summary and the source + date — everything is
/// read inside the app.
///
/// Long summaries scroll vertically inside the card, while the parent
/// horizontal [PageView] handles swiping to the next/previous story.
class NewsCardView extends StatelessWidget {
  const NewsCardView({
    super.key,
    required this.card,
    this.isSaved = false,
    this.onToggleSaved,
    this.onShare,
  });

  final NewsCard card;

  /// Whether this story is already in the reader's saved list.
  final bool isSaved;

  /// Called when the bookmark button is tapped. The button is hidden when null.
  final VoidCallback? onToggleSaved;

  /// Called when the share button is tapped. The button is hidden when null.
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final accent = AppTheme.categoryColorOf(context, card.category);
    final categoryLabel = NewsCategories.labelFor(card.category);
    final sourceName = card.sourceName.trim();
    final ink = AppTheme.inkOf(context);
    final body = AppTheme.bodyOf(context);
    final muted = AppTheme.mutedOf(context);
    // Data saver (text-only mode) skips the article image entirely.
    final showImage = card.hasImage && !settings.dataSaver;
    final hasActions = onShare != null || onToggleSaved != null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.surfaceOf(context),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppTheme.cardShadowOf(context),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final imageHeight = (constraints.maxHeight * 0.34).clamp(150.0, 240.0);
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const BrandAccentBar(height: 4),
                      if (showImage)
                        SizedBox(
                          height: imageHeight,
                          child: CardImage(
                            imageUrl: card.imageUrl!,
                            accent: accent,
                            placeholderLabel: categoryLabel,
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(18, showImage ? 14 : 22, 18, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(top: hasActions ? 5 : 0),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        CategoryPill(category: card.category),
                                        Text(
                                          formatTamilRelativeTime(card.publishedAt),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (hasActions)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (onShare != null)
                                        _CardActionButton(
                                          icon: Icons.share_rounded,
                                          tooltip: 'படமாகப் பகிர்',
                                          color: muted,
                                          onPressed: onShare!,
                                        ),
                                      if (onToggleSaved != null)
                                        _CardActionButton(
                                          icon: isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                          tooltip: isSaved ? 'சேமித்தவையிலிருந்து நீக்கு' : 'சேமி',
                                          color: isSaved ? AppTheme.accentOf(context) : muted,
                                          onPressed: onToggleSaved!,
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              card.tamilHeadline,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                height: 1.42,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              card.tamilSummary,
                              style: TextStyle(
                                fontSize: 15.5,
                                height: 1.66,
                                color: body,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(Icons.article_outlined, size: 17, color: muted),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    sourceName.isEmpty ? TamilTexts.appName : sourceName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: muted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatTamilDate(card.publishedAt),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 21, color: color),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
    );
  }
}
