import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config/tamil_texts.dart';
import 'models/app_settings.dart';
import 'screens/splash_screen.dart';
import 'screens/startup_gate.dart';
import 'services/app_settings_store.dart';
import 'theme/app_theme.dart';
import 'widgets/app_settings_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load the saved reader preferences (text size, dark mode, data saver)
  // before the first frame so the splash and feed already use them.
  final settings = await AppSettingsStore.load();

  // Draw the animated splash immediately. Supabase, optional Firebase, AdMob
  // and the review-session counter initialise behind it (see StartupGate and
  // AppBootstrap), so the native splash hands over quickly without blocking
  // the first Flutter frame on network/plugin startup.
  runApp(TvkNewsApp(initialSettings: settings));
}

class TvkNewsApp extends StatefulWidget {
  const TvkNewsApp({
    super.key,
    this.initialSettings = AppSettings.defaults,
    this.controller,
    this.bootstrap,
    this.splashDuration = SplashScreen.defaultDuration,
    this.fadeDuration = const Duration(milliseconds: 420),
  });

  /// Reader preferences loaded in [main] before the first frame.
  final AppSettings initialSettings;

  /// Optional shared controller (used by tests). When null the app creates and
  /// owns one initialised with [initialSettings].
  final AppSettingsController? controller;

  /// Forwarded to [StartupGate]; injectable for tests.
  final Future<void> Function()? bootstrap;

  /// Forwarded to [StartupGate]; injectable for tests.
  final Duration splashDuration;

  /// Forwarded to [StartupGate]; injectable for tests.
  final Duration fadeDuration;

  @override
  State<TvkNewsApp> createState() => _TvkNewsAppState();
}

class _TvkNewsAppState extends State<TvkNewsApp> {
  late final AppSettingsController _controller =
      widget.controller ?? AppSettingsController(initial: widget.initialSettings);
  late final bool _ownsController = widget.controller == null;

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final settings = _controller.value;
          return MaterialApp(
            title: TamilTexts.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) {
              // Keep the device font scale (sampled at body-text size) and
              // apply the reader's chosen size on top of it, so the app and
              // system accessibility settings work together.
              final systemScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
              final baseScale = (systemScale.isFinite && systemScale > 0) ? systemScale : 1.0;
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(baseScale * settings.textScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: StartupGate(
              bootstrap: widget.bootstrap,
              splashDuration: widget.splashDuration,
              fadeDuration: widget.fadeDuration,
            ),
          );
        },
      ),
    );
  }
}
