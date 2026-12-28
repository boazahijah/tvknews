import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an external URL. Injectable so widget tests can record taps without
/// launching a real browser.
typedef ExternalLinkOpener = Future<bool> Function(Uri uri);

/// Parses [url] only when it is a real `http`/`https` link with a host.
Uri? parseExternalUri(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
    return null;
  }
  return uri;
}

/// Opens a source / official-government link in the device's external browser.
///
/// Returns `true` when the browser accepted the link; otherwise shows a short
/// Tamil retry message and returns `false`.
Future<bool> openExternalLink(
  BuildContext context,
  String url, {
  ExternalLinkOpener? opener,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final uri = parseExternalUri(url);
  if (uri == null) {
    _showFailure(messenger);
    return false;
  }

  bool launched;
  try {
    final open = opener ?? (target) => launchUrl(target, mode: LaunchMode.externalApplication);
    launched = await open(uri);
  } catch (error) {
    debugPrint('Could not open link $url: $error');
    launched = false;
  }

  if (!launched) {
    _showFailure(messenger);
  }
  return launched;
}

void _showFailure(ScaffoldMessengerState? messenger) {
  messenger?..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('இணைப்பைத் திறக்க முடியவில்லை. இணையத்தைச் சரிபார்க்கவும்.')),
    );
}
