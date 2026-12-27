import 'dart:async';

import 'package:flutter/material.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../models/news_category.dart';
import '../services/analytics_service.dart';
import '../services/news_repository.dart';
import '../services/notification_service.dart';
import '../services/review_service.dart';
import '../services/saved_stories_store.dart';
import '../services/supabase_service.dart';
import '../services/tutorial_store.dart';
import '../theme/app_theme.dart';
import '../widgets/about_sheet.dart';
import '../widgets/ad_banner.dart';
import '../widgets/app_settings_scope.dart';
import '../widgets/category_bar.dart';
import '../widgets/news_card_view.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/share_story_sheet.dart';
import '../widgets/status_view.dart';
import '../widgets/swipe_tutorial.dart';
import '../widgets/tvk_flag_badge.dart';
import '../widgets/tvk_flag_stripe.dart';
import 'card_detail_screen.dart';
import 'saved_stories_screen.dart';

/// Inshorts-style horizontal swipe feed with Tamil category filters.
///
/// Each card is self-contained (image, headline and the full Tamil summary are
/// read in-app; long summaries scroll vertically inside the card). Swiping
/// left/right moves between stories. A one-time animated tutorial teaches the
/// horizontal swipe on first launch.
///
/// The app bar leads to "சேமித்தவை" (saved stories); each card can be
/// bookmarked or shared as a branded Tamil image card, and the tune button
/// beside the categories opens reader settings (text size, dark mode, data
/// saver).
class HomeScreen extends StatefulWidget {
  HomeScreen({super.key, NewsRepository? repository}) : repository = repository ?? NewsRepository();

  final NewsRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  StreamSubscription<String>? _openSubscription;
  StreamSubscription<String>? _foregroundSubscription;

  List<NewsCard> _cards = const <NewsCard>[];
  Set<String> _savedIds = <String>{};
  String? _selectedCategory;
  bool _loading = true;
  bool _refreshing = false;
  bool _fromCache = false;
  bool _loadFailed = false;
  bool _showTutorial = false;
  bool _tutorialOffered = false;
  int _loadToken = 0;
  int _currentPage = 0;
  String? _lastLoggedCardId;
  bool _reviewRequestedThisSession = false;

  @override
  void initState() {
    super.initState();
    _openSubscription =
        NotificationService.instance.onOpenArticle.listen((id) => unawaited(_openArticleById(id)));
    _foregroundSubscription = NotificationService.instance.onForegroundArticle.listen(_showForegroundNotice);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = NotificationService.instance.takePendingArticle();
      if (pending != null) {
        unawaited(_openArticleById(pending));
      }
    });
    unawaited(_loadSavedIds());
    if (SupabaseService.isReady) {
      _loadFeed();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _openSubscription?.cancel();
    _foregroundSubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  // -- data --------------------------------------------------------------------

  Future<void> _loadSavedIds() async {
    final ids = await SavedStoriesStore.savedIds();
    if (!mounted) return;
    setState(() => _savedIds = ids);
  }

  Future<void> _loadFeed({bool refresh = false}) async {
    final token = ++_loadToken;
    final category = _selectedCategory;

    setState(() {
      if (refresh && _cards.isNotEmpty) {
        _refreshing = true;
      } else {
        _loading = true;
      }
      _loadFailed = false;
    });

    try {
      final result = await widget.repository.loadFeed(category);
      if (!mounted || token != _loadToken) return;
      _resetToFirstPage();
      setState(() {
        _cards = result.cards;
        _fromCache = result.fromCache;
        _loading = false;
        _refreshing = false;
        _loadFailed = false;
        _lastLoggedCardId = null;
        if (result.cards.length < 2) _showTutorial = false;
      });
      _logCardViewed(0);
      _maybeShowTutorial();
    } catch (error) {
      debugPrint('Feed load failed (${category ?? 'all'}): $error');
      if (!mounted || token != _loadToken) return;
      final hasCards = _cards.isNotEmpty;
      setState(() {
        _loading = false;
        _refreshing = false;
        if (!hasCards) {
          _loadFailed = true;
          _fromCache = false;
          _showTutorial = false;
        }
      });
      if (hasCards) {
        _showSnackBar('புதிய செய்திகளை ஏற்ற முடியவில்லை');
      }
    }
  }

  void _onRefresh() {
    if (!SupabaseService.isReady || _loading || _refreshing) return;
    unawaited(_loadSavedIds());
    _loadFeed(refresh: _cards.isNotEmpty);
  }

  void _onCategorySelected(NewsCategoryOption option) {
    if (option.category == _selectedCategory) return;
    _resetToFirstPage();
    setState(() {
      _selectedCategory = option.category;
      _cards = const <NewsCard>[];
      _fromCache = false;
      _loadFailed = false;
      _loading = true;
      _refreshing = false;
      _showTutorial = false;
      _lastLoggedCardId = null;
    });
    _loadFeed();
  }

  void _resetToFirstPage() {
    _currentPage = 0;
    if (!_pageController.hasClients) return;
    try {
      _pageController.jumpToPage(0);
    } catch (error) {
      debugPrint('Could not reset the feed position: $error');
    }
  }

  void _onPageChanged(int index) {
    _currentPage = index;
    if (_showTutorial) {
      setState(() => _showTutorial = false);
    }
    _logCardViewed(index);
  }

  void _logCardViewed(int index) {
    if (index < 0 || index >= _cards.length) return;
    final card = _cards[index];
    if (_lastLoggedCardId == card.id) return;
    _lastLoggedCardId = card.id;
    AnalyticsService.logCardViewed(card);
    unawaited(_trackReadAndMaybeReview());
  }

  // -- in-app review -------------------------------------------------------------

  Future<void> _trackReadAndMaybeReview() async {
    // Count the story first so the very read that crosses the threshold can
    // trigger the review card.
    await ReviewService.recordCardRead();
    if (_reviewRequestedThisSession || _showTutorial) return;
    final asked = await ReviewService.maybeAskForReview();
    if (asked) _reviewRequestedThisSession = true;
  }

  // -- first-run tutorial --------------------------------------------------------

  Future<void> _maybeShowTutorial() async {
    if (_tutorialOffered || _showTutorial || _cards.length < 2) return;
    _tutorialOffered = true;
    final seen = await TutorialStore.hasSeenSwipeTutorial();
    if (!mounted || seen || _showTutorial || _cards.length < 2) return;
    setState(() => _showTutorial = true);
    await TutorialStore.markSwipeTutorialSeen();
  }

  void _dismissTutorial() {
    if (!_showTutorial) return;
    setState(() => _showTutorial = false);
  }

  void _onTutorialSwipeNext() {
    _dismissTutorial();
    if (!_pageController.hasClients || _currentPage >= _cards.length - 1) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  // -- saved stories / sharing / settings ---------------------------------------

  Future<void> _toggleSaved(NewsCard card) async {
    final saved = await SavedStoriesStore.toggle(card);
    if (!mounted) return;
    setState(() {
      final next = _savedIds.toSet();
      if (saved) {
        next.add(card.id);
      } else {
        next.remove(card.id);
      }
      _savedIds = next;
    });
    _showSnackBar(
      saved ? 'சேமித்தவையில் சேர்க்கப்பட்டது' : 'சேமித்தவையிலிருந்து நீக்கப்பட்டது',
      actionLabel: saved ? 'பார்க்க' : null,
      onAction: saved ? () => unawaited(_openSavedStories()) : null,
    );
  }

  Future<void> _openSavedStories() async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SavedStoriesScreen()),
    );
    if (!mounted) return;
    await _loadSavedIds();
  }

  void _openShare(NewsCard card) {
    showShareStorySheet(context, card: card);
  }

  Future<void> _showSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      builder: (context) => const SettingsSheet(),
    );
  }

  // -- notifications -----------------------------------------------------------

  Future<void> _openArticleById(String articleId) async {
    final id = articleId.trim();
    if (!mounted || id.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => CardDetailScreen(articleId: id, repository: widget.repository),
      ),
    );
    if (!mounted) return;
    // The article may have been saved or unsaved from the reader.
    await _loadSavedIds();
  }

  void _showForegroundNotice(String articleId) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('புதிய செய்தி வந்துள்ளது'),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(label: 'படிக்க', onPressed: () => unawaited(_openArticleById(articleId))),
      ),
    );
  }

  void _showSnackBar(String message, {String? actionLabel, VoidCallback? onAction}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: (actionLabel != null && onAction != null)
              ? SnackBarAction(label: actionLabel, onPressed: onAction)
              : null,
        ),
      );
  }

  void _showAbout() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
      builder: (context) => const AboutSheet(),
    );
  }

  // -- UI ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final accent = AppTheme.accentOf(context);
    final ink = AppTheme.inkOf(context);
    final tutorialVisible = _showTutorial &&
        _cards.length > 1 &&
        SupabaseService.isReady &&
        !_loading;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        centerTitle: true,
        titleSpacing: 0,
        // Reserve the same width on both sides of the title: the saved-stories
        // button on the left and the two trailing icon buttons on the right,
        // so the flag + title group sits in the true centre of the bar.
        leadingWidth: 100,
        leading: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: IconButton(
              onPressed: _openSavedStories,
              tooltip: 'சேமித்தவை',
              icon: Badge.count(
                count: _savedIds.length,
                isLabelVisible: _savedIds.isNotEmpty,
                backgroundColor: AppTheme.tvkRed,
                textColor: Colors.white,
                child: const Icon(Icons.bookmarks_rounded),
              ),
            ),
          ),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TvkFlagBadge(width: 50, height: 34),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'TVK', style: TextStyle(color: accent)),
                        const TextSpan(text: ' Daily News'),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 19.5,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    TamilTexts.appTagline,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentDarkOf(context).withValues(alpha: 0.95),
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(TvkFlagStripe.defaultHeight),
          child: TvkFlagStripe(),
        ),
        actions: [
          IconButton(
            onPressed: (_loading || _refreshing) ? null : _onRefresh,
            tooltip: 'புதுப்பிக்க',
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            onPressed: _showAbout,
            tooltip: 'செயலி பற்றி',
            icon: const Icon(Icons.info_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CategoryBar(selected: _selectedCategory, onSelected: _onCategorySelected),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: IconButton(
                        onPressed: _showSettings,
                        tooltip: 'அமைப்புகள்',
                        icon: Icon(Icons.tune_rounded, color: accent),
                      ),
                    ),
                  ],
                ),
                if (_fromCache && _cards.isNotEmpty) const _CachedNotice(),
                if (settings.dataSaver && _cards.isNotEmpty) const _DataSaverNotice(),
                if (_refreshing) const LinearProgressIndicator(minHeight: 2),
                Expanded(child: _buildBody()),
              ],
            ),
            if (tutorialVisible)
              Positioned.fill(
                child: SwipeTutorialOverlay(
                  onDismiss: _dismissTutorial,
                  onSwipeNext: _onTutorialSwipeNext,
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: const AdBanner(),
    );
  }

  Widget _buildBody() {
    if (!SupabaseService.isReady) {
      return const ConfigMissingView();
    }
    if (_loading && _cards.isEmpty) {
      return const LoadingView();
    }
    if (_cards.isEmpty) {
      if (_loadFailed) {
        return MessageView(
          icon: Icons.cloud_off_rounded,
          title: 'செய்திகளை ஏற்ற முடியவில்லை',
          message: 'இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
          actionLabel: 'மீண்டும் முயற்சி',
          onAction: _onRefresh,
        );
      }
      return MessageView(
        icon: Icons.newspaper_rounded,
        title: 'இப்போது செய்திகள் எதுவும் இல்லை',
        message: 'சிறிது நேரம் கழித்து மீண்டும் புதுப்பிக்கவும்.',
        actionLabel: 'புதுப்பிக்க',
        onAction: _onRefresh,
      );
    }

    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      itemCount: _cards.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        final card = _cards[index];
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: NewsCardView(
            key: ValueKey<String>(card.id),
            card: card,
            isSaved: _savedIds.contains(card.id),
            onToggleSaved: () => unawaited(_toggleSaved(card)),
            onShare: () => _openShare(card),
          ),
        );
      },
    );
  }
}

class _CachedNotice extends StatelessWidget {
  const _CachedNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cachedBackgroundOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cachedBorderOf(context)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 16, color: AppTheme.cachedTextOf(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'இணைய இணைப்பு இல்லை — சேமித்த செய்திகள் காட்டப்படுகின்றன',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.cachedTextOf(context),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DataSaverNotice extends StatelessWidget {
  const _DataSaverNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.accentSoftOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.accentOf(context).withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.data_saver_on_rounded, size: 16, color: AppTheme.accentOf(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'டேட்டா சேவர்: படங்கள் இல்லாமல் உரை மட்டும்',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.accentDarkOf(context),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
