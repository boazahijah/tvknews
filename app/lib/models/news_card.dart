/// One row of `public.news_cards` (see `docs/supabase_schema.sql`).
class NewsCard {
  const NewsCard({
    required this.id,
    required this.originalUrl,
    required this.sourceName,
    required this.category,
    required this.tamilHeadline,
    required this.tamilSummary,
    required this.publishedAt,
    this.imageUrl,
    this.imageSource,
    this.createdAt,
  });

  final String id;
  final String originalUrl;
  final String sourceName;
  final String category;
  final String tamilHeadline;
  final String tamilSummary;
  final String? imageUrl;
  final String? imageSource;
  final DateTime publishedAt;
  final DateTime? createdAt;

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  /// Parses a Supabase row or a cached copy of it.
  factory NewsCard.fromJson(Map<String, dynamic> json) {
    final published = _parseDate(json['published_at']) ?? DateTime.now().toUtc();
    final rawImage = json['image_url'];
    final image = rawImage is String && rawImage.trim().isNotEmpty ? rawImage.trim() : null;
    final rawImageSource = json['image_source'];
    final imageSource =
        rawImageSource is String && rawImageSource.trim().isNotEmpty ? rawImageSource.trim() : null;

    return NewsCard(
      id: (json['id'] ?? '').toString(),
      originalUrl: (json['original_url'] ?? '').toString(),
      sourceName: (json['source_name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      tamilHeadline: (json['tamil_headline'] ?? '').toString(),
      tamilSummary: (json['tamil_summary'] ?? '').toString(),
      imageUrl: image,
      imageSource: imageSource,
      publishedAt: published,
      createdAt: _parseDate(json['created_at']),
    );
  }

  /// Shape used for the `shared_preferences` cache (same field names as the table).
  Map<String, dynamic> toJson() => {
        'id': id,
        'original_url': originalUrl,
        'source_name': sourceName,
        'category': category,
        'tamil_headline': tamilHeadline,
        'tamil_summary': tamilSummary,
        'image_url': imageUrl,
        'image_source': imageSource,
        'published_at': publishedAt.toUtc().toIso8601String(),
        'created_at': createdAt?.toUtc().toIso8601String(),
      };

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text)?.toUtc();
  }
}
