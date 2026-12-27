import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../services/analytics_service.dart';
import '../services/news_repository.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import '../widgets/ad_banner.dart';
import '../widgets/card_image.dart';
import '../widgets/category_pill.dart';
import '../widgets/status_view.dart';
import '../widgets/tvk_flag_stripe.dart';

/// Full-screen, in-app reading view of one card. Opened when the user taps a
/// push notification (`data.article_id` deep link) or programmatically with an
/// [NewsCard]. Nothing here sends the user to an external browser.
class CardDetailScreen extends StatefulWidget {
  CardDetailScreen({super.key, this.card, this.articleId, NewsRepository? repository})
      : assert(card != null || (articleId != null && articleId != '')),
        repository = repository ?? NewsRepository();

  final NewsCard? card;
  final String? articleId;
  final NewsRepository repository;

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

enum _DetailError { notFound, failed }

class _CardDetailScreenState extends State<CardDetailScreen> {
  NewsCard? _card;
  bool _loading = false;
  _DetailError? _error;
  bool _loggedView = false;

  @override
  void initState() {
    super.initState();
    _card = widget.card;
    if (_card == null) {
      _load();
    } else {
      _logViewed();
    }
  }

  Future<void> _load() async {
    final id = widget.articleId?.trim() ?? '';
    if (id.isEmpty) {
      setState(() => _error = _DetailError.notFound);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final card = await widget.repository.findCard(id);
      if (!mounted) return;
      setState(() {
        _card = card;
        _loading = false;
        _error = card == null ? _DetailError.notFound : null;
      });
      if (card != null) _logViewed();
    } catch (error) {
      debugPrint('Could not load article $id: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _DetailError.failed;
      });
    }
  }

  void _logViewed() {
    final card = _card;
    if (card == null || _loggedView) return;
    _loggedView = true;
    AnalyticsService.logCardViewed(card);
    AnalyticsService.logArticleOpened(card);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'செய்தி',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppTheme.ink),
        ),
        // Balance the back button so the title is centred on the screen.
        actions: const [SizedBox(width: 56)],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(TvkFlagStripe.defaultHeight),
          child: TvkFlagStripe(),
        ),
      ),
      body: _buildBody(),
      // Same 320x50 test banner as the home feed, pinned below the article.
      bottomNavigationBar: const AdBanner(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingView(message: 'செய்தி ஏற்றப்படுகிறது...');
    }
    final card = _card;
    if (card == null) {
      if (_error == _DetailError.notFound) {
        return const MessageView(
          icon: Icons.article_outlined,
          title: 'செய்தி கிடைக்கவில்லை',
          message: 'இந்தச் செய்தி நீக்கப்பட்டிருக்கலாம் அல்லது இப்போது கிடைக்கவில்லை.',
        );
      }
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'செய்தியை ஏற்ற முடியவில்லை',
        message: 'இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
        actionLabel: 'மீண்டும் முயற்சி',
        onAction: _load,
      );
    }
    return _DetailContent(card: card);
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.card});

  final NewsCard card;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.categoryColor(card.category);
    final source = card.sourceName.trim();
    final hasImage = card.hasImage;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: CardImage(
                      imageUrl: card.imageUrl!,
                      accent: accent,
                      placeholderLabel: NewsCategories.labelFor(card.category),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CategoryPill(category: card.category),
                  Text(
                    formatTamilRelativeTime(card.publishedAt),
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppTheme.muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                card.tamilHeadline,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  height: 1.42,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                card.tamilSummary,
                style: const TextStyle(fontSize: 16, height: 1.68, color: AppTheme.body),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.article_outlined, size: 18, color: AppTheme.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        source.isEmpty ? 'மூலம்: ${TamilTexts.appName}' : 'மூலம்: $source',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.ink),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatTamilDate(card.publishedAt),
                      style: const TextStyle(fontSize: 12.5, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.muted),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        TamilTexts.disclaimer,
                        style: TextStyle(fontSize: 12, height: 1.6, color: AppTheme.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
