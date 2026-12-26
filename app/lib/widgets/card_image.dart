import 'package:flutter/material.dart';

/// Article image with graceful loading and failure states.
///
/// The pipeline stores only the article's own `og:image` (or null), so cards
/// without an image never build this widget. If an image URL is blocked or
/// broken at runtime, a neutral branded placeholder is shown instead of a
/// broken-image icon.
class CardImage extends StatelessWidget {
  const CardImage({
    super.key,
    required this.imageUrl,
    required this.accent,
    this.placeholderLabel,
  });

  final String imageUrl;
  final Color accent;
  final String? placeholderLabel;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl.trim();
    if (url.isEmpty) {
      return _Placeholder(accent: accent, label: placeholderLabel);
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 1080,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: child,
        );
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return _Loading(accent: accent);
      },
      errorBuilder: (context, error, stackTrace) => _Placeholder(accent: accent, label: placeholderLabel),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.74)!,
            Color.lerp(accent, Colors.white, 0.88)!,
          ],
        ),
      ),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2, color: accent),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.accent, this.label});

  final Color accent;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label?.trim() ?? '';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, Colors.black, 0.36)!,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.newspaper_rounded, size: 40, color: Colors.white.withValues(alpha: 0.92)),
              if (text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.94),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
