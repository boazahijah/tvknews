const List<String> _tamilMonths = [
  'ஜன.',
  'பிப்.',
  'மார்.',
  'ஏப்.',
  'மே',
  'ஜூன்',
  'ஜூலை',
  'ஆக.',
  'செப்.',
  'அக்.',
  'நவ.',
  'டிச.',
];

/// Converts a UTC instant to Indian Standard Time (UTC+5:30) for display.
DateTime toIst(DateTime value) => value.toUtc().add(const Duration(hours: 5, minutes: 30));

/// Tamil relative time such as "3 மணி நேரத்திற்கு முன்", falling back to a date
/// once the card is a week old.
String formatTamilRelativeTime(DateTime publishedAt, {DateTime? now}) {
  final reference = (now ?? DateTime.now()).toUtc();
  final published = publishedAt.toUtc();
  final difference = reference.difference(published);

  if (difference.isNegative || difference.inMinutes < 1) {
    return 'இப்போது';
  }
  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} நிமிடங்களுக்கு முன்';
  }
  if (difference.inHours < 24) {
    return '${difference.inHours} மணி நேரத்திற்கு முன்';
  }
  if (difference.inDays < 7) {
    return '${difference.inDays} நாட்களுக்கு முன்';
  }
  return formatTamilDate(published);
}

/// Date in Tamil, e.g. "25 டிச. 2026" (IST).
String formatTamilDate(DateTime value) {
  final ist = toIst(value);
  final month = _tamilMonths[ist.month - 1];
  return '${ist.day} $month ${ist.year}';
}
