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

/// Tries [uris] in order (e.g. geo:, Apple Maps, Google Maps web) and stops
/// at the first one an installed app accepts. Never throws.
Future<bool> openFirstAvailable(List<Uri> uris) async {
  for (final uri in uris) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return true;
    } on Object catch (error) {
      logWarn('could not open $uri', error);
    }
  }
  return false;
}
