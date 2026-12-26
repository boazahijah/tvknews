import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvk_news/models/news_card.dart';
import 'package:tvk_news/services/news_cache.dart';
import 'package:tvk_news/services/news_repository.dart';

NewsCard makeCard(int i, {String? category}) => NewsCard(
      id: 'id-$i',
      originalUrl: 'https://example.com/$i',
      sourceName: 'Source $i',
      category: category ?? 'TVK Party News',
      tamilHeadline: 'தலைப்பு $i',
      tamilSummary: 'சுருக்கம் $i',
      publishedAt: DateTime.utc(2026, 12, 25, 10).subtract(Duration(minutes: i)),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('fresh fetch is returned and cached with a 20-card cap', () async {
    // The fake ignores `limit` on purpose: the cache must still store only 20.
    final cards = List.generate(25, makeCard);
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async => cards,
    );

    final result = await repo.loadFeed(null);
    expect(result.fromCache, isFalse);
    expect(result.cards.first.id, 'id-0');
    expect(result.savedAt, isNotNull);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('${NewsCache.keyPrefix}__all__');
    expect(raw, isNotNull);
    expect(RegExp('"id":').allMatches(raw!).length, 20);
    expect(raw, contains('"id-0"'));
    expect(raw, isNot(contains('"id-20"')));
  });

  test('category feeds are requested and cached separately', () async {
    final requested = <String?>[];
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async {
        requested.add(category);
        return [makeCard(1, category: category)];
      },
    );

    final result = await repo.loadFeed('TVK Controversies');
    expect(requested, ['TVK Controversies']);
    expect(result.cards.single.category, 'TVK Controversies');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('${NewsCache.keyPrefix}TVK Controversies'), isNotNull);
    expect(prefs.getString('${NewsCache.keyPrefix}__all__'), isNull);
  });

  test('falls back to cached cards when the network fails', () async {
    var fail = false;
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async {
        if (fail) throw Exception('offline');
        return [makeCard(1), makeCard(2)];
      },
    );

    final fresh = await repo.loadFeed(null);
    expect(fresh.fromCache, isFalse);

    fail = true;
    final cached = await repo.loadFeed(null);
    expect(cached.fromCache, isTrue);
    expect(cached.cards.map((c) => c.id).toList(), ['id-1', 'id-2']);
    expect(cached.savedAt, isNotNull);
  });

  test('rethrows when the network fails and nothing is cached', () async {
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async => throw Exception('offline'),
    );
    await expectLater(repo.loadFeed(null), throwsA(isA<Exception>()));
  });

  test('an empty server response does not erase a previous cache', () async {
    var empty = false;
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async => empty ? <NewsCard>[] : [makeCard(1)],
    );
    await repo.loadFeed(null);

    empty = true;
    final result = await repo.loadFeed(null);
    expect(result.cards, isEmpty);
    expect(result.fromCache, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('${NewsCache.keyPrefix}__all__'), contains('"id-1"'));
  });

  test('corrupt cache entries are ignored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${NewsCache.keyPrefix}__all__': '{not valid json',
    });
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async => throw Exception('offline'),
    );
    await expectLater(repo.loadFeed(null), throwsA(isA<Exception>()));
  });

  test('findCard prefers the network, then cached feeds, then reports missing', () async {
    final cachedCard = makeCard(7);
    var offline = false;
    NewsCard? networkCard = cachedCard;
    final repo = NewsRepository(
      fetchCards: ({String? category, int limit = 20}) async => offline ? throw Exception('offline') : [cachedCard],
      fetchCardById: (id) async {
        if (offline) throw Exception('offline');
        return networkCard != null && networkCard.id == id ? networkCard : null;
      },
    );
    await repo.loadFeed(null); // seeds the cache

    // Online: network answers.
    expect((await repo.findCard('id-7'))?.id, 'id-7');
    // Online and the row is gone from Supabase: null (not in cache either).
    networkCard = null;
    expect(await repo.findCard('id-404'), isNull);

    // Offline: cached copy is used for the deep link.
    offline = true;
    expect((await repo.findCard(' id-7 '))?.id, 'id-7');
    // Offline and uncached: the network error is surfaced so the UI can retry.
    await expectLater(repo.findCard('id-9'), throwsA(isA<Exception>()));
  });

  test('findCard surfaces network errors when the card is not cached', () async {
    final repo = NewsRepository(
      fetchCardById: (id) async => throw Exception('offline'),
    );
    await expectLater(repo.findCard('id-unknown'), throwsA(isA<Exception>()));
    expect(await repo.findCard('   '), isNull);
  });
}
