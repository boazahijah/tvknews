import 'news_card.dart';

/// Why the reader is reporting a story. [key] is the value stored in
/// `public.story_reports.reason`; [label] is the Tamil option text.
enum StoryReportReason {
  summaryError('summary_error', 'தலைப்பு அல்லது சுருக்கம் தவறாக உள்ளது'),
  wrongMedia('wrong_media', 'படம் அல்லது மூலப் பெயர் தவறாக உள்ளது'),
  offensive('offensive', 'அவதூறு அல்லது பொருத்தமற்ற உள்ளடக்கம்'),
  other('other', 'வேறு ஏதாவது');

  const StoryReportReason(this.key, this.label);

  final String key;
  final String label;
}

/// An anonymous "report a problem" submission for one [NewsCard].
///
/// Only the story snapshot, the selected reason and an optional free-text note
/// are sent — never a name, email, account or device identifier.
class StoryReport {
  const StoryReport({required this.card, required this.reason, this.details = ''});

  final NewsCard card;
  final StoryReportReason reason;
  final String details;

  /// Maximum accepted length for [details] (matches the Supabase CHECK).
  static const int maxDetailsLength = 500;

  Map<String, dynamic> toJson() {
    final trimmed = details.trim();
    return <String, dynamic>{
      'article_id': card.id,
      'article_headline': card.tamilHeadline,
      'article_url': card.originalUrl,
      'reason': reason.key,
      if (trimmed.isNotEmpty) 'details': trimmed,
    };
  }
}
