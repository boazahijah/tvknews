/// Category keys stored in `news_cards.category` and their Tamil UI labels.
///
/// The English keys must match the database CHECK constraint exactly. Note the
/// en dash (U+2013) in [vijayPolitical] and in its Tamil label.
class NewsCategories {
  const NewsCategories._();

  static const String vijayPolitical = 'Vijay – Political Updates';
  static const String partyNews = 'TVK Party News';
  static const String officeBearers = 'TVK Office Bearers';
  static const String members = 'TVK Members';
  static const String eventsAndMeetings = 'Party Events and Meetings';
  static const String politicalReactions = 'Political Reactions';
  static const String controversies = 'TVK Controversies';
  static const String importantAnnouncements = 'Important Announcements';

  static const String allLabel = 'அனைத்தும்';

  static const String vijayPoliticalLabel = 'விஜய் – அரசியல்';
  static const String partyNewsLabel = 'தவெக கட்சிச் செய்திகள்';
  static const String officeBearersLabel = 'நிர்வாகிகள்';
  static const String membersLabel = 'தவெக உறுப்பினர்கள்';
  static const String eventsAndMeetingsLabel = 'மாநாடுகள் & கூட்டங்கள்';
  static const String politicalReactionsLabel = 'அரசியல் எதிர்வினைகள்';
  static const String controversiesLabel = 'சர்ச்சைகள்';
  static const String importantAnnouncementsLabel = 'முக்கிய அறிவிப்புகள்';

  /// Filters shown in the home screen, in display order.
  static const List<NewsCategoryOption> filters = [
    NewsCategoryOption(label: allLabel, category: null),
    NewsCategoryOption(label: vijayPoliticalLabel, category: vijayPolitical),
    NewsCategoryOption(label: partyNewsLabel, category: partyNews),
    NewsCategoryOption(label: officeBearersLabel, category: officeBearers),
    NewsCategoryOption(label: membersLabel, category: members),
    NewsCategoryOption(label: eventsAndMeetingsLabel, category: eventsAndMeetings),
    NewsCategoryOption(label: politicalReactionsLabel, category: politicalReactions),
    NewsCategoryOption(label: controversiesLabel, category: controversies),
    NewsCategoryOption(label: importantAnnouncementsLabel, category: importantAnnouncements),
  ];

  static const Map<String, String> _tamilLabels = {
    vijayPolitical: vijayPoliticalLabel,
    partyNews: partyNewsLabel,
    officeBearers: officeBearersLabel,
    members: membersLabel,
    eventsAndMeetings: eventsAndMeetingsLabel,
    politicalReactions: politicalReactionsLabel,
    controversies: controversiesLabel,
    importantAnnouncements: importantAnnouncementsLabel,
  };

  /// Tamil label for a stored category. Unknown values are shown as-is.
  static String labelFor(String? category) {
    if (category == null || category.isEmpty) return allLabel;
    return _tamilLabels[category] ?? category;
  }

  /// Stable cache key for a feed (all cards, or one category).
  static String feedKey(String? category) => category ?? '__all__';
}

class NewsCategoryOption {
  const NewsCategoryOption({required this.label, required this.category});

  /// Tamil label shown on the chip.
  final String label;

  /// Exact `news_cards.category` value, or `null` for "all".
  final String? category;
}
