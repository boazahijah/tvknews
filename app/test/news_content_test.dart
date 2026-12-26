import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvk_news/models/news_card.dart';
import 'package:tvk_news/models/news_category.dart';
import 'package:tvk_news/services/notification_service.dart';
import 'package:tvk_news/utils/tamil_time.dart';

void main() {
  group('NewsCategories', () {
    test('uses the exact 8 database category strings (en dash U+2013)', () {
      const expected = [
        'Vijay – Political Updates',
        'TVK Party News',
        'TVK Office Bearers',
        'TVK Members',
        'Party Events and Meetings',
        'Political Reactions',
        'TVK Controversies',
        'Important Announcements',
      ];
      final actual = NewsCategories.filters.where((o) => o.category != null).map((o) => o.category).toList();
      expect(actual, expected);
      // "Vijay – Political Updates": the dash must be U+2013, not a hyphen.
      expect(NewsCategories.vijayPolitical.codeUnitAt(6), 0x2013);
    });

    test('Tamil filter labels match the spec', () {
      expect(NewsCategories.filters.map((o) => o.label).toList(), [
        'அனைத்தும்',
        'விஜய் – அரசியல்',
        'தவெக கட்சிச் செய்திகள்',
        'நிர்வாகிகள்',
        'தவெக உறுப்பினர்கள்',
        'மாநாடுகள் & கூட்டங்கள்',
        'அரசியல் எதிர்வினைகள்',
        'சர்ச்சைகள்',
        'முக்கிய அறிவிப்புகள்',
      ]);
      expect(NewsCategories.filters.length, 9); // "all" + 8 categories
      expect(NewsCategories.filters.first.category, isNull);
      expect(NewsCategories.vijayPoliticalLabel.contains('\u2013'), isTrue);
    });

    test('labelFor maps stored categories and passes through unknowns', () {
      expect(NewsCategories.labelFor('TVK Office Bearers'), 'நிர்வாகிகள்');
      expect(NewsCategories.labelFor('Important Announcements'), 'முக்கிய அறிவிப்புகள்');
      expect(NewsCategories.labelFor('Party Events and Meetings'), 'மாநாடுகள் & கூட்டங்கள்');
      expect(NewsCategories.labelFor(null), 'அனைத்தும்');
      expect(NewsCategories.labelFor(''), 'அனைத்தும்');
      expect(NewsCategories.labelFor('Something New'), 'Something New');
    });
  });

  group('NewsCard', () {
    final json = <String, dynamic>{
      'id': '11111111-1111-1111-1111-111111111111',
      'original_url': 'https://example.com/news/1',
      'source_name': 'Example News',
      'category': 'Political Reactions',
      'tamil_headline': 'தலைப்பு',
      'tamil_summary': 'முதல் வரி.\nஇரண்டாம் வரி.',
      'image_url': ' https://cdn.example.com/a.jpg ',
      'image_source': 'og:image',
      'published_at': '2026-12-25T10:30:00+00:00',
      'created_at': '2026-12-25T10:31:00Z',
    };

    test('parses a Supabase row', () {
      final card = NewsCard.fromJson(json);
      expect(card.id, json['id']);
      expect(card.originalUrl, 'https://example.com/news/1');
      expect(card.hasImage, isTrue);
      expect(card.imageUrl, 'https://cdn.example.com/a.jpg');
      expect(card.imageSource, 'og:image');
      expect(card.publishedAt.isUtc, isTrue);
      expect(card.publishedAt, DateTime.utc(2026, 12, 25, 10, 30));
    });

    test('treats missing/blank image fields as no image', () {
      final noImage = NewsCard.fromJson({...json, 'image_url': null, 'image_source': null});
      expect(noImage.hasImage, isFalse);
      expect(noImage.imageUrl, isNull);
      expect(noImage.imageSource, isNull);

      final blank = NewsCard.fromJson({...json, 'image_url': '   ', 'image_source': ''});
      expect(blank.hasImage, isFalse);
      expect(blank.imageUrl, isNull);
      expect(blank.imageSource, isNull);
    });

    test('round-trips through toJson for the cache', () {
      final card = NewsCard.fromJson(json);
      final again = NewsCard.fromJson(card.toJson());
      expect(again.id, card.id);
      expect(again.originalUrl, card.originalUrl);
      expect(again.sourceName, card.sourceName);
      expect(again.category, card.category);
      expect(again.tamilHeadline, card.tamilHeadline);
      expect(again.tamilSummary, card.tamilSummary);
      expect(again.imageUrl, card.imageUrl);
      expect(again.imageSource, card.imageSource);
      expect(again.publishedAt, card.publishedAt);
      expect(again.createdAt, card.createdAt);
    });
  });

  group('Tamil time formatting', () {
    final now = DateTime.utc(2026, 12, 25, 12, 0);

    test('relative labels', () {
      expect(formatTamilRelativeTime(now.subtract(const Duration(seconds: 20)), now: now), 'இப்போது');
      expect(formatTamilRelativeTime(now.add(const Duration(minutes: 5)), now: now), 'இப்போது');
      expect(formatTamilRelativeTime(now.subtract(const Duration(minutes: 1)), now: now), '1 நிமிடங்களுக்கு முன்');
      expect(formatTamilRelativeTime(now.subtract(const Duration(minutes: 59)), now: now), '59 நிமிடங்களுக்கு முன்');
      expect(formatTamilRelativeTime(now.subtract(const Duration(hours: 1)), now: now), '1 மணி நேரத்திற்கு முன்');
      expect(formatTamilRelativeTime(now.subtract(const Duration(hours: 23)), now: now), '23 மணி நேரத்திற்கு முன்');
      expect(formatTamilRelativeTime(now.subtract(const Duration(days: 1)), now: now), '1 நாட்களுக்கு முன்');
      expect(formatTamilRelativeTime(now.subtract(const Duration(days: 6)), now: now), '6 நாட்களுக்கு முன்');
    });

    test('falls back to a Tamil date after a week', () {
      final value = DateTime.utc(2026, 12, 18, 12, 0);
      expect(formatTamilRelativeTime(value, now: now), '18 டிச. 2026');
    });

    test('formats dates in IST (UTC+5:30)', () {
      // 2026-12-25 19:00 UTC = 2026-12-26 00:30 IST
      expect(formatTamilDate(DateTime.utc(2026, 12, 25, 19, 0)), '26 டிச. 2026');
      expect(formatTamilDate(DateTime.utc(2026, 1, 1, 0, 0)), '1 ஜன. 2026');
    });
  });

  group('FCM article_id extraction', () {
    test('reads and trims data.article_id', () {
      expect(
        NotificationService.articleIdFromMessage(const RemoteMessage(data: {'article_id': ' abc-123 '})),
        'abc-123',
      );
      expect(NotificationService.articleIdFromMessage(const RemoteMessage(data: {'article_id': ''})), isNull);
      expect(NotificationService.articleIdFromMessage(const RemoteMessage(data: {'article_id': '   '})), isNull);
      expect(NotificationService.articleIdFromMessage(const RemoteMessage(data: {'other': 'x'})), isNull);
      expect(NotificationService.articleIdFromMessage(const RemoteMessage()), isNull);
    });
  });
}
