import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/tamil_texts.dart';
import '../theme/app_theme.dart';
import '../widgets/tvk_flag_stripe.dart';

/// Animated splash screen shown while [AppBootstrap] runs.
///
/// The first frame matches the native Android splash exactly: the same red
/// background and the same 175dp circular TVK medallion at the centre of the
/// screen. It then comes alive:
///   1. golden rays and a warm glow radiate out from behind the medallion;
///   2. the medallion pops and glides up, while two golden rings ripple out;
///   3. “TVK Daily News” (yellow + white) rises in, followed by the Tamil tagline
///      `தவெக செய்திகள்` and the red–yellow–red flag ribbon.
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
  static const double _medallionBox = 180; // 700/720 * 180 = 175dp medallion, same as native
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
                final rays = _segment(t, 0.05, 0.5);
                final raysRotation = -0.20 + 0.40 * Curves.easeOutCubic.transform(t);
                final lift = _segment(t, 0.10, 0.50, Curves.easeInOutCubic) * _liftDistance;
                final pop = _segment(t, 0.08, 0.32);
                final settle = _segment(t, 0.32, 0.60, Curves.easeInOutCubic);
                final medallionScale = 1.0 + 0.06 * pop - 0.06 * settle;
                final ringA = _segment(t, 0.14, 0.68, Curves.easeOutCubic);
                final ringB = _segment(t, 0.32, 0.90, Curves.easeOutCubic);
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

                    // Golden rays + expanding halo rings, centred on the medallion.
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SplashBurstPainter(
                          center: iconCenter,
                          raysOpacity: rays,
                          raysRotation: raysRotation,
                          ringA: ringA,
                          ringB: ringB,
                        ),
                      ),
                    ),

                    // Medallion (photo + flag + gold ring from the supplied artwork).
                    Positioned(
                      left: iconCenter.dx - _medallionBox / 2,
                      top: iconCenter.dy - _medallionBox / 2,
                      width: _medallionBox,
                      height: _medallionBox,
                      child: Transform.scale(
                        scale: medallionScale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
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
                          child: Image.asset(
                            'assets/images/splash_medallion.png',
                            width: _medallionBox,
                            height: _medallionBox,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),

                    // Brand block that rises in below the medallion.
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
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'TVK',
                                        style: TextStyle(color: AppTheme.tvkYellow),
                                      ),
                                      TextSpan(
                                        text: ' Daily News',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ],
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'NotoSansTamil',
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                    height: 1.08,
                                    letterSpacing: 0.1,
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
                                  child: const TvkFlagStripe(height: 6),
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

/// Paints the rotating golden rays and the two halo rings radiating from the
/// medallion. Kept in one painter so the splash only costs one custom layer.
class _SplashBurstPainter extends CustomPainter {
  const _SplashBurstPainter({
    required this.center,
    required this.raysOpacity,
    required this.raysRotation,
    required this.ringA,
    required this.ringB,
  });

  final Offset center;
  final double raysOpacity;
  final double raysRotation;
  final double ringA;
  final double ringB;

  static const int _rayCount = 30;
  static const double _medallionRadius = 87.5;

  @override
  void paint(Canvas canvas, Size size) {
    if (raysOpacity > 0) {
      final yellowPaint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4.2
        ..color = AppTheme.tvkYellow.withValues(alpha: 0.12 * raysOpacity);
      final lightPaint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.0
        ..color = Colors.white.withValues(alpha: 0.075 * raysOpacity);

      for (var i = 0; i < _rayCount; i++) {
        final angle = raysRotation + (i * 2 * math.pi / _rayCount);
        final direction = Offset(math.cos(angle), math.sin(angle));
        final isLong = i.isEven;
        final start = center + direction * (_medallionRadius + 10);
        final end = center + direction * (_medallionRadius + (isLong ? 142 : 96));
        canvas.drawLine(start, end, isLong ? yellowPaint : lightPaint);
        if (isLong) {
          // Small golden spark at the tip of every other ray.
          canvas.drawCircle(
            end,
            2.4,
            Paint()..color = AppTheme.tvkYellow.withValues(alpha: 0.22 * raysOpacity),
          );
        }
      }
    }

    _paintRing(canvas, ringA);
    _paintRing(canvas, ringB);
  }

  void _paintRing(Canvas canvas, double progress) {
    if (progress <= 0 || progress >= 1) return;
    final eased = Curves.easeOutCubic.transform(progress);
    final radius = _medallionRadius + 3 + eased * 92;
    final fade = (1 - progress) * (1 - progress);
    final stroke = 3.0 - 1.6 * eased;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppTheme.tvkYellow.withValues(alpha: 0.55 * fade),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashBurstPainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.raysOpacity != raysOpacity ||
        oldDelegate.raysRotation != raysRotation ||
        oldDelegate.ringA != ringA ||
        oldDelegate.ringB != ringB;
  }
}
