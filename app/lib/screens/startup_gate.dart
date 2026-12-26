import 'package:flutter/material.dart';

import '../services/app_bootstrap.dart';
import 'home_screen.dart';
import 'splash_screen.dart';

/// Shows the animated [SplashScreen] while [bootstrap] runs, then reveals the
/// home feed with a short zoom-fade.
///
/// The splash always finishes its animation before leaving (unless the
/// bootstrap takes longer, in which case it waits on its final frame). The
/// feed mounts as soon as bootstrap is done, underneath the splash, so its
/// first network request overlaps with the end of the animation.
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    this.bootstrap,
    this.splashDuration = SplashScreen.defaultDuration,
    this.fadeDuration = const Duration(milliseconds: 420),
  });

  /// Defaults to [AppBootstrap.run]. Injectable for tests.
  final Future<void> Function()? bootstrap;

  /// Passed to [SplashScreen.duration]. Injectable for tests.
  final Duration splashDuration;

  /// How long the splash takes to zoom-fade away.
  final Duration fadeDuration;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool _booted = false;
  bool _splashDone = false;
  bool _fadingOut = false;
  bool _splashMounted = true;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      await (widget.bootstrap ?? AppBootstrap.run)();
    } catch (error) {
      // Services already handle their own failures; this is a final safety net
      // so a surprise error can never trap the user on the splash screen.
      debugPrint('App bootstrap failed: $error');
    }
    if (!mounted) return;
    setState(() => _booted = true);
    _maybeStartFade();
  }

  void _onSplashFinished() {
    if (_splashDone) return;
    _splashDone = true;
    _maybeStartFade();
  }

  void _maybeStartFade() {
    if (!mounted || _fadingOut || !_booted || !_splashDone) return;
    setState(() => _fadingOut = true);
  }

  void _onFadeEnd() {
    if (!_fadingOut || !_splashMounted || !mounted) return;
    setState(() => _splashMounted = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_booted)
          HomeScreen()
        else
          const ColoredBox(color: SplashScreen.background),
        if (_splashMounted)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _fadingOut,
              child: AnimatedScale(
                scale: _fadingOut ? 1.06 : 1.0,
                duration: widget.fadeDuration,
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _fadingOut ? 0 : 1,
                  duration: widget.fadeDuration,
                  curve: Curves.easeOutCubic,
                  onEnd: _onFadeEnd,
                  child: SplashScreen(
                    duration: widget.splashDuration,
                    onFinished: _onSplashFinished,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
