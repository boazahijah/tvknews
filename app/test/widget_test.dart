import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvk_news/config/tamil_texts.dart';
import 'package:tvk_news/models/news_card.dart';
import 'package:tvk_news/models/news_category.dart';
import 'package:tvk_news/screens/card_detail_screen.dart';
import 'package:tvk_news/theme/app_theme.dart';
import 'package:tvk_news/widgets/about_sheet.dart';
import 'package:tvk_news/widgets/card_image.dart';
import 'package:tvk_news/widgets/category_bar.dart';
import 'package:tvk_news/widgets/news_card_view.dart';
import 'package:tvk_news/widgets/status_view.dart';

NewsCard makeCard({String? imageUrl}) => NewsCard(
      id: 'id-1',
      originalUrl: 'https://example.com/news/1',
      sourceName: 'Example News',
      category: NewsCategories.politicalReactions,
      tamilHeadline: 'தவெக அரசுக்கு எதிர்க்கட்சி கெடு',
      tamilSummary: 'முதல் வரி.\nஇரண்டாம் வரி.',
      imageUrl: imageUrl,
      publishedAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
    );

Widget wrap(Widget child) => MaterialApp(theme: AppTheme.light, home: Scaffold(body: child));

void main() {
  testWidgets('NewsCardView shows Tamil headline, category, source and opens the article', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      wrap(
        SizedBox(
          height: 600,
          width: 400,
          child: NewsCardView(
            card: makeCard(),
            onOpenArticle: () => opened++,
            showSwipeHint: true,
          ),
        ),
      ),
    );

    expect(find.text('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'), findsOneWidget);
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsOneWidget); // Tamil category pill
    expect(find.text('Example News'), findsOneWidget);
    expect(find.text('மேலும் படிக்க'), findsOneWidget);
    expect(find.text('மேலே ஸ்வைப் செய்து அடுத்த செய்தியைப் படிக்கவும்'), findsOneWidget);
    // No image_url => no image area and no placeholder.
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.newspaper_rounded), findsNothing);

    await tester.tap(find.text('மேலும் படிக்க'));
    expect(opened, 1);
  });

  testWidgets('NewsCardView with an image URL falls back to the placeholder when loading fails', (tester) async {
    await tester.pumpWidget(
      wrap(
        SizedBox(
          height: 600,
          width: 400,
          child: NewsCardView(
            card: makeCard(imageUrl: 'https://example.invalid/image.jpg'),
            onOpenArticle: () {},
          ),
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

  testWidgets('CardDetailScreen renders the full summary, source link and disclaimer', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: CardDetailScreen(card: makeCard())));

    expect(find.text('செய்தி'), findsOneWidget);
    expect(find.text('தவெக அரசுக்கு எதிர்க்கட்சி கெடு'), findsOneWidget);
    expect(find.text('முதல் வரி.\nஇரண்டாம் வரி.'), findsOneWidget);
    expect(find.text('அரசியல் எதிர்வினைகள்'), findsOneWidget);
    expect(find.textContaining('மூலம்: Example News'), findsOneWidget);
    expect(find.text('முழு செய்தியைப் படிக்க'), findsOneWidget);
    expect(find.text(TamilTexts.disclaimer), findsOneWidget);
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
