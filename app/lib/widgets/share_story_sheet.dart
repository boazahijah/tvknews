import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';
import '../services/story_share_service.dart';
import '../theme/app_theme.dart';
import 'brand_mark.dart';
import 'story_share_card.dart';

/// Opens the "share as image" preview sheet for [card].
Future<void> showShareStorySheet(
  BuildContext context, {
  required NewsCard card,
  StoryShareCallback? share,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
    builder: (_) => ShareStorySheet(card: card, share: share),
  );
}

/// Previews the branded [StoryShareCard] and exports it as a 1080×1350 PNG
/// before handing it to the system share sheet.
class ShareStorySheet extends StatefulWidget {
  const ShareStorySheet({super.key, required this.card, this.share});

  final NewsCard card;

  /// Injectable share function (tests); defaults to [StoryShareService.share].
  final StoryShareCallback? share;

  @override
  State<ShareStorySheet> createState() => _ShareStorySheetState();
}

class _ShareStorySheetState extends State<ShareStorySheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _startedPreparing = false;
  bool _preparing = true;
  bool _sharing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startedPreparing) return;
    _startedPreparing = true;
    unawaited(_preparePreview());
  }

  /// Make sure the brand mark used by the card is decoded before the first
  /// capture, so the exported PNG never has an empty badge.
  Future<void> _preparePreview() async {
    try {
      await precacheImage(const AssetImage(BrandMark.assetPath), context);
    } catch (error) {
      debugPrint('Could not preload the share-card brand mark: $error');
    }
    if (!mounted) return;
    setState(() => _preparing = false);
  }

  Future<void> _share() async {
    if (_sharing || _preparing) return;
    setState(() => _sharing = true);
    try {
      // Let the button's busy state paint before the (brief) capture work.
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _boundaryKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) {
        throw StateError('Share card is not ready');
      }
      final image = await boundary.toImage(pixelRatio: StoryShareCard.capturePixelRatio);
      final ByteData? data;
      try {
        data = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (data == null) throw StateError('PNG encoding failed');
      if (!mounted) return;
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
      final card = widget.card;
      final callback = widget.share ?? StoryShareService.share;
      await callback(
        imageBytes: bytes,
        fileName: StoryShareService.fileName(card),
        text: StoryShareService.shareText(card),
        sharePositionOrigin: origin,
      );
    } catch (error, stack) {
      debugPrint('Could not share story as image: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('படத்தைப் பகிர முடியவில்லை. மீண்டும் முயற்சிக்கவும்.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.inkOf(context);
    final muted = AppTheme.mutedOf(context);
    final accent = AppTheme.accentOf(context);
    final borderColor = AppTheme.borderOf(context);
    final busy = _preparing || _sharing;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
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
                  child: Icon(Icons.ios_share_rounded, color: accent, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'செய்தியைப் பகிரவும்',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'நண்பர்களுடன் பங்கிட ஒரு தமிழ் செய்திப் படம்',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'மூடு',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: AspectRatio(
                  aspectRatio: StoryShareCard.logicalSize.width / StoryShareCard.logicalSize.height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.cardShadowOf(context),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: RepaintBoundary(
                          key: _boundaryKey,
                          child: MediaQuery(
                            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                            child: Theme(
                              data: AppTheme.light,
                              child: StoryShareCard(card: widget.card),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: busy ? null : _share,
              icon: _sharing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : const Icon(Icons.ios_share_rounded, size: 19),
              label: Text(
                _sharing
                    ? 'படத்தை உருவாக்குகிறது...'
                    : _preparing
                        ? 'படம் தயாராகிறது...'
                        : 'படமாகப் பகிர்',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'படத்தில் செய்தித் தலைப்பு, சுருக்கம் மற்றும் ${TamilTexts.appName} அடையாளம் இருக்கும். '
              'WhatsApp, Status, Instagram என எங்கும் பகிரலாம்.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, height: 1.5, color: muted),
            ),
            const SizedBox(height: 4),
            Container(
              height: 1,
              color: borderColor.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
