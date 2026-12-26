import 'package:flutter/material.dart';

import '../models/news_card.dart';
import '../models/news_category.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import 'card_image.dart';
import 'category_pill.dart';

/// One Inshorts-style swipe card: optional full-width image, category + time,
/// bold Tamil headline, Tamil summary (ellipsised to fit) and a link to the
/// original article on the publisher's site.
class NewsCardView extends StatelessWidget {
  const NewsCardView({
    super.key,
    required this.card,
    required this.onOpenArticle,
    this.showSwipeHint = false,
  });

  final NewsCard card;
  final VoidCallback onOpenArticle;

  /// Shows the "swipe up for next" hint (used on the first card only).
  final bool showSwipeHint;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.categoryColor(card.category);
    final categoryLabel = NewsCategories.labelFor(card.category);
    final sourceName = card.sourceName.trim();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final imageHeight = (constraints.maxHeight * 0.36).clamp(150.0, 250.0);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (card.hasImage)
                      SizedBox(
                        height: imageHeight,
                        child: CardImage(
                          imageUrl: card.imageUrl!,
                          accent: accent,
                          placeholderLabel: categoryLabel,
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(18, card.hasImage ? 14 : 22, 18, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                CategoryPill(category: card.category),
                                Text(
                                  formatTamilRelativeTime(card.publishedAt),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 11),
                            Text(
                              card.tamilHeadline,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                height: 1.42,
                                color: AppTheme.ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: Text(
                                card.tamilSummary,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.62,
                                  color: AppTheme.body,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 10, 8),
                      child: Row(
                        children: [
                          const Icon(Icons.article_outlined, size: 17, color: AppTheme.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              sourceName.isEmpty ? 'TVK News' : sourceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: onOpenArticle,
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('மேலும் படிக்க'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 38),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (showSwipeHint)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.keyboard_arrow_up_rounded, size: 17, color: AppTheme.muted),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                'மேலே ஸ்வைப் செய்து அடுத்த செய்தியைப் படிக்கவும்',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.muted.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
