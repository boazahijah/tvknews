import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

import '../config/tamil_texts.dart';
import '../models/news_card.dart';

/// Shares an exported story image + Tamil caption through the system share
/// sheet (WhatsApp, Status, Instagram, Telegram, …).
typedef StoryShareCallback = Future<void> Function({
  required Uint8List imageBytes,
  required String fileName,
  required String text,
  Rect? sharePositionOrigin,
});

class StoryShareService {
  const StoryShareService._();

  static String fileName(NewsCard card) {
    final safeId = card.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return 'arasiyal_seithi_${safeId.isEmpty ? 'story' : safeId}.png';
  }

  static String shareText(NewsCard card) {
    return '${card.tamilHeadline}\n\n${card.tamilSummary}\n\n'
        'மேலும் தவெக மற்றும் விஜய் செய்திகளுக்கு ${TamilTexts.appName} செயலியைப் பயன்படுத்துங்கள்.';
  }

  static Future<void> share({
    required Uint8List imageBytes,
    required String fileName,
    required String text,
    Rect? sharePositionOrigin,
  }) async {
    final file = XFile.fromData(imageBytes, mimeType: 'image/png', name: fileName);
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [fileName],
        text: text,
        subject: TamilTexts.appName,
        title: '${TamilTexts.appName} — செய்தியைப் பகிரவும்',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }
}
