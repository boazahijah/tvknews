import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/tamil_texts.dart';
import '../theme/app_theme.dart';
import '../widgets/trunk_elephant.dart';
import '../widgets/tvk_flag_stripe.dart';

/// Animated splash screen shown while [AppBootstrap] runs.
///
/// The first frame matches the native Android splash exactly: the same red
/// background and the same 175dp circular TVK medallion at the centre of the
/// screen. It then comes alive:
///   1. a warm glow and golden sparkles fade in around the medallion;
///   2. the medallion pops and glides up while the two grey elephants cut from
///      the TVK flag stride in from the left and right and rear up into their
///      flag pose — both front legs bent and lifted, trunks raised in salute;
///   3. “TVK Daily News” (yellow + white) rises in, followed by the Tamil
///      tagline `தவெக செய்திகள்` and the red–yellow–red flag ribbon.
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
  static const double _elephantMaxWidth = 98;
  static const double _elephantInset = 4;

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
            // The flag elephant sprite keeps its 310:239 aspect ratio. Keep
            // ~5dp between its tusk tip and the medallion ring on every phone,
            // shrinking further only on narrow screens.
            final elephantWidth = math.min(
              _elephantMaxWidth,
              math.max(54.0, (width - _medallionBox) / 2 - 2),
            );
            final elephantSize = Size(
              elephantWidth,
              elephantWidth / TrunkElephant.aspectRatio,
            );
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;

                // -- motion curves -------------------------------------------------
                final glow = _segment(t, 0.0, 0.45);
                final lift = _segment(t, 0.10, 0.50, Curves.easeInOutCubic) * _liftDistance;
                final pop = _segment(t, 0.08, 0.32);
                final settle = _segment(t, 0.32, 0.60, Curves.easeInOutCubic);
                final medallionScale = 1.0 + 0.06 * pop - 0.06 * settle;

                // Elephants stride in from the edges, then salute in turn.
                final leftIn = _segment(t, 0.14, 0.54);
                final rightIn = _segment(t, 0.18, 0.58);
                // Linear progress; TrunkElephant applies its own easeOutBack
                // so the elephants rear up with a lively salute overshoot.
                final leftTrunk = _segment(t, 0.40, 0.82, Curves.linear);
                final rightTrunk = _segment(t, 0.44, 0.86, Curves.linear);
                final elephantLift = _segment(t, 0.40, 0.84, Curves.easeOutCubic) * 5;

                final titleIn = _segment(t, 0.38, 0.72);
                final taglineIn = _segment(t, 0.52, 0.84);
                final ribbonIn = _segment(t, 0.58, 0.94);

                final iconCenter = Offset(width / 2, height / 2 - lift);

                // Elephant targets flank the medallion, below its centre line.
                final elephantY = iconCenter.dy + 46 - elephantLift;
                final leftTargetX = _elephantInset + elephantSize.width / 2;
                final rightTargetX = width - _elephantInset - elephantSize.width / 2;
                final leftX = leftTargetX +
                    (1 - leftIn) * -(elephantSize.width + _elephantInset + 16);
                final rightX = rightTargetX +
                    (1 - rightIn) * (elephantSize.width + _elephantInset + 16);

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

                    // Twinkling golden sparkles around the medallion.
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SplashStarsPainter(
                          center: iconCenter,
                          progress: t,
                        ),
                      ),
                    ),

                    // Left flag elephant, facing the medallion.
                    Positioned(
                      left: leftX - elephantSize.width / 2,
                      top: elephantY - elephantSize.height / 2,
                      width: elephantSize.width,
                      height: elephantSize.height,
                      child: TrunkElephant(
                        size: elephantSize,
                        trunkRaise: leftTrunk,
                      ),
                    ),

                    // Right flag elephant, mirrored to face the medallion.
                    Positioned(
                      left: rightX - elephantSize.width / 2,
                      top: elephantY - elephantSize.height / 2,
                      width: elephantSize.width,
                      height: elephantSize.height,
                      child: TrunkElephant(
                        size: elephantSize,
                        facingRight: false,
                        trunkRaise: rightTrunk,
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

/// One four-point sparkle around the medallion.
class _SparkleSpec {
  const _SparkleSpec(this.offset, this.radius, this.appearAt, this.phase, {this.warm = true});

  /// Position relative to the medallion centre, in logical pixels.
  final Offset offset;
  final double radius;

  /// Animation progress (0..1) at which this sparkle starts to pop in.
  final double appearAt;

  /// Phase offset so the sparkles twinkle out of sync.
  final double phase;

  /// True = golden yellow; false = warm cream white.
  final bool warm;
}

/// Paints the golden sparkles that pop in around the medallion and twinkle
/// softly. They stay clear of the title block and the elephants' path.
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
