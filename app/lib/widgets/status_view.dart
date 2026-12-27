import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Centered spinner with a Tamil caption, used while a feed or a deep-linked
/// card is loading.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'செய்திகள் ஏற்றப்படுகின்றன...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(strokeWidth: 2.8),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.mutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Generic full-screen message (empty feed, network error, missing article).
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    final accent = AppTheme.accentOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: AppTheme.surfaceOf(context), shape: BoxShape.circle),
                child: Icon(icon, size: 30, color: accent),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: AppTheme.mutedOf(context),
                ),
              ),
              if (label != null && onAction != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(label),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    textStyle: const TextStyle(
                      fontFamily: 'NotoSansTamil',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

/// Shown when the app was built without `SUPABASE_URL` / `SUPABASE_ANON_KEY`
/// (or Supabase failed to initialise), with build instructions for developers.
class ConfigMissingView extends StatelessWidget {
  const ConfigMissingView({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: AppTheme.surfaceOf(context), shape: BoxShape.circle),
                child: Icon(Icons.settings_ethernet_rounded, size: 30, color: accent),
              ),
              const SizedBox(height: 16),
              Text(
                'செயலி இன்னும் அமைக்கப்படவில்லை',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Supabase இணைப்புத் தகவல்கள் (SUPABASE_URL, SUPABASE_ANON_KEY) இல்லாமல் செய்திகள் காட்டப்படாது. '
                'இவற்றை --dart-define மூலம் வழங்கி செயலியை மீண்டும் இயக்கவும்.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.65,
                  color: AppTheme.mutedOf(context),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.isDark(context) ? const Color(0xFF0E0A09) : AppTheme.ink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const SelectableText(
                  'flutter run \\\n'
                  '  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \\\n'
                  '  --dart-define=SUPABASE_ANON_KEY=<anon-key>',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    height: 1.55,
                    color: Color(0xFFE8ECF2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
