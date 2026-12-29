import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/tamil_texts.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_accent_bar.dart';
import '../widgets/brand_mark.dart';

/// Animated splash screen shown while [AppBootstrap] runs.
///
/// The first frame matches the native Android splash: the same red background
/// and the same 160dp original app mark (a fan of news cards) at the centre of
/// the screen. It then comes alive:
///   1. a warm glow and golden sparkles fade in around the mark;
///   2. the mark pops and glides up;
///   3. “Arasiyal Seithi” rises in, followed by the Tamil tagline
///      `தவெக மற்றும் விஜய் செய்திகள்` and the red-to-gold accent bar.
///
/// The animation is finite (no endless loop) so it can settle and hand over to
/// the feed; [onFinished] fires once when it completes.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.duration = defaultDuration,
    this.onFinished,
  });

  /// Total length of the splash animation.
  static const Duration defaultDuration = Duration(milliseconds: 2400);

  /// Matches `flutter_native_splash.color` in `pubspec.yaml`.
  static const Color background = Color(0xFFB0111E);

  final Duration duration;
  final VoidCallback? onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const double _iconBox = 160; // matches the native splash's 160dp mark
  static const double _liftDistance = 64;

  late final AnimationController _controller;
  bool _notified = false;
  bool _reduceMotionChecked = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_notified) {
          _notified = true;
          widget.onFinished?.call();
        }
      })
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotionChecked) return;
    _reduceMotionChecked = true;
    // Respect the system "Remove animations" / Reduce Motion setting. Jump to
    // the finished frame after this build (calling onFinished synchronously
    // here would ask the parent to rebuild mid-build).
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = 1;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Eased progress of [t] between [begin] and [end].
  static double _segment(double t, double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    if (t <= begin) return 0;
    if (t >= end) return 1;
    return curve.transform((t - begin) / (end - begin));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: SplashScreen.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Material(
        color: SplashScreen.background,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;

                // -- motion curves -------------------------------------------------
                final glow = _segment(t, 0.0, 0.45);
                final lift = _segment(t, 0.10, 0.50, Curves.easeInOutCubic) * _liftDistance;
                final pop = _segment(t, 0.08, 0.32);
                final settle = _segment(t, 0.32, 0.60, Curves.easeInOutCubic);
                final markScale = 1.0 + 0.06 * pop - 0.06 * settle;

                final titleIn = _segment(t, 0.38, 0.72);
                final taglineIn = _segment(t, 0.52, 0.84);
                final ribbonIn = _segment(t, 0.58, 0.94);

                final iconCenter = Offset(width / 2, height / 2 - lift);

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Warm glow + vignette, faded in over the flat native colour.
                    Opacity(
                      opacity: glow,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(0, -0.06),
                            radius: 0.95,
                            colors: [
                              Color(0xD9E2333B),
                              Color(0x66C1121F),
                              Color(0x00000000),
                            ],
                            stops: [0.0, 0.42, 0.86],
                          ),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x1AFF8A65),
                                Color(0x00000000),
                                Color(0x730B0205),
                              ],
                              stops: [0.0, 0.55, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Twinkling golden sparkles around the mark.
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SplashStarsPainter(
                          center: iconCenter,
                          progress: t,
                        ),
                      ),
                    ),

                    // Original app mark (fan of news cards).
                    Positioned(
                      left: iconCenter.dx - _iconBox / 2,
                      top: iconCenter.dy - _iconBox / 2,
                      width: _iconBox,
                      height: _iconBox,
                      child: Transform.scale(
                        scale: markScale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(_iconBox * 0.24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.tvkYellow.withValues(alpha: 0.34 * glow),
                                blurRadius: 38,
                                spreadRadius: 3,
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.36 * glow),
                                blurRadius: 26,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: const BrandMark(size: _iconBox),
                        ),
                      ),
                    ),

                    // Brand block that rises in below the mark.
                    Positioned(
                      left: 24,
                      right: 24,
                      top: height / 2 + 42,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: titleIn,
                            child: Transform.translate(
                              offset: Offset(0, 26 * (1 - titleIn)),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  TamilTexts.appName,
                                  style: TextStyle(
                                    fontFamily: 'NotoSansTamil',
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    height: 1.08,
                                    letterSpacing: 0.1,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: Color(0x73000000),
                                        blurRadius: 16,
                                        offset: Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Opacity(
                            opacity: taglineIn,
                            child: Transform.translate(
                              offset: Offset(0, 16 * (1 - taglineIn)),
                              child: Text(
                                TamilTexts.appTagline,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.tvkYellowSoft.withValues(alpha: 0.96),
                                  letterSpacing: 0.5,
                                  height: 1.4,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0x66000000),
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Opacity(
                            opacity: ribbonIn.clamp(0.0, 1.0),
                            child: Transform.scale(
                              scaleX: math.max(ribbonIn, 0.001),
                              alignment: Alignment.center,
                              child: Container(
                                width: 132,
                                height: 10,
                                padding: const EdgeInsets.all(1.6),
                                decoration: BoxDecoration(
                                  color: AppTheme.background,
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x59000000),
                                      blurRadius: 8,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: const BrandAccentBar(height: 6),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// One four-point sparkle around the mark.
class _SparkleSpec {
  const _SparkleSpec(this.offset, this.radius, this.appearAt, this.phase, {this.warm = true});

  /// Position relative to the mark centre, in logical pixels.
  final Offset offset;
  final double radius;

  /// Animation progress (0..1) at which this sparkle starts to pop in.
  final double appearAt;

  /// Phase offset so the sparkles twinkle out of sync.
  final double phase;

  /// True = golden yellow; false = warm cream white.
  final bool warm;
}

/// Paints the golden sparkles that pop in around the mark and twinkle softly.
class _SplashStarsPainter extends CustomPainter {
  const _SplashStarsPainter({required this.center, required this.progress});

  final Offset center;
  final double progress;

  static const List<_SparkleSpec> _sparkles = [
    _SparkleSpec(Offset(-120, -98), 6.5, 0.18, 0.0),
    _SparkleSpec(Offset(-64, -128), 9.0, 0.26, 1.4, warm: false),
    _SparkleSpec(Offset(0, -146), 6.0, 0.22, 2.4),
    _SparkleSpec(Offset(64, -128), 9.0, 0.26, 3.3, warm: false),
    _SparkleSpec(Offset(120, -98), 6.5, 0.18, 4.2),
    _SparkleSpec(Offset(-146, -44), 5.0, 0.32, 5.1, warm: false),
    _SparkleSpec(Offset(146, -44), 5.0, 0.32, 0.9),
    _SparkleSpec(Offset(-134, -22), 4.5, 0.36, 2.0),
    _SparkleSpec(Offset(134, -22), 4.5, 0.36, 3.8, warm: false),
    _SparkleSpec(Offset(-40, -144), 3.6, 0.40, 1.1),
    _SparkleSpec(Offset(40, -144), 3.6, 0.40, 4.7, warm: false),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final spec in _sparkles) {
      final local = ((progress - spec.appearAt) / 0.22).clamp(0.0, 1.0);
      if (local <= 0) continue;

      // Pop in with a gentle overshoot, then twinkle.
      final pop = Curves.easeOutBack.transform(local);
      final wave = math.sin(progress * math.pi * 7 + spec.phase);
      final radius = spec.radius * pop * (0.88 + 0.12 * wave);
      final alpha = local * (0.80 + 0.20 * wave);
      final color = spec.warm ? AppTheme.tvkYellow : const Color(0xFFFFF3D2);
      final c = center + spec.offset;

      // Soft halo behind each sparkle.
      canvas.drawCircle(
        c,
        radius * 1.9,
        Paint()..color = color.withValues(alpha: 0.14 * alpha),
      );
      // Concave four-point star.
      final k = radius * 0.16;
      final star = Path()
        ..moveTo(c.dx, c.dy - radius)
        ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + radius, c.dy)
        ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + radius)
        ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - radius, c.dy)
        ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - radius)
        ..close();
      canvas.drawPath(
        star,
        Paint()
          ..color = color.withValues(alpha: alpha)
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplashStarsPainter oldDelegate) {
    return oldDelegate.center != center || oldDelegate.progress != progress;
  }
}
