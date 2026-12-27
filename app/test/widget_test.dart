import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvk_news/config/tamil_texts.dart';
import 'package:tvk_news/models/news_card.dart';
import 'package:tvk_news/models/news_category.dart';
import 'package:tvk_news/screens/card_detail_screen.dart';
import 'package:tvk_news/screens/home_screen.dart';
import 'package:tvk_news/screens/splash_screen.dart';
import 'package:tvk_news/screens/startup_gate.dart';
import 'package:tvk_news/services/news_repository.dart';
import 'package:tvk_news/services/review_service.dart';
import 'package:tvk_news/services/supabase_service.dart';
import 'package:tvk_news/services/tutorial_store.dart';
import 'package:tvk_news/theme/app_theme.dart';
import 'package:tvk_news/widgets/about_sheet.dart';
import 'package:tvk_news/widgets/ad_banner.dart';
import 'package:tvk_news/widgets/card_image.dart';
import 'package:tvk_news/widgets/category_bar.dart';
import 'package:tvk_news/widgets/news_card_view.dart';
import 'package:tvk_news/widgets/status_view.dart';
import 'package:tvk_news/widgets/swipe_tutorial.dart';
import 'package:tvk_news/widgets/tvk_flag_badge.dart';
import 'package:tvk_news/widgets/tvk_flag_stripe.dart';

NewsCard makeCard({String? imageUrl, String? summary}) => NewsCard(
      id: 'id-1',
      originalUrl: 'https://example.com/news/1',
      sourceName: 'Example News',
      category: NewsCategories.politicalReactions,
      tamilHeadline: 'தவெக அரசுக்கு எதிர்க்கட்சி கெடு',
      tamilSummary: summary ?? 'முதல் வரி.\nஇரண்டாம் வரி.',
      imageUrl: imageUrl,
      publishedAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
    );

NewsCard makeFeedCard(int i) => NewsCard(
      id: 'feed-$i',
      originalUrl: 'https://example.com/feed/$i',
      sourceName: 'Source $i',
      category: NewsCategories.partyNews,
      tamilHeadline: 'தலைப்பு $i',
      tamilSummary: 'செய்தி வரி ஒன்று $i.\nசெய்தி வரி இரண்டு $i.',
      publishedAt: DateTime.now().toUtc().subtract(Duration(minutes: i + 1)),
    );

Widget wrap(Widget child) => MaterialApp(theme: AppTheme.light, home: Scaffold(body: child));

void setPhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TutorialStore remembers that the swipe tutorial was already shown', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    expect(await TutorialStore.hasSeenSwipeTutorial(), isFalse);
    await TutorialStore.markSwipeTutorialSeen();
    expect(await TutorialStore.hasSeenSwipeTutorial(), isTrue);
  });

  group('ReviewService', () {
    test('eligibility needs 3 different days, 8 stories and respects the 30-day cooldown', () {
      final now = DateTime(2026, 12, 26);
      expect(ReviewService.cooldown, const Duration(days: 30));
      expect(ReviewService.isEligible(daysUsed: 2, cardsRead: 20, now: now), isFalse);
      expect(ReviewService.isEligible(daysUsed: 3, cardsRead: 7, now: now), isFalse);
      expect(ReviewService.isEligible(daysUsed: 3, cardsRead: 8, now: now), isTrue);
      expect(
        ReviewService.isEligible(
          daysUsed: 3,
          cardsRead: 8,
          lastAsked: now.subtract(const Duration(days: 29)),
          now: now,
        ),
        isFalse,
      );
      expect(
        ReviewService.isEligible(
          daysUsed: 3,
          cardsRead: 8,
          lastAsked: now.subtract(const Duration(days: 30)),
          now: now,
        ),
        isTrue,
      );
    });

    test('recordSession counts distinct days and recordCardRead increments the counter', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await ReviewService.recordSession(now: DateTime(2026, 12, 24, 8));
      await ReviewService.recordSession(now: DateTime(2026, 12, 24, 22)); // same day
      await ReviewService.recordSession(now: DateTime(2026, 12, 25));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(ReviewService.daysUsedKey), ['2026-12-24', '2026-12-25']);

      await ReviewService.recordCardRead();
      await ReviewService.recordCardRead();
      await ReviewService.recordCardRead();
      expect(prefs.getInt(ReviewService.cardsReadKey), 3);
    });

    test('maybeAskForReview stays silent while the reader is not eligible', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      expect(await ReviewService.maybeAskForReview(), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(ReviewService.lastAskedKey), isNull);
    });
  });

  test('App name is TVK Daily News everywhere it is shown', () {
    expect(TamilTexts.appName, 'TVK Daily News');
  });

  test('AppTheme is built on the TVK flag colours (red and yellow with warm neutrals)', () {
    final theme = AppTheme.light;
    expect(AppTheme.tvkRed, const Color(0xFFC1121F));
    expect(AppTheme.tvkYellow, const Color(0xFFFFC72C));
    // The app bar stays light so red photos and the flag badge stand out.
    expect(theme.appBarTheme.backgroundColor, AppTheme.surface);
    expect(theme.appBarTheme.foregroundColor, AppTheme.ink);
    expect(theme.colorScheme.primary, AppTheme.tvkRed);
    expect(theme.colorScheme.secondary, AppTheme.tvkYellow);
    expect(theme.scaffoldBackgroundColor, AppTheme.background);
    // Every category accent stays inside the warm red / maroon / gold family
    // (red channel dominates) and all eight remain distinguishable.
    final categories = <String>[
      NewsCategories.vijayPolitical,
      NewsCategories.partyNews,
      NewsCategories.officeBearers,
      NewsCategories.members,
      NewsCategories.eventsAndMeetings,
      NewsCategories.politicalReactions,
      NewsCategories.controversies,
      NewsCategories.importantAnnouncements,
    ];
    final accents = categories.map(AppTheme.categoryColor).toList();
    for (final colour in accents) {
      expect(colour.r, greaterThan(colour.b));
    }
    expect(accents.toSet(), hasLength(8));
  });

  testWidgets('TvkFlagBadge shows the bundled TVK flag artwork for the app bar title', (tester) async {
    await tester.pumpWidget(wrap(const Center(child: TvkFlagBadge())));
    expect(find.bySemanticsLabel('TVK கொடி'), findsOneWidget);
    final image = tester.widget<Image>(
      find.descendant(of: find.byType(TvkFlagBadge), matching: find.byType(Image)),
    );
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName, TvkFlagBadge.assetPath);
    expect(TvkFlagBadge.assetPath, 'assets/images/tvk_flag.png');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('TvkFlagStripe renders the red-yellow-red ribbon', (tester) async {
    await tester.pumpWidget(wrap(const SizedBox(width: 200, child: TvkFlagStripe())));
    final colours = tester
        .widgetList<ColoredBox>(
          find.descendant(of: find.byType(TvkFlagStripe), matching: find.byType(ColoredBox)),
        )
        .map((box) => box.color)
        .toList();
    expect(colours, [AppTheme.tvkRed, AppTheme.tvkYellow, AppTheme.tvkRed]);
  });

  testWidgets('NewsCardView shows image-free card with full headline, summary, category, source and date (no external link)', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      wrap(
        SizedBox(
          height: 640,
          width: 400,
          child: NewsCardView(card: makeCard()),
        ),
      ),
    );

    expect(find.text('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'), findsOneWidget);
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsOneWidget); // Tamil category pill
    expect(find.text('Example News'), findsOneWidget); // source
    // The complete summary is rendered in the card, line breaks included.
    expect(find.text('முதல் வரி.\nஇரண்டாம் வரி.'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    // Nothing sends the reader to an external browser any more.
    expect(find.text('மேலும் படிக்க'), findsNothing);
    expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);
    // No image_url => no image area and no placeholder.
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.newspaper_rounded), findsNothing);
  });

  testWidgets('NewsCardView scrolls vertically when the story is longer than the card', (tester) async {
    setPhoneSurface(tester);
    final longSummary = List.generate(14, (i) => 'இது செய்தியின் வரி எண் $i — முழு விவரமும் செயலிக்குள்ளேயே படிக்கக் கிடைக்கும்.').join('\n');
    await tester.pumpWidget(
      wrap(
        SizedBox(
          height: 560,
          width: 400,
          child: NewsCardView(card: makeCard(summary: longSummary)),
        ),
      ),
    );

    final scrollable = find.descendant(of: find.byType(NewsCardView), matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));

    await tester.drag(scrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    // The tail of the story (the source row) is reachable by scrolling.
    expect(find.text('Example News'), findsOneWidget);
  });

  testWidgets('NewsCardView with an image URL falls back to the placeholder when loading fails', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      wrap(
        SizedBox(
          height: 640,
          width: 400,
          child: NewsCardView(card: makeCard(imageUrl: 'https://example.invalid/image.jpg')),
        ),
      ),
    );
    // In widget tests HTTP images fail immediately; give the future a few frames.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    // Category label: once in the pill, once in the image placeholder.
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsNWidgets(2));
  });

  testWidgets('CardImage placeholder renders for an empty URL', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 300,
          height: 200,
          child: CardImage(
            imageUrl: '',
            accent: Color(0xFF1565C0),
            placeholderLabel: 'அரசியல் எதிர்வினைகள்',
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.newspaper_rounded), findsOneWidget);
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsOneWidget);
  });

  testWidgets('CategoryBar shows all nine Tamil filters and reports taps', (tester) async {
    tester.view.physicalSize = const Size(2400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    NewsCategoryOption? tapped;
    await tester.pumpWidget(wrap(CategoryBar(selected: null, onSelected: (option) => tapped = option)));

    for (final option in NewsCategories.filters) {
      expect(find.text(option.label), findsOneWidget);
    }
    await tester.tap(find.text('சர்ச்சைகள்'));
    expect(tapped?.category, NewsCategories.controversies);
    expect(tapped?.label, 'சர்ச்சைகள்');
  });

  testWidgets('AboutSheet shows the Tamil independence disclaimer', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const Scaffold(body: AboutSheet())));

    expect(find.text(TamilTexts.appName), findsOneWidget);
    expect(find.text('முக்கியக் குறிப்பு'), findsOneWidget);
    expect(find.text(TamilTexts.disclaimer), findsOneWidget);
    expect(TamilTexts.disclaimer, contains('சுயேச்சையான செய்தித் தொகுப்பாளர்'));
    expect(TamilTexts.disclaimer, contains('தமிழக வெற்றிக் கழகத்துடனோ'));
    expect(find.text('செய்திகள் எங்கிருந்து வருகின்றன?'), findsOneWidget);
  });

  testWidgets('CardDetailScreen renders the complete article in-app with the disclaimer and no browser button', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: CardDetailScreen(card: makeCard())));

    expect(find.text('செய்தி'), findsOneWidget);
    expect(find.text('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'), findsOneWidget);
    expect(find.text('முதல் வரி.\nஇரண்டாம் வரி.'), findsOneWidget);
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsOneWidget);
    expect(find.textContaining('மூலம்: Example News'), findsOneWidget);
    expect(find.text(TamilTexts.disclaimer), findsOneWidget);
    expect(find.text('முழு செய்தியைப் படிக்க'), findsNothing);
    expect(find.byIcon(Icons.open_in_new_rounded), findsNothing);
    // The article page (opened from a notification tap, too) carries the banner.
    expect(find.byType(AdBanner), findsOneWidget);
  });

  group('SwipeTutorialOverlay', () {
    testWidgets('animates the coach arrow and dismisses via the button or a tap', (tester) async {
      setPhoneSurface(tester);
      var dismissed = 0;
      var swipedNext = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SwipeTutorialOverlay(
              onDismiss: () => dismissed++,
              onSwipeNext: () => swipedNext++,
            ),
          ),
        ),
      );

      expect(find.text('இடதுபுறம் ஸ்வைப் செய்யவும்'), findsOneWidget);
      expect(find.text('அடுத்த செய்தியைப் படிக்க'), findsOneWidget);
      expect(find.text('புரிந்தது'), findsOneWidget);

      // The main coach arrow glides left as the animation plays.
      final mainArrow = find.byWidgetPredicate(
        (widget) => widget is Icon && widget.icon == Icons.arrow_back_rounded && widget.size == 46,
      );
      final startX = tester.getCenter(mainArrow).dx;
      await tester.pump(const Duration(milliseconds: 800));
      final midX = tester.getCenter(mainArrow).dx;
      expect((midX - startX).abs(), greaterThan(10));

      await tester.tap(find.text('புரிந்தது'));
      await tester.pump();
      expect(dismissed, 1);
      expect(swipedNext, 0);

      await tester.tapAt(const Offset(12, 12));
      await tester.pump();
      expect(dismissed, 2);

      // Cleanly dispose the repeating animation.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a left swipe dismisses the tutorial and asks for the next card', (tester) async {
      setPhoneSurface(tester);
      var dismissed = 0;
      var swipedNext = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SwipeTutorialOverlay(
              onDismiss: () => dismissed++,
              onSwipeNext: () => swipedNext++,
            ),
          ),
        ),
      );

      // A short, slow left drag is enough (no fling velocity required).
      await tester.timedDrag(
        find.byType(SwipeTutorialOverlay),
        const Offset(-100, 0),
        const Duration(seconds: 2),
      );
      await tester.pump();
      expect(swipedNext, 1);

      await tester.fling(find.byType(SwipeTutorialOverlay), const Offset(-220, 0), 900);
      await tester.pump();
      expect(swipedNext, 2);

      // A right swipe does not advance.
      await tester.fling(find.byType(SwipeTutorialOverlay), const Offset(220, 0), 900);
      await tester.pump();
      expect(swipedNext, 2);

      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Splash screen + startup gate', () {
    testWidgets('SplashScreen starts on the native colour, lifts the medallion and finishes once', (tester) async {
      setPhoneSurface(tester);
      var finished = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            duration: const Duration(milliseconds: 600),
            onFinished: () => finished++,
          ),
        ),
      );
      await tester.pump();

      final material = tester.widget<Material>(
        find.descendant(of: find.byType(SplashScreen), matching: find.byType(Material)).first,
      );
      expect(material.color, SplashScreen.background);
      expect(find.text('TVK Daily News'), findsOneWidget);
      expect(find.text(TamilTexts.appTagline), findsOneWidget);
      final medallion = find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/images/splash_medallion.png',
      );
      expect(medallion, findsOneWidget);

      // At t=0 the medallion sits exactly at the centre, like the native splash.
      expect(tester.getCenter(medallion).dx, closeTo(210, 0.5));
      expect(tester.getCenter(medallion).dy, closeTo(450, 0.5));

      // Halfway through, it has popped upward to make room for the title.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getCenter(medallion).dy, closeTo(450 - 64, 0.6));
      expect(finished, 0);

      await tester.pump(const Duration(milliseconds: 400));
      expect(finished, 1);
      await tester.pump(const Duration(milliseconds: 300));
      expect(finished, 1); // callback fires exactly once

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('StartupGate waits for both splash animation and bootstrap, then fades to HomeScreen', (tester) async {
      setPhoneSurface(tester);
      final boot = Completer<void>();
      var bootstrapCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StartupGate(
            bootstrap: () {
              bootstrapCalls++;
              return boot.future;
            },
            splashDuration: const Duration(milliseconds: 500),
            fadeDuration: const Duration(milliseconds: 100),
          ),
        ),
      );
      await tester.pump();
      expect(bootstrapCalls, 1);
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // The animation completes while bootstrap is still running: splash stays.
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // Bootstrap completes: HomeScreen mounts behind the splash, then fades in.
      boot.complete();
      await tester.pump(); // let the bootstrap future's continuation run
      await tester.pump(); // rebuild with HomeScreen + fade started
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SplashScreen), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('StartupGate honours the system reduce-motion setting', (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: StartupGate(
                bootstrap: () async {},
                splashDuration: const Duration(seconds: 5),
                fadeDuration: const Duration(milliseconds: 40),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('StartupGate still reveals HomeScreen if bootstrap throws', (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StartupGate(
            bootstrap: () async => throw StateError('boom'),
            splashDuration: const Duration(milliseconds: 100),
            fadeDuration: const Duration(milliseconds: 50),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('HomeScreen feed + tutorial', () {
    testWidgets('first launch shows the swipe tutorial once; a left swipe moves to the next card', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      SupabaseService.debugSetReady(true);
      addTearDown(() => SupabaseService.debugSetReady(false));
      setPhoneSurface(tester);

      final repo = NewsRepository(
        fetchCards: ({String? category, int limit = 20}) async => [makeFeedCard(1), makeFeedCard(2)],
      );
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: HomeScreen(repository: repo)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('தலைப்பு 1'), findsOneWidget);
      expect(find.byType(SwipeTutorialOverlay), findsOneWidget);
      expect(find.text('இடதுபுறம் ஸ்வைப் செய்யவும்'), findsOneWidget);
      // The tutorial is marked as seen as soon as it is shown.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(TutorialStore.swipeTutorialKey), isTrue);

      // Swiping left on the tutorial closes it and advances to the second card.
      await tester.fling(find.byType(SwipeTutorialOverlay), const Offset(-220, 0), 900);
      await tester.pumpAndSettle();
      expect(find.byType(SwipeTutorialOverlay), findsNothing);
      expect(find.text('தலைப்பு 2'), findsOneWidget);
    });

    testWidgets('returning users do not see the tutorial; horizontal swipe changes the card', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{TutorialStore.swipeTutorialKey: true});
      SupabaseService.debugSetReady(true);
      addTearDown(() => SupabaseService.debugSetReady(false));
      setPhoneSurface(tester);

      final repo = NewsRepository(
        fetchCards: ({String? category, int limit = 20}) async => [makeFeedCard(1), makeFeedCard(2)],
      );
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: HomeScreen(repository: repo)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(SwipeTutorialOverlay), findsNothing);
      expect(find.text('தலைப்பு 1'), findsOneWidget);
      // The TVK flag sits beside the app title, centred in the top bar.
      expect(find.byType(TvkFlagBadge), findsOneWidget);
      expect(find.text('TVK Daily News'), findsOneWidget);
      expect(find.byType(TvkFlagStripe), findsNWidgets(2)); // app bar + card
      final titleGroup = find.descendant(of: find.byType(AppBar), matching: find.byType(FittedBox));
      expect(tester.getCenter(titleGroup).dx, closeTo(210, 1)); // 420-wide test surface

      // Horizontal paging: drag left on the card to open the next story.
      await tester.drag(find.byType(PageView), const Offset(-340, 0));
      await tester.pumpAndSettle();
      expect(find.text('தலைப்பு 2'), findsOneWidget);
    });
  });

  testWidgets('MessageView action works and ConfigMissingView explains the dart-defines', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      wrap(
        MessageView(
          icon: Icons.cloud_off_rounded,
          title: 'செய்திகளை ஏற்ற முடியவில்லை',
          message: 'இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
          actionLabel: 'மீண்டும் முயற்சி',
          onAction: () => retried++,
        ),
      ),
    );
    await tester.tap(find.text('மீண்டும் முயற்சி'));
    expect(retried, 1);

    await tester.pumpWidget(wrap(const ConfigMissingView()));
    expect(find.text('செயலி இன்னும் அமைக்கப்படவில்லை'), findsOneWidget);
    final code = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(code.data, contains('--dart-define=SUPABASE_URL'));
    expect(code.data, contains('--dart-define=SUPABASE_ANON_KEY'));
  });
}
