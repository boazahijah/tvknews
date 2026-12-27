import 'package:flutter/foundation.dart';

/// Reader preferences stored on the device: text size, dark mode and the
/// text-only (data saver) feed.
@immutable
class AppSettings {
  const AppSettings({
    this.textScale = 1.0,
    this.darkMode = false,
    this.dataSaver = false,
  });

  /// Multiplier applied to every text style (1.0 = the default size).
  final double textScale;

  /// Dark warm theme instead of the light cream theme.
  final bool darkMode;

  /// Hides article images everywhere so only the Tamil text is loaded.
  final bool dataSaver;

  static const AppSettings defaults = AppSettings();

  /// Selectable reader text sizes, from small to extra large.
  static const List<double> textScaleChoices = <double>[0.9, 1.0, 1.15, 1.3];

  static const List<String> textScaleLabels = <String>[
    'சிறியது',
    'சாதாரணம்',
    'பெரியது',
    'மிகப் பெரியது',
  ];

  /// Snaps any stored value to one of [textScaleChoices], defaulting to 1.0.
  static double normalizeTextScale(double? value) {
    if (value == null || !value.isFinite) return 1.0;
    var best = 1.0;
    var bestDistance = double.infinity;
    for (final choice in textScaleChoices) {
      final distance = (choice - value).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = choice;
      }
    }
    return best;
  }

  static String labelForTextScale(double scale) {
    final normalized = normalizeTextScale(scale);
    final index = textScaleChoices.indexOf(normalized);
    return textScaleLabels[index < 0 ? 1 : index];
  }

  AppSettings copyWith({double? textScale, bool? darkMode, bool? dataSaver}) {
    return AppSettings(
      textScale: textScale ?? this.textScale,
      darkMode: darkMode ?? this.darkMode,
      dataSaver: dataSaver ?? this.dataSaver,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.textScale == textScale &&
        other.darkMode == darkMode &&
        other.dataSaver == dataSaver;
  }

  @override
  int get hashCode => Object.hash(textScale, darkMode, dataSaver);
}
