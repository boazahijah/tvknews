import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvk_news/config/official_sources.dart';
import 'package:tvk_news/config/tamil_texts.dart';
import 'package:tvk_news/main.dart';
import 'package:tvk_news/models/app_settings.dart';
import 'package:tvk_news/models/news_card.dart';
import 'package:tvk_news/models/news_category.dart';
import 'package:tvk_news/models/story_report.dart';
import 'package:tvk_news/screens/card_detail_screen.dart';
import 'package:tvk_news/screens/home_screen.dart';
import 'package:tvk_news/screens/saved_stories_screen.dart';
import 'package:tvk_news/screens/splash_screen.dart';
import 'package:tvk_news/screens/startup_gate.dart';
import 'package:tvk_news/services/app_settings_store.dart';
import 'package:tvk_news/services/external_link.dart';
import 'package:tvk_news/services/news_repository.dart';
import 'package:tvk_news/services/review_service.dart';
import 'package:tvk_news/services/saved_stories_store.dart';
import 'package:tvk_news/services/supabase_service.dart';
import 'package:tvk_news/services/tutorial_store.dart';
import 'package:tvk_news/theme/app_theme.dart';
import 'package:tvk_news/widgets/about_sheet.dart';
import 'package:tvk_news/widgets/ad_banner.dart';
import 'package:tvk_news/widgets/app_settings_scope.dart';
import 'package:tvk_news/widgets/card_image.dart';
import 'package:tvk_news/widgets/category_bar.dart';
import 'package:tvk_news/widgets/news_card_view.dart';
import 'package:tvk_news/widgets/settings_sheet.dart';
import 'package:tvk_news/widgets/share_story_sheet.dart';
import 'package:tvk_news/widgets/status_view.dart';
import 'package:tvk_news/widgets/story_report_sheet.dart';
import 'package:tvk_news/widgets/story_share_card.dart';
import 'package:tvk_news/widgets/brand_accent_bar.dart';
import 'package:tvk_news/widgets/brand_mark.dart';
import 'package:tvk_news/widgets/swipe_tutorial.dart';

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

/// Resolves the [FilledButton] that renders [label] (works for `FilledButton.icon`,
/// whose runtime type is a private subclass).
FilledButton filledButtonWithLabel(WidgetTester tester, String label) => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );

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

  group('Saved stories', () {
    test('SavedStoriesStore adds newest first, removes and survives a reload', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      expect(await SavedStoriesStore.loadAll(), isEmpty);

      expect(await SavedStoriesStore.toggle(makeFeedCard(1)), isTrue);
      expect(await SavedStoriesStore.toggle(makeFeedCard(2)), isTrue);
      var cards = await SavedStoriesStore.loadAll();
      expect(cards.map((card) => card.id), ['feed-2', 'feed-1']);
      expect(await SavedStoriesStore.savedIds(), {'feed-1', 'feed-2'});
      expect(await SavedStoriesStore.isSaved('feed-1'), isTrue);

      // Saving the same story again removes it instead of duplicating it.
      expect(await SavedStoriesStore.toggle(makeFeedCard(1)), isFalse);
      cards = await SavedStoriesStore.loadAll();
      expect(cards.map((card) => card.id), ['feed-2']);

      await SavedStoriesStore.remove('feed-2');
      expect(await SavedStoriesStore.loadAll(), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SavedStoriesStore.storageKey), isNotNull);
    });
  });

  group('Reader settings (text size, dark mode, data saver)', () {
    test('AppSettings normalises text sizes and AppSettingsStore round-trips values', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      expect(await AppSettingsStore.load(), const AppSettings());
      expect(AppSettings.normalizeTextScale(null), 1.0);
      expect(AppSettings.normalizeTextScale(9.0), 1.3);
      expect(AppSettings.normalizeTextScale(1.14), 1.15);
      expect(AppSettings.labelForTextScale(1.3), 'மிகப் பெரியது');

      await AppSettingsStore.save(const AppSettings(textScale: 1.15, darkMode: true, dataSaver: true));
      expect(
        await AppSettingsStore.load(),
        const AppSettings(textScale: 1.15, darkMode: true, dataSaver: true),
      );
    });

    test('AppSettingsController notifies listeners and persists each change', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final controller = AppSettingsController();
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setTextScale(1.3);
      controller.setDarkMode(true);
      controller.setDataSaver(true);
      controller.setTextScale(1.3); // unchanged: no extra notification
      expect(notifications, 3);
      expect(controller.value, const AppSettings(textScale: 1.3, darkMode: true, dataSaver: true));
      const expected = AppSettings(textScale: 1.3, darkMode: true, dataSaver: true);
      var stored = await AppSettingsStore.load();
      for (var i = 0; i < 40 && stored != expected; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        stored = await AppSettingsStore.load();
      }
      expect(stored, expected);
    });

    test('AppTheme.dark is a readable warm dark theme built on the TVK colours', () {
      final dark = AppTheme.dark;
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppTheme.darkBackground);
      expect(dark.appBarTheme.backgroundColor, AppTheme.darkSurface);
      expect(dark.appBarTheme.titleTextStyle?.color, AppTheme.darkInk);
      expect(dark.colorScheme.primary, AppTheme.tvkRed);
      // Light Tamil text and accent icons keep strong contrast on the dark background.
      double contrast(Color a, Color b) {
        final la = a.computeLuminance();
        final lb = b.computeLuminance();
        final hi = la > lb ? la : lb;
        final lo = la > lb ? lb : la;
        return (hi + 0.05) / (lo + 0.05);
      }

      expect(contrast(AppTheme.darkInk, AppTheme.darkBackground), greaterThan(7));
      expect(contrast(AppTheme.darkMuted, AppTheme.darkBackground), greaterThan(4.5));
      expect(contrast(AppTheme.darkAccent, AppTheme.darkBackground), greaterThan(4.5));
    });

    testWidgets('SettingsSheet applies and saves size, dark mode and data saver immediately', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final controller = AppSettingsController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppSettingsScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: SettingsSheet(controller: controller)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('அமைப்புகள்'), findsOneWidget);
      await tester.tap(find.text('பெரியது'));
      await tester.pump();
      expect(controller.value.textScale, 1.15);

      await tester.ensureVisible(find.text('இருள் பயன்முறை'));
      await tester.tap(find.text('இருள் பயன்முறை'));
      await tester.pump();
      expect(controller.value.darkMode, isTrue);

      await tester.ensureVisible(find.text('உரை மட்டும் முறை'));
      await tester.tap(find.text('உரை மட்டும் முறை'));
      await tester.pump();
      expect(controller.value.dataSaver, isTrue);

      await tester.pump(const Duration(milliseconds: 50));
      expect(
        await AppSettingsStore.load(),
        const AppSettings(textScale: 1.15, darkMode: true, dataSaver: true),
      );
    });

    testWidgets('TvkNewsApp applies dark mode and text size, then updates live', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      setPhoneSurface(tester);
      final controller = AppSettingsController(initial: const AppSettings(textScale: 1.3, darkMode: true));
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        TvkNewsApp(
          controller: controller,
          bootstrap: () async {},
          splashDuration: const Duration(milliseconds: 50),
          fadeDuration: const Duration(milliseconds: 20),
        ),
      );
      await tester.pump();

      var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(app.darkTheme?.brightness, Brightness.dark);
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(StartupGate))),
        const TextScaler.linear(1.3),
      );

      controller.setDarkMode(false);
      controller.setTextScale(1.0);
      await tester.pump();
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(StartupGate))),
        const TextScaler.linear(1.0),
      );

      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  test('App name is Arasiyal Seithi everywhere it is shown (neutral, no party acronym)', () {
    expect(TamilTexts.appName, 'Arasiyal Seithi');
    expect(TamilTexts.appName.toLowerCase(), isNot(contains('tvk')));
    expect(TamilTexts.appName.toLowerCase(), isNot(contains('vijay')));
    expect(TamilTexts.appTagline, 'தவெக மற்றும் விஜய் செய்திகள்');
    expect(TamilTexts.appVersion, '1.0.2');
  });

  test('AppTheme is built on the brand colours (red and gold with warm neutrals)', () {
    final theme = AppTheme.light;
    expect(AppTheme.tvkRed, const Color(0xFFC1121F));
    expect(AppTheme.tvkYellow, const Color(0xFFFFC72C));
    // The app bar stays light so red photos and the brand mark stand out.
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

  testWidgets('BrandMark shows the original news-card app icon in the app bar', (tester) async {
    await tester.pumpWidget(wrap(const Center(child: BrandMark())));
    expect(find.bySemanticsLabel('Arasiyal Seithi சின்னம்'), findsOneWidget);
    final image = tester.widget<Image>(
      find.descendant(of: find.byType(BrandMark), matching: find.byType(Image)),
    );
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName, BrandMark.assetPath);
    expect(BrandMark.assetPath, 'assets/images/app_icon.png');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('BrandAccentBar renders the smooth red-to-gold gradient (not a striped flag ribbon)', (tester) async {
    await tester.pumpWidget(wrap(const SizedBox(width: 200, child: BrandAccentBar())));
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(BrandAccentBar), matching: find.byType(DecoratedBox)),
    );
    final decoration = box.decoration as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.colors, [AppTheme.tvkRedDark, AppTheme.tvkRed, AppTheme.tvkYellow]);
    expect(gradient.stops, [0.0, 0.55, 1.0]);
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

  testWidgets('NewsCardView hides the image in data saver mode and reports bookmark/share taps', (tester) async {
    setPhoneSurface(tester);
    final controller = AppSettingsController(initial: const AppSettings(dataSaver: true));
    addTearDown(controller.dispose);
    var savedTaps = 0;
    var shareTaps = 0;

    await tester.pumpWidget(
      AppSettingsScope(
        controller: controller,
        child: wrap(
          SizedBox(
            height: 640,
            width: 400,
            child: NewsCardView(
              card: makeCard(imageUrl: 'https://example.invalid/image.jpg'),
              onToggleSaved: () => savedTaps++,
              onShare: () => shareTaps++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Text-only mode: no network image and no placeholder for the hidden image.
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.newspaper_rounded), findsNothing);
    await tester.tap(find.byIcon(Icons.share_rounded));
    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    await tester.pump();
    expect(shareTaps, 1);
    expect(savedTaps, 1);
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

  testWidgets('AboutSheet shows the Tamil independence disclaimer and official source links', (tester) async {
    setPhoneSurface(tester);
    final opened = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AboutSheet(
            linkOpener: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      ),
    );

    expect(find.text(TamilTexts.appName), findsOneWidget);
    expect(find.text('முக்கியக் குறிப்பு'), findsOneWidget);
    expect(find.text(TamilTexts.disclaimer), findsOneWidget);
    expect(TamilTexts.disclaimer, contains('சுயேச்சையான செய்தித் தொகுப்பாளர்'));
    expect(TamilTexts.disclaimer, contains('தமிழக வெற்றிக் கழகத்துடனோ'));
    expect(TamilTexts.disclaimer, contains('தமிழ்நாடு அரசு'));
    expect(TamilTexts.disclaimer, contains('இந்திய அரசு'));
    expect(TamilTexts.disclaimer, contains('எந்த அரசு அமைப்பு'));
    expect(find.text('செய்திகள் எங்கிருந்து வருகின்றன?'), findsOneWidget);
    // Government-information disclaimer + official source links with visible domains.
    expect(find.text('அரசு தொடர்பான தகவல்கள் & ஆதாரங்கள்'), findsOneWidget);
    expect(find.text(TamilTexts.governmentDisclaimer), findsOneWidget);
    expect(TamilTexts.governmentDisclaimer, contains('பிரதிநிதித்துவப்படுத்தவில்லை'));
    for (final source in OfficialSources.all) {
      final chip = find.text('${source.label} · ${source.domain}');
      await tester.ensureVisible(chip);
      expect(chip, findsOneWidget);
    }
    final indiaChip = find.text(
      '${OfficialSources.governmentOfIndia.label} · ${OfficialSources.governmentOfIndia.domain}',
    );
    await tester.ensureVisible(indiaChip);
    await tester.tap(indiaChip);
    await tester.pump();
    expect(opened.map((uri) => uri.toString()), contains('https://www.india.gov.in/'));
  });

  testWidgets('CardDetailScreen renders the article in-app with source links, official sources and disclaimers',
      (tester) async {
    setPhoneSurface(tester);
    final opened = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CardDetailScreen(
          card: makeCard(),
          linkOpener: (uri) async {
            opened.add(uri);
            return true;
          },
        ),
      ),
    );

    expect(find.text('செய்தி'), findsOneWidget);
    expect(find.text('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'), findsOneWidget);
    expect(find.text('முதல் வரி.\nஇரண்டாம் வரி.'), findsOneWidget);
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsOneWidget);
    expect(find.textContaining('மூலம்: Example News'), findsOneWidget);
    expect(find.text(TamilTexts.disclaimer), findsOneWidget);
    expect(find.byIcon(Icons.open_in_new_rounded), findsWidgets);
    // The article page (opened from a notification tap, too) carries the banner.
    expect(find.byType(AdBanner), findsOneWidget);
    // Share and save actions live in the app bar, balanced by the back button.
    expect(find.byIcon(Icons.ios_share_rounded), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
    // Anonymous problem-report action sits below the disclaimer.
    expect(find.text('தவறு தெரிவிக்க'), findsOneWidget);

    // The original source link is visible (URL shown) and opens in the browser.
    expect(find.text('மூலச் செய்தியைத் திற'), findsOneWidget);
    expect(find.text('https://example.com/news/1'), findsOneWidget);
    await tester.ensureVisible(find.text('மூலச் செய்தியைத் திற'));
    await tester.tap(find.text('மூலச் செய்தியைத் திற'));
    await tester.pump();
    expect(opened.map((uri) => uri.toString()), contains('https://example.com/news/1'));

    // Official government sources + non-affiliation disclaimer are on the page.
    expect(find.text('அரசு தொடர்பான தகவல்களுக்கான அதிகாரப்பூர்வ ஆதாரங்கள்:'), findsOneWidget);
    expect(find.text(TamilTexts.governmentDisclaimer), findsOneWidget);
    final pibChip = find.text('${OfficialSources.pib.label} · ${OfficialSources.pib.domain}');
    await tester.ensureVisible(pibChip);
    expect(pibChip, findsOneWidget);
    await tester.tap(pibChip);
    await tester.pump();
    expect(opened.map((uri) => uri.toString()), contains('https://pib.gov.in/'));
  });

  group('External source links', () {
    test('OfficialSources lists only valid https official government portals', () {
      expect(OfficialSources.all, isNotEmpty);
      for (final source in OfficialSources.all) {
        final uri = parseExternalUri(source.url);
        expect(uri, isNotNull, reason: source.url);
        expect(uri!.scheme, 'https');
        expect(uri.host, source.domain);
        expect(uri.host, anyOf(endsWith('.gov.in'), endsWith('.in')));
        expect(source.label.trim(), isNotEmpty);
      }
    });

    testWidgets('openExternalLink shows a Tamil retry message when the browser cannot open a link',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => openExternalLink(
                  context,
                  'https://www.india.gov.in/',
                  opener: (_) async => false,
                ),
                child: const Text('open link'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open link'));
      await tester.pumpAndSettle();
      expect(
        find.text('இணைப்பைத் திறக்க முடியவில்லை. இணையத்தைச் சரிபார்க்கவும்.'),
        findsOneWidget,
      );
      // Non-http(s) links are rejected before any browser launch.
      expect(parseExternalUri('javascript:alert(1)'), isNull);
      expect(parseExternalUri('example.com/no-scheme'), isNull);
      expect(parseExternalUri('https://www.india.gov.in/')?.host, 'www.india.gov.in');
    });
  });

  testWidgets('CardDetailScreen saves/unsaves a story and opens the image share sheet', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    setPhoneSurface(tester);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: CardDetailScreen(card: makeCard())));
    await tester.pump();

    await tester.tap(find.byTooltip('சேமி'));
    await tester.pumpAndSettle();
    expect(await SavedStoriesStore.isSaved('id-1'), isTrue);
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('படமாகப் பகிர்'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareStorySheet), findsOneWidget);
    expect(find.byType(StoryShareCard), findsOneWidget);
    expect(find.text('செய்தியைப் பகிரவும்'), findsOneWidget);

    // Close the sheet and remove the saved story again.
    await tester.tap(find.byTooltip('மூடு'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('சேமித்தவையிலிருந்து நீக்கு'));
    await tester.pumpAndSettle();
    expect(await SavedStoriesStore.isSaved('id-1'), isFalse);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
  });

  testWidgets('ShareStorySheet exports a 1080x1350 PNG with the headline and Tamil caption', (tester) async {
    setPhoneSurface(tester);
    Uint8List? sharedBytes;
    String? sharedFileName;
    String? sharedText;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  showShareStorySheet(
                    context,
                    card: makeCard(),
                    share: ({
                      required Uint8List imageBytes,
                      required String fileName,
                      required String text,
                      Rect? sharePositionOrigin,
                    }) async {
                      sharedBytes = imageBytes;
                      sharedFileName = fileName;
                      sharedText = text;
                    },
                  );
                },
                child: const Text('open share'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open share'));
    await tester.pumpAndSettle();
    expect(find.byType(StoryShareCard), findsOneWidget);
    expect(find.text('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'), findsOneWidget);

    await tester.tap(find.text('படமாகப் பகிர்'));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 40 && sharedBytes == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();

    expect(sharedBytes, isNotNull);
    final bytes = sharedBytes!;
    expect(bytes.sublist(0, 8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    final header = ByteData.sublistView(bytes, 16, 24);
    expect(header.getUint32(0), 1080);
    expect(header.getUint32(4), 1350);
    expect(sharedFileName, 'arasiyal_seithi_id-1.png');
    expect(sharedText, contains('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'));
    expect(sharedText, contains('முதல் வரி.\nஇரண்டாம் வரி.'));
    expect(sharedText, contains(TamilTexts.appName));
    expect(sharedText, contains('தவெக மற்றும் விஜய் செய்திகளுக்கு'));
  });

  group('Story reports (தவறு தெரிவிக்க)', () {
    test('StoryReport maps the selected reason, snapshot and optional note', () {
      final card = makeCard();
      final keys = StoryReportReason.values.map((r) => r.key).toSet();
      expect(keys, {'summary_error', 'wrong_media', 'offensive', 'other'});
      expect(
        StoryReportReason.values.every((r) => r.label.trim().isNotEmpty),
        isTrue,
      );

      final withoutNote = StoryReport(card: card, reason: StoryReportReason.wrongMedia, details: '   ');
      expect(withoutNote.toJson(), {
        'article_id': 'id-1',
        'article_headline': card.tamilHeadline,
        'article_url': card.originalUrl,
        'reason': 'wrong_media',
      });

      final withNote = StoryReport(
        card: card,
        reason: StoryReportReason.summaryError,
        details: '  தலைப்பில் பிழை உள்ளது  ',
      );
      expect(withNote.toJson()['reason'], 'summary_error');
      expect(withNote.toJson()['details'], 'தலைப்பில் பிழை உள்ளது');
      expect(StoryReport.maxDetailsLength, 500);
    });

    testWidgets('StoryReportSheet submits the chosen reason and note, then closes with true', (tester) async {
      setPhoneSurface(tester);
      StoryReport? submitted;
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    showStoryReportSheet(
                      context,
                      card: makeCard(),
                      submit: (report) async => submitted = report,
                    ).then((value) => result = value);
                  },
                  child: const Text('open report'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open report'));
      await tester.pumpAndSettle();
      expect(find.byType(StoryReportSheet), findsOneWidget);
      expect(find.text('என்ன தவறு?'), findsOneWidget);
      // No reason chosen yet → the send button is disabled.
      expect(filledButtonWithLabel(tester, 'அனுப்பு').onPressed, isNull);

      await tester.tap(find.text(StoryReportReason.summaryError.label));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'தலைப்பில் பிழை உள்ளது');
      await tester.ensureVisible(find.text('அனுப்பு'));
      await tester.tap(find.text('அனுப்பு'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.card.id, 'id-1');
      expect(submitted!.reason, StoryReportReason.summaryError);
      expect(submitted!.details, 'தலைப்பில் பிழை உள்ளது');
      expect(submitted!.toJson().containsKey('user_email'), isFalse);
      expect(result, isTrue);
      expect(find.byType(StoryReportSheet), findsNothing);
    });

    testWidgets('StoryReportSheet keeps the sheet open with a Tamil retry message when sending fails', (tester) async {
      setPhoneSurface(tester);
      var attempts = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: StoryReportSheet(
              card: makeCard(),
              submit: (_) async {
                attempts++;
                throw Exception('offline');
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text(StoryReportReason.other.label));
      await tester.pump();
      await tester.ensureVisible(find.text('அனுப்பு'));
      await tester.tap(find.text('அனுப்பு'));
      await tester.pumpAndSettle();

      expect(attempts, 1);
      expect(find.byType(StoryReportSheet), findsOneWidget);
      expect(
        find.text('இப்போது அனுப்ப முடியவில்லை. இணையத்தைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.'),
        findsOneWidget,
      );
      // The button is usable again for a retry.
      expect(filledButtonWithLabel(tester, 'அனுப்பு').onPressed, isNotNull);
    });

    testWidgets('CardDetailScreen reports a story from the button under the disclaimer', (tester) async {
      setPhoneSurface(tester);
      StoryReport? submitted;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CardDetailScreen(
            card: makeCard(),
            reportSubmitter: (report) async => submitted = report,
          ),
        ),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('தவறு தெரிவிக்க'));
      await tester.tap(find.text('தவறு தெரிவிக்க'));
      await tester.pumpAndSettle();
      expect(find.byType(StoryReportSheet), findsOneWidget);

      await tester.tap(find.text(StoryReportReason.offensive.label));
      await tester.pump();
      await tester.ensureVisible(find.text('அனுப்பு'));
      await tester.tap(find.text('அனுப்பு'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.card.id, 'id-1');
      expect(submitted!.reason, StoryReportReason.offensive);
      expect(find.byType(StoryReportSheet), findsNothing);
      expect(find.text('தவறு பதிவு செய்யப்பட்டது. நன்றி!'), findsOneWidget);
    });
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
    testWidgets('SplashScreen starts on the native colour, lifts the brand mark and finishes once', (tester) async {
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
      expect(find.text('Arasiyal Seithi'), findsOneWidget);
      expect(find.text(TamilTexts.appTagline), findsOneWidget);
      final mark = find.descendant(of: find.byType(BrandMark), matching: find.byType(Image));
      expect(mark, findsOneWidget);
      expect(BrandMark.assetPath, 'assets/images/app_icon.png');

      // At t=0 the app mark sits exactly at the centre, like the native splash.
      expect(tester.getCenter(mark).dx, closeTo(210, 0.5));
      expect(tester.getCenter(mark).dy, closeTo(450, 0.5));

      // Halfway through, it has popped upward to make room for the title.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getCenter(mark).dy, closeTo(450 - 64, 0.6));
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

  group('SavedStoriesScreen', () {
    testWidgets('lists saved stories, removes one with undo and shows an empty state afterwards', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await SavedStoriesStore.toggle(makeFeedCard(1));
      await SavedStoriesStore.toggle(makeFeedCard(2));
      setPhoneSurface(tester);

      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const SavedStoriesScreen()));
      await tester.pump();
      await tester.pump();

      expect(find.text('சேமித்தவை'), findsOneWidget);
      expect(find.text('தலைப்பு 1'), findsOneWidget);
      expect(find.text('தலைப்பு 2'), findsOneWidget);
      expect(find.textContaining('2 செய்திகள் சேமிக்கப்பட்டுள்ளன'), findsOneWidget);

      final newestTile = find.byKey(const ValueKey<String>('saved-feed-2'));
      await tester.tap(
        find.descendant(of: newestTile, matching: find.byIcon(Icons.bookmark_rounded)),
      );
      await tester.pumpAndSettle();
      expect(find.text('தலைப்பு 2'), findsNothing);
      expect(find.text('தலைப்பு 1'), findsOneWidget);
      expect(await SavedStoriesStore.savedIds(), {'feed-1'});

      // Undo restores the removed story.
      await tester.tap(find.text('மீண்டும் சேர்'));
      await tester.pumpAndSettle();
      expect(find.text('தலைப்பு 2'), findsOneWidget);
      expect(await SavedStoriesStore.savedIds(), {'feed-1', 'feed-2'});

      // Removing every story shows the friendly empty state.
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey<String>('saved-feed-2')),
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey<String>('saved-feed-1')),
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('சேமித்த செய்திகள் இல்லை'), findsOneWidget);
      expect(await SavedStoriesStore.loadAll(), isEmpty);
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
      // The original brand mark sits beside the app title, centred in the top bar.
      expect(find.byType(BrandMark), findsOneWidget);
      expect(find.text('Arasiyal Seithi'), findsOneWidget);
      expect(find.byType(BrandAccentBar), findsNWidgets(2)); // app bar + card
      final titleGroup = find.descendant(of: find.byType(AppBar), matching: find.byType(FittedBox));
      expect(tester.getCenter(titleGroup).dx, closeTo(210, 1)); // 420-wide test surface

      // Horizontal paging: drag left on the card to open the next story.
      await tester.drag(find.byType(PageView), const Offset(-340, 0));
      await tester.pumpAndSettle();
      expect(find.text('தலைப்பு 2'), findsOneWidget);
    });

    testWidgets('a feed card can be bookmarked and opened from the saved-stories list', (tester) async {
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

      expect(find.byTooltip('அமைப்புகள்'), findsOneWidget);
      expect(find.byTooltip('சேமித்தவை'), findsOneWidget);
      await tester.tap(find.byTooltip('சேமி'));
      await tester.pumpAndSettle();
      expect(await SavedStoriesStore.savedIds(), {'feed-1'});
      expect(find.text('சேமித்தவையில் சேர்க்கப்பட்டது'), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

      await tester.tap(find.byTooltip('சேமித்தவை'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedStoriesScreen), findsOneWidget);
      expect(find.text('தலைப்பு 1'), findsOneWidget);
      expect(find.textContaining('1 செய்திகள் சேமிக்கப்பட்டுள்ளன'), findsOneWidget);
    });

    testWidgets('the tune button opens reader settings and data saver shows the text-only notice', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{TutorialStore.swipeTutorialKey: true});
      SupabaseService.debugSetReady(true);
      addTearDown(() => SupabaseService.debugSetReady(false));
      setPhoneSurface(tester);

      final controller = AppSettingsController();
      addTearDown(controller.dispose);
      final repo = NewsRepository(
        fetchCards: ({String? category, int limit = 20}) async => [makeFeedCard(1), makeFeedCard(2)],
      );
      await tester.pumpWidget(
        AppSettingsScope(
          controller: controller,
          child: MaterialApp(theme: AppTheme.light, home: HomeScreen(repository: repo)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byTooltip('அமைப்புகள்'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsSheet), findsOneWidget);

      await tester.ensureVisible(find.text('உரை மட்டும் முறை'));
      await tester.tap(find.text('உரை மட்டும் முறை'));
      await tester.pumpAndSettle();
      expect(controller.value.dataSaver, isTrue);

      await tester.tap(find.byTooltip('மூடு'));
      await tester.pumpAndSettle();
      expect(find.text('டேட்டா சேவர்: படங்கள் இல்லாமல் உரை மட்டும்'), findsOneWidget);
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
