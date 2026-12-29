import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../services/analytics_service.dart';
import '../services/external_link.dart';
import '../services/news_repository.dart';
import '../services/saved_stories_store.dart';
import '../services/story_report_service.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import '../widgets/ad_banner.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/card_image.dart';
import '../widgets/category_pill.dart';
import '../widgets/official_source_links.dart';
import '../widgets/share_story_sheet.dart';
import '../widgets/status_view.dart';
import '../widgets/story_report_sheet.dart';
import '../widgets/brand_accent_bar.dart';

/// Full-screen, in-app reading view of one card. Opened when the user taps a
/// push notification (`data.article_id` deep link) or programmatically with a
/// [NewsCard]. Reading happens in-app; the original article link and the
/// official government source links open explicitly in the device browser.
///
/// The app bar offers sharing the story as a branded Tamil image card and
/// saving/removing it in the on-device saved list; below the story there is an
/// anonymous "தவறு தெரிவிக்க" (report a problem) action.
class CardDetailScreen extends StatefulWidget {
  CardDetailScreen({
    super.key,
    this.card,
    this.articleId,
    NewsRepository? repository,
    this.reportSubmitter,
    this.linkOpener,
  })  : assert(card != null || (articleId != null && articleId != '')),
        repository = repository ?? NewsRepository();

  final NewsCard? card;
  final String? articleId;
  final NewsRepository repository;

  /// Injectable report submitter (tests); defaults to [StoryReportService.submit].
  final StoryReportCallback? reportSubmitter;

  /// Injectable external-link opener (tests); defaults to `url_launcher`.
  final ExternalLinkOpener? linkOpener;

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

enum _DetailError { notFound, failed }

class _CardDetailScreenState extends State<CardDetailScreen> {
  NewsCard? _card;
  bool _loading = false;
  _DetailError? _error;
  bool _loggedView = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _card = widget.card;
    if (_card == null) {
      _load();
    } else {
      _logViewed();
      _syncSaved();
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
      if (card != null) {
        _logViewed();
        _syncSaved();
      }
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

  Future<void> _syncSaved() async {
    final card = _card;
    if (card == null) return;
    final saved = await SavedStoriesStore.isSaved(card.id);
    if (!mounted) return;
    setState(() => _saved = saved);
  }

  Future<void> _toggleSaved() async {
    final card = _card;
    if (card == null) return;
    final saved = await SavedStoriesStore.toggle(card);
    if (!mounted) return;
    setState(() => _saved = saved);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(saved ? 'சேமித்தவையில் சேர்க்கப்பட்டது' : 'சேமித்தவையிலிருந்து நீக்கப்பட்டது'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _share() {
    final card = _card;
    if (card == null) return;
    showShareStorySheet(context, card: card);
  }

  Future<void> _report() async {
    final card = _card;
    if (card == null) return;
    final submitted = await showStoryReportSheet(
      context,
      card: card,
      submit: widget.reportSubmitter,
    );
    if (!mounted || submitted != true) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('தவறு பதிவு செய்யப்பட்டது. நன்றி!'),
          duration: Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        // Balance the two trailing actions (96 + 8 = 104) so the title stays
        // centred on the screen.
        leadingWidth: 104,
        leading: canPop
            ? const Align(alignment: Alignment.centerLeft, child: BackButton())
            : const SizedBox.shrink(),
        title: Text(
          'செய்தி',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: AppTheme.inkOf(context),
          ),
        ),
        actions: [
          IconButton(
            onPressed: card == null ? null : _share,
            tooltip: 'படமாகப் பகிர்',
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            onPressed: card == null ? null : _toggleSaved,
            tooltip: _saved ? 'சேமித்தவையிலிருந்து நீக்கு' : 'சேமி',
            icon: Icon(_saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(BrandAccentBar.defaultHeight),
          child: BrandAccentBar(),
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
    return _DetailContent(card: card, onReport: _report, linkOpener: widget.linkOpener);
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.card, required this.onReport, this.linkOpener});

  final NewsCard card;
  final VoidCallback onReport;
  final ExternalLinkOpener? linkOpener;

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final accent = AppTheme.categoryColorOf(context, card.category);
    final ink = AppTheme.inkOf(context);
    final body = AppTheme.bodyOf(context);
    final muted = AppTheme.mutedOf(context);
    final surface = AppTheme.surfaceOf(context);
    final borderColor = AppTheme.borderOf(context);
    final source = card.sourceName.trim();
    // Data saver (text-only mode) skips the article image entirely.
    final hasImage = card.hasImage && !settings.dataSaver;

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
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                card.tamilHeadline,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  height: 1.42,
                  color: ink,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                card.tamilSummary,
                style: TextStyle(fontSize: 16, height: 1.68, color: body),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 8),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.article_outlined, size: 18, color: muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            source.isEmpty ? 'மூலம்: ${TamilTexts.appName}' : 'மூலம்: $source',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatTamilDate(card.publishedAt),
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ],
                    ),
                    if (card.originalUrl.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => openExternalLink(context, card.originalUrl, opener: linkOpener),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.open_in_new_rounded, size: 16, color: accent),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'மூலச் செய்தியைத் திற',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                    Text(
                                      card.originalUrl.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11.5, color: muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(Icons.info_outline_rounded, size: 16, color: muted),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            TamilTexts.disclaimer,
                            style: TextStyle(fontSize: 12, height: 1.6, color: muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, color: borderColor),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.account_balance_outlined, size: 14, color: muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'அரசு தொடர்பான தகவல்களுக்கான அதிகாரப்பூர்வ ஆதாரங்கள்:',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.5,
                              fontWeight: FontWeight.w700,
                              color: body,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    OfficialSourceLinks(
                      onOpen: (officialSource) =>
                          openExternalLink(context, officialSource.url, opener: linkOpener),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      TamilTexts.governmentDisclaimer,
                      style: TextStyle(fontSize: 12, height: 1.6, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onReport,
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('தவறு தெரிவிக்க'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: borderColor),
                  minimumSize: const Size.fromHeight(46),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
