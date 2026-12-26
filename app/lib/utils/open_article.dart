import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/news_card.dart';
import '../services/analytics_service.dart';

/// Logs `article_opened` and opens the publisher's page in the external browser.
Future<void> openOriginalArticle(BuildContext context, NewsCard card) async {
  await AnalyticsService.logArticleOpened(card);

  final uri = Uri.tryParse(card.originalUrl.trim());
  var opened = false;
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('Could not open article URL: $error');
    }
  }

  if (!opened && context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('இணைப்பைத் திறக்க முடியவில்லை')),
    );
  }
}
