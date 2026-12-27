import 'package:flutter/widgets.dart';

import '../models/app_settings.dart';
import '../services/app_settings_store.dart';

/// Exposes the [AppSettingsController] to the widget tree. Widgets that call
/// [AppSettingsScope.of] rebuild automatically when a preference changes.
class AppSettingsScope extends InheritedNotifier<AppSettingsController> {
  const AppSettingsScope({
    super.key,
    required AppSettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Current reader settings, or [AppSettings.defaults] when no scope exists
  /// (for example in isolated widget tests).
  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    return scope?.notifier?.value ?? AppSettings.defaults;
  }

  static AppSettingsController? maybeControllerOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppSettingsScope>()?.notifier;
  }
}
