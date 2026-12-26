import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One-time animated coach mark that teaches the horizontal swipe gesture
/// (Inshorts-style onboarding).
///
/// A coach arrow glides to the left over a blurred, dimmed feed. Tapping
/// anywhere or the "புரிந்தது" button closes it; swiping left closes it *and*
/// advances to the next card, so the tutorial itself performs the first swipe.
class SwipeTutorialOverlay extends StatefulWidget {
  const SwipeTutorialOverlay({
    super.key,
    required this.onDismiss,
    required this.onSwipeNext,
  });

  final VoidCallback onDismiss;
  final VoidCallback onSwipeNext;

  @override
  State<SwipeTutorialOverlay> createState() => _SwipeTutorialOverlayState();
}

class _SwipeTutorialOverlayState extends State<SwipeTutorialOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _dragDx = 0;

  void _handleHorizontalDragStart(DragStartDetails details) {
    _dragDx = 0;
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    _dragDx += details.primaryDelta ?? 0;
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    // Accept both a quick fling and a short, slow left drag so the first swipe
    // always teaches the gesture (even with an unhurried finger).
    if (_dragDx < -60 || velocity < -120) {
      widget.onSwipeNext();
    }
    _dragDx = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'இடதுபுறம் ஸ்வைப் செய்யவும். அடுத்த செய்தியைப் படிக்க.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onDismiss,
        onHorizontalDragStart: _handleHorizontalDragStart,
        onHorizontalDragUpdate: _handleHorizontalDragUpdate,
        onHorizontalDragEnd: _handleHorizontalDragEnd,
        child: ClipRect(
          child: BackdropFilter(
            // Blur the feed underneath so the card text never competes with
            // the tutorial copy.
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.72),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AnimatedCoachArrow(controller: _controller),
                      const SizedBox(height: 10),
                      const Text(
                        'இடதுபுறம் ஸ்வைப் செய்யவும்',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'அடுத்த செய்தியைப் படிக்க',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.78),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: widget.onDismiss,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.tvkYellow,
                          foregroundColor: AppTheme.tvkRedDeep,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          textStyle: const TextStyle(
                            fontFamily: 'NotoSansTamil',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('புரிந்தது'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedCoachArrow extends StatelessWidget {
  const _AnimatedCoachArrow({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 120,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final raw = controller.value;
          final eased = Curves.easeInOut.transform(raw);
          final dx = lerpDouble(40, -40, eased)!;
          final opacity = math.sin(math.pi * raw).clamp(0.0, 1.0).toDouble();
          return Stack(
            alignment: Alignment.center,
            children: [
              // Two ghost arrows trail to the right of the coach arrow to
              // suggest repeated swipes.
              Transform.translate(
                offset: Offset(dx + 104, 0),
                child: Opacity(
                  opacity: opacity * 0.22,
                  child: const Icon(Icons.arrow_back_rounded, size: 26, color: AppTheme.tvkYellow),
                ),
              ),
              Transform.translate(
                offset: Offset(dx + 64, 0),
                child: Opacity(
                  opacity: opacity * 0.42,
                  child: const Icon(Icons.arrow_back_rounded, size: 34, color: AppTheme.tvkYellow),
                ),
              ),
              Transform.translate(
                offset: Offset(dx, 0),
                child: Opacity(opacity: opacity, child: child),
              ),
            ],
          );
        },
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.tvkRed.withValues(alpha: 0.55),
            border: Border.all(color: AppTheme.tvkYellow.withValues(alpha: 0.9), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.arrow_back_rounded, size: 46, color: AppTheme.tvkYellow),
        ),
      ),
    );
  }
}
