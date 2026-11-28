import 'package:url_launcher/url_launcher.dart';

import 'log.dart';

/// Opens an https link in the browser. Returns `false` instead of throwing.
Future<bool> openExternalUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object catch (error) {
    logWarn('could not open $url', error);
    return false;
  }
}
