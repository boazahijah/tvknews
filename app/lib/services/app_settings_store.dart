import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Persists [AppSettings] in `shared_preferences` on this device.
class AppSettingsStore {
  const AppSettingsStore._();

  static const String textScaleKey = 'tvk_news_settings_text_scale_v1';
  static const String darkModeKey = 'tvk_news_settings_dark_mode_v1';
  static const String dataSaverKey = 'tvk_news_settings_data_saver_v1';

  static Future<AppSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedScale = (prefs.get(textScaleKey) as num?)?.toDouble();
      return AppSettings(
        textScale: AppSettings.normalizeTextScale(storedScale),
        darkMode: prefs.getBool(darkModeKey) ?? false,
        dataSaver: prefs.getBool(dataSaverKey) ?? false,
      );
    } catch (error) {
      debugPrint('Could not read reader settings: $error');
      return AppSettings.defaults;
    }
  }

  static Future<void> save(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(textScaleKey, settings.textScale);
      await prefs.setBool(darkModeKey, settings.darkMode);
      await prefs.setBool(dataSaverKey, settings.dataSaver);
    } catch (error) {
      debugPrint('Could not save reader settings: $error');
    }
  }
}

/// Holds the current [AppSettings] for the whole app. Widgets depend on it
/// through `AppSettingsScope` (an [InheritedNotifier]) and rebuild on every
/// change, while each change is persisted in the background.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController({AppSettings initial = AppSettings.defaults}) : _value = initial;

  AppSettings _value;
  Future<void> _saveQueue = Future<void>.value();

  AppSettings get value => _value;

  void setTextScale(double scale) {
    final normalized = AppSettings.normalizeTextScale(scale);
    if (normalized == _value.textScale) return;
    _value = _value.copyWith(textScale: normalized);
    notifyListeners();
    _scheduleSave();
  }

  void setDarkMode(bool enabled) {
    if (enabled == _value.darkMode) return;
    _value = _value.copyWith(darkMode: enabled);
    notifyListeners();
    _scheduleSave();
  }

  void setDataSaver(bool enabled) {
    if (enabled == _value.dataSaver) return;
    _value = _value.copyWith(dataSaver: enabled);
    notifyListeners();
    _scheduleSave();
  }

  /// Persist snapshots one after another so rapid changes can never overwrite
  /// each other out of order; the last snapshot always wins.
  void _scheduleSave() {
    final snapshot = _value;
    _saveQueue = _saveQueue.then((_) => AppSettingsStore.save(snapshot));
  }
}
