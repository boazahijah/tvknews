import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import 'card_image.dart';
import 'category_pill.dart';
import 'tvk_flag_stripe.dart';

/// One self-contained Inshorts-style news card: the article's own image (when
/// present), category + relative time, the bold Tamil headline, the complete
/// Tamil summary and the source + date — everything is read inside the app.
///
/// Long summaries scroll vertically inside the card, while the parent
/// horizontal [PageView] handles swiping to the next/previous story.
class NewsCardView extends StatelessWidget {
  const NewsCardView({super.key, required this.card});

  final NewsCard card;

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
                color: AppTheme.tvkRedDark.withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, 7),
              ),
            ],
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
                      const TvkFlagStripe(height: 5),
                      if (card.hasImage)
                        SizedBox(
                          height: imageHeight,
                          child: CardImage(
                            imageUrl: card.imageUrl!,
                            accent: accent,
                            placeholderLabel: categoryLabel,
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(18, card.hasImage ? 14 : 22, 18, 14),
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
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 11),
                            Text(
                              card.tamilHeadline,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                height: 1.42,
                                color: AppTheme.ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              card.tamilSummary,
                              style: const TextStyle(
                                fontSize: 15.5,
                                height: 1.66,
                                color: AppTheme.body,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(Icons.article_outlined, size: 17, color: AppTheme.muted),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    sourceName.isEmpty ? TamilTexts.appName : sourceName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatTamilDate(card.publishedAt),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.muted,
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
