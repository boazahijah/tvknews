import 'package:flutter/material.dart';

import '../models/news_card.dart';
import '../models/story_report.dart';
import '../services/story_report_service.dart';
import '../theme/app_theme.dart';

/// Opens the "தவறு தெரிவிக்க" (report a problem) sheet for [card].
///
/// Resolves to `true` when a report was submitted successfully, otherwise
/// `null`/`false` (dismissed or failed).
Future<bool?> showStoryReportSheet(
  BuildContext context, {
  required NewsCard card,
  StoryReportCallback? submit,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
    builder: (_) => StoryReportSheet(card: card, submit: submit),
  );
}

/// Anonymous problem-report form: pick a reason, optionally add a short note,
/// and send it to Supabase (`story_reports`). No account or contact details.
class StoryReportSheet extends StatefulWidget {
  const StoryReportSheet({super.key, required this.card, this.submit});

  final NewsCard card;

  /// Injectable submit function (tests); defaults to [StoryReportService.submit].
  final StoryReportCallback? submit;

  @override
  State<StoryReportSheet> createState() => _StoryReportSheetState();
}

class _StoryReportSheetState extends State<StoryReportSheet> {
  final TextEditingController _detailsController = TextEditingController();
  StoryReportReason? _reason;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _submitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final callback = widget.submit ?? StoryReportService.submit;
      await callback(
        StoryReport(card: widget.card, reason: reason, details: _detailsController.text),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      debugPrint('Could not submit story report: $error');
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'இப்போது அனுப்ப முடியவில்லை. இணையத்தைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.inkOf(context);
    final body = AppTheme.bodyOf(context);
    final muted = AppTheme.mutedOf(context);
    final accent = AppTheme.accentOf(context);
    final borderColor = AppTheme.borderOf(context);
    final surface = AppTheme.surfaceOf(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.accentSoftOf(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.flag_outlined, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'தவறு தெரிவிக்க',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'இந்தச் செய்தியில் உள்ள தவறை எங்களுக்குத் தெரியப்படுத்துங்கள்',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _submitting ? null : () => Navigator.of(context).maybePop(),
                  tooltip: 'மூடு',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.article_outlined, size: 16, color: muted),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.card.tamilHeadline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, height: 1.5, fontWeight: FontWeight.w600, color: ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.report_problem_outlined, size: 18, color: accent),
                const SizedBox(width: 6),
                Text(
                  'என்ன தவறு?',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: accent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final reason in StoryReportReason.values) ...[
              _ReasonOption(
                reason: reason,
                selected: _reason == reason,
                onTap: _submitting ? null : () => setState(() => _reason = reason),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              enabled: !_submitting,
              maxLength: StoryReport.maxDetailsLength,
              minLines: 2,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              style: TextStyle(fontSize: 14, height: 1.5, color: ink),
              decoration: InputDecoration(
                hintText: 'கூடுதல் விவரம் (விருப்பத்தேர்வு)',
                hintStyle: TextStyle(fontSize: 13.5, color: muted),
                counterStyle: TextStyle(fontSize: 11.5, color: muted),
                filled: true,
                fillColor: surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accent, width: 1.5),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 18, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(fontSize: 13, height: 1.5, color: body),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _reason == null || _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_submitting ? 'அனுப்புகிறது...' : 'அனுப்பு'),
            ),
            const SizedBox(height: 10),
            Text(
              'உங்கள் பெயர், மின்னஞ்சல் அல்லது சாதன அடையாளம் எதுவும் சேமிக்கப்படாது.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, height: 1.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonOption extends StatelessWidget {
  const _ReasonOption({required this.reason, required this.selected, required this.onTap});

  final StoryReportReason reason;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.inkOf(context);
    final accent = AppTheme.accentOf(context);
    final muted = AppTheme.mutedOf(context);
    final borderColor = AppTheme.borderOf(context);
    final disabled = onTap == null;

    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      child: Opacity(
        opacity: disabled ? 0.6 : 1,
        child: Material(
          color: selected ? AppTheme.accentSoftOf(context) : AppTheme.surfaceOf(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: selected ? accent : borderColor, width: selected ? 1.5 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                    size: 22,
                    color: selected ? accent : muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      reason.label,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
