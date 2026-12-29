import 'dart:async';

import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../services/saved_stories_store.dart';
import '../theme/app_theme.dart';
import '../utils/tamil_time.dart';
import '../widgets/ad_banner.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/card_image.dart';
import '../widgets/category_pill.dart';
import '../widgets/status_view.dart';
import '../widgets/brand_accent_bar.dart';
import 'card_detail_screen.dart';

/// "சேமித்தவை" — the reader's on-device saved stories. Saved cards stay here
/// offline and keep working after the pipeline removes them from Supabase.
class SavedStoriesScreen extends StatefulWidget {
  const SavedStoriesScreen({super.key});

  @override
  State<SavedStoriesScreen> createState() => _SavedStoriesScreenState();
}

class _SavedStoriesScreenState extends State<SavedStoriesScreen> {
  List<NewsCard> _cards = const <NewsCard>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cards = await SavedStoriesStore.loadAll();
    if (!mounted) return;
    setState(() {
      _cards = cards;
      _loading = false;
    });
  }

  Future<void> _open(NewsCard card) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CardDetailScreen(card: card)),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _remove(NewsCard card) async {
    setState(() {
      _cards = _cards.where((entry) => entry.id != card.id).toList(growable: false);
    });
    await SavedStoriesStore.remove(card.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('சேமித்தவையிலிருந்து நீக்கப்பட்டது'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'மீண்டும் சேர்',
          onPressed: () {
            unawaited(_undoRemove(card));
          },
        ),
      ),
    );
  }

  Future<void> _undoRemove(NewsCard card) async {
    await SavedStoriesStore.toggle(card);
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'சேமித்தவை',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppTheme.inkOf(context)),
        ),
        actions: const [SizedBox(width: 56)],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(BrandAccentBar.defaultHeight),
          child: BrandAccentBar(),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: const AdBanner(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingView(message: 'சேமித்த செய்திகள் ஏற்றப்படுகின்றன...');
    }
    if (_cards.isEmpty) {
      return const MessageView(
        icon: Icons.bookmark_border_rounded,
        title: 'சேமித்த செய்திகள் இல்லை',
        message: 'ஒரு செய்தியைத் திறந்து, மேலே உள்ள புக்மார்க் சின்னத்தைத் தட்டினால் அது இங்கே சேமிக்கப்படும். '
            'இணையம் இல்லாத போதும் இவற்றைப் படிக்கலாம்.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      itemCount: _cards.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) return _SavedHeader(count: _cards.length);
        final card = _cards[index - 1];
        return _SavedStoryTile(
          key: ValueKey<String>('saved-${card.id}'),
          card: card,
          onTap: () => _open(card),
          onRemove: () => _remove(card),
        );
      },
    );
  }
}

class _SavedHeader extends StatelessWidget {
  const _SavedHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.cachedBackgroundOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cachedBorderOf(context)),
      ),
      child: Row(
        children: [
          Icon(Icons.offline_pin_rounded, size: 17, color: AppTheme.cachedTextOf(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$count செய்திகள் சேமிக்கப்பட்டுள்ளன — இணையம் இல்லாமலும் படிக்கலாம்',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppTheme.cachedTextOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedStoryTile extends StatelessWidget {
  const _SavedStoryTile({
    super.key,
    required this.card,
    required this.onTap,
    required this.onRemove,
  });

  final NewsCard card;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final showImage = card.hasImage && !settings.dataSaver;
    final accent = AppTheme.categoryColorOf(context, card.category);
    final ink = AppTheme.inkOf(context);
    final muted = AppTheme.mutedOf(context);
    final source = card.sourceName.trim();

    return Material(
      color: AppTheme.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.borderOf(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 96,
                    height: 108,
                    child: CardImage(
                      imageUrl: card.imageUrl!,
                      accent: accent,
                      placeholderLabel: NewsCategories.labelFor(card.category),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: CategoryPill(category: card.category),
                          ),
                        ),
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: IconButton(
                            onPressed: onRemove,
                            tooltip: 'சேமித்தவையிலிருந்து நீக்கு',
                            padding: EdgeInsets.zero,
                            iconSize: 21,
                            icon: Icon(Icons.bookmark_rounded, color: AppTheme.accentOf(context)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      card.tamilHeadline,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${source.isEmpty ? TamilTexts.appName : source} • ${formatTamilDate(card.publishedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: muted,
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
