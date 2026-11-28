// Finds ONE free photo per place in assets/data/places.json via the
// Wikimedia APIs (no key) and writes it into places.json as "photo".
//
// Run from the repo root (on a dev machine, NOT part of the app):
//   dart run tools/place_photos/fetch_place_photos.dart            (all places)
//   dart run tools/place_photos/fetch_place_photos.dart id1 id2    (only these)
//
// Rules:
// - The photo is the lead image of the place's German Wikipedia article,
//   restricted to free files (pageimages pilicense=free), looked up on
//   Wikimedia Commons for author, licence and the source page.
// - Only CC0 / Public domain / CC BY / CC BY-SA are accepted (no NC, no ND,
//   no "fair use", nothing unknown).
// - Files whose Commons categories say people are the main subject
//   (portraits, crowds, surfers, ...) are skipped.
// - The ~800 px thumbnail URL must answer HTTP 200, otherwise skipped.
// - Nothing is ever guessed: no result = empty photo fields.
//
// Only dart:io / dart:convert, so it runs with the plain Dart SDK.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _userAgent = 'GlimgaPlacePhotos/0.1 (hackaTUM 2026 student project; offline data script)';
const _placesPath = 'assets/data/places.json';
// Wikimedia snaps thumbnails to standard widths (800 is served as 960).
const _thumbWidths = [800, 960];

/// Place id -> German Wikipedia article titles to try, in order.
const Map<String, List<String>> articles = {
  'eisbach-wave': ['Eisbachwelle'],
  'monopteros': ['Monopteros (München)'],
  'chinesischer-turm': ['Chinesischer Turm (München)'],
  'kleinhesseloher-see': ['Kleinhesseloher See'],
  'viktualienmarkt': ['Viktualienmarkt'],
  'marienplatz-glockenspiel': ['Neues Rathaus (München)', 'Marienplatz (München)'],
  'alter-peter': ['St. Peter (München)'],
  'frauenkirche-teufelstritt': ['Frauenkirche (München)'],
  'asamkirche': ['Asamkirche (München)'],
  'deutsches-museum': ['Deutsches Museum'],
  'pinakothek-der-moderne': ['Pinakothek der Moderne'],
  'alte-pinakothek': ['Alte Pinakothek'],
  'museum-brandhorst': ['Museum Brandhorst'],
  'lenbachhaus': ['Städtische Galerie im Lenbachhaus'],
  'bmw-welt': ['BMW Welt'],
  'olympiaberg': ['Olympiaberg'],
  'sea-life': ['Sea Life München', 'Sea Life Centre München'],
  'hofgarten': ['Hofgarten (München)'],
  'nymphenburg-park': ['Schlosspark Nymphenburg'],
  'botanischer-garten': ['Botanischer Garten München-Nymphenburg'],
  'museum-mensch-natur': ['Museum Mensch und Natur'],
  'westpark': ['Westpark (München)'],
  'flaucher': ['Flaucher'],
  'muellersches-volksbad': ['Müllersches Volksbad'],
  'tierpark-hellabrunn': ['Tierpark Hellabrunn'],
  'bavaria-theresienwiese': ['Bavaria (Statue)', 'Ruhmeshalle (München)'],
  'koenigsplatz': ['Königsplatz (München)'],
  'gaertnerplatz': ['Gärtnerplatz'],
  'hirschgarten': ['Hirschgarten (München)'],
  'luitpoldpark': ['Luitpoldpark (München)'],
  'hofbraeuhaus': ['Hofbräuhaus am Platzl'],
  'residenz': ['Münchner Residenz', 'Residenz (München)'],
  'karlsplatz-brunnen': ['Karlsplatz (München)'],
  'maximilianeum': ['Maximilianeum'],
  'friedensengel': ['Friedensdenkmal (München)'],
};

/// Commons searches for places where the article's lead image does not
/// show the place itself (aerial of a whole park, a side stream, a map).
/// Used INSTEAD of the lead image for these ids.
const Map<String, String> searches = {
  'monopteros': 'Monopteros Englischer Garten München',
  'flaucher': 'Flaucher Isar München',
  'karlsplatz-brunnen': 'Stachus Brunnen München',
};

/// Reviewed by a human on 2026-11-28 and left WITHOUT a photo:
/// - eisbach-wave: every free photo of the wave shows a surfer (a person)
///   as the main subject; the article's lead image shows a different stream.
/// - botanischer-garten: lead image is a PDF map; Commons search only gave
///   plant close-ups that do not show the garden itself.
const Set<String> skip = {'eisbach-wave', 'botanischer-garten'};

final _peopleWords = RegExp(
  r'\b(people|persons|portrait|portraits|men|women|man|woman|children|girls|boys|crowd|crowds|'
  r'surfers|surfing people|selfies|faces|tourists|visitors|musicians|performers)\b',
  caseSensitive: false,
);

final _notAPhoto = RegExp(
  r'(karte|(^|[^a-z])map([^a-z]|$)|lageplan|(^|[^a-z])plan([^a-z]|$)|logo|wappen|grundriss)',
  caseSensitive: false,
);

/// Hosts Wikimedia serves thumbnails from.
bool _isWikimediaImage(String url) =>
    url.startsWith('https://upload.wikimedia.org/') || url.startsWith('https://thumb.wikimedia.org/');

final _client = HttpClient()..userAgent = _userAgent;

/// Wikimedia asks API clients to go slowly: one request at a time with a
/// pause, and to honour Retry-After on HTTP 429.
const _pause = Duration(milliseconds: 1500);

Future<Object?> _getJson(Uri uri) async {
  for (var attempt = 0; attempt < 5; attempt++) {
    await Future<void>.delayed(_pause);
    try {
      final req = await _client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 20));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode == 200) return jsonDecode(body);
      final retryAfter = int.tryParse(res.headers.value('retry-after') ?? '') ?? 15 * (attempt + 1);
      stderr.writeln('  HTTP ${res.statusCode}, waiting ${retryAfter}s');
      await Future<void>.delayed(Duration(seconds: retryAfter));
    } on Object catch (e) {
      stderr.writeln('  request failed ($e), retrying');
      await Future<void>.delayed(Duration(seconds: 5 * (attempt + 1)));
    }
  }
  return null;
}

Future<int> _status(String url) async {
  await Future<void>.delayed(_pause);
  try {
    final req = await _client.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 20));
    await res.drain<void>();
    return res.statusCode;
  } on Object {
    return -1;
  }
}

Map<String, Object?> _map(Object? v) => v is Map<String, Object?> ? v : const {};

String _str(Object? v) => v is String ? v : '';

/// Lead image file name of a German Wikipedia article (free files only).
Future<String?> _leadImage(String title) async {
  final uri = Uri.https('de.wikipedia.org', '/w/api.php', {
    'action': 'query',
    'prop': 'pageimages',
    'piprop': 'name',
    'pilicense': 'free',
    'redirects': '1',
    'titles': title,
    'format': 'json',
    'formatversion': '2',
  });
  final pages = _map(_map(await _getJson(uri))['query'])['pages'];
  if (pages is! List || pages.isEmpty) return null;
  final page = _map(pages.first);
  if (page['missing'] == true) return null;
  final name = _str(page['pageimage']);
  return name.isEmpty ? null : name;
}

String _stripHtml(String html) => html
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool _freeLicence(String short) {
  final l = short.toLowerCase();
  if (l.contains('nc') || l.contains('nd') || l.contains('fair') || l.contains('non-free')) return false;
  return l.startsWith('cc0') ||
      l.startsWith('cc by') ||
      l.startsWith('cc-by') ||
      l.startsWith('public domain') ||
      l == 'pd' ||
      l.startsWith('pd-');
}

class Photo {
  Photo(this.imageUrl, this.author, this.licence, this.sourceUrl);

  final String imageUrl;
  final String author;
  final String licence;
  final String sourceUrl;

  Map<String, String> toJson() => {
        'image_url': imageUrl,
        'author': author,
        'licence': licence,
        'source_url': sourceUrl,
      };
}

Future<Photo?> _commonsPhoto(String fileName, int width) async {
  final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
    'action': 'query',
    'prop': 'imageinfo|categories',
    'iiprop': 'url|extmetadata|mime|size',
    'iiurlwidth': '$width',
    'cllimit': '50',
    'titles': 'File:$fileName',
    'format': 'json',
    'formatversion': '2',
  });
  final pages = _map(_map(await _getJson(uri))['query'])['pages'];
  if (pages is! List || pages.isEmpty) return null;
  final page = _map(pages.first);
  final infos = page['imageinfo'];
  if (infos is! List || infos.isEmpty) {
    stderr.writeln('  no imageinfo (not on Commons?)');
    return null;
  }
  final info = _map(infos.first);
  final mime = _str(info['mime']);
  // Photos only: PNG/SVG are almost always maps, plans or logos.
  if (mime != 'image/jpeg' || _notAPhoto.hasMatch(fileName)) {
    stderr.writeln('  skipped: not a photo ($mime, $fileName)');
    return null;
  }
  final meta = _map(info['extmetadata']);
  String metaValue(String key) => _stripHtml(_str(_map(meta[key])['value']));

  final licence = metaValue('LicenseShortName');
  if (metaValue('NonFree').isNotEmpty || !_freeLicence(licence)) {
    stderr.writeln('  skipped: licence "$licence"');
    return null;
  }

  final categories = page['categories'];
  final catTitles = categories is List ? categories.map((c) => _str(_map(c)['title'])).toList() : <String>[];
  final peopleCat = catTitles.where(_peopleWords.hasMatch).toList();
  if (peopleCat.isNotEmpty) {
    stderr.writeln('  skipped: people as subject (${peopleCat.first})');
    return null;
  }

  var author = metaValue('Artist');
  // Commons placeholder: "No machine-readable author provided. X assumed (...)".
  final assumed = RegExp(r'No machine-readable author provided\. (.+?) assumed').firstMatch(author);
  if (assumed != null) author = '${assumed.group(1)} (assumed)';
  if (author.isEmpty) author = metaValue('Credit');
  if (author.isEmpty) {
    stderr.writeln('  skipped: no author');
    return null;
  }
  if (author.length > 80) author = '${author.substring(0, 77)}...';

  final thumb = _str(info['thumburl']);
  final source = _str(info['descriptionurl']);
  if (!_isWikimediaImage(thumb) || !source.startsWith('https://commons.wikimedia.org/')) {
    stderr.writeln('  skipped: unexpected URLs ($thumb, $source)');
    return null;
  }
  return Photo(thumb, author, licence, source);
}

/// File names (without "File:") from a Commons full-text search.
Future<List<String>> _searchFiles(String query) async {
  final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
    'action': 'query',
    'list': 'search',
    'srsearch': '$query filetype:bitmap',
    'srnamespace': '6',
    'srlimit': '8',
    'format': 'json',
    'formatversion': '2',
  });
  final hits = _map(_map(await _getJson(uri))['query'])['search'];
  if (hits is! List) return const [];
  return [
    for (final h in hits)
      if (_str(_map(h)['title']).startsWith('File:')) _str(_map(h)['title']).substring(5),
  ];
}

Future<Photo?> findPhoto(String placeId) async {
  if (skip.contains(placeId)) {
    stdout.writeln('  skipped after human review (see `skip`)');
    return null;
  }
  final search = searches[placeId];
  final candidates = <String>[];
  if (search != null) {
    candidates.addAll(await _searchFiles(search));
    stdout.writeln('  search "$search": ${candidates.length} files');
  } else {
    for (final title in articles[placeId] ?? const <String>[]) {
      final file = await _leadImage(title);
      if (file == null) {
        stderr.writeln('  no free lead image for "$title"');
        continue;
      }
      candidates.add(file);
    }
  }
  for (final file in candidates) {
    stdout.writeln('  candidate: $file');
    for (final width in _thumbWidths) {
      final photo = await _commonsPhoto(file, width);
      if (photo == null) break; // licence/people/author problems do not depend on the width
      final status = await _status(photo.imageUrl);
      if (status == 200) return photo;
      stderr.writeln('  thumbnail ${width}px answered HTTP $status');
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }
  return null;
}

/// Writes/replaces one `"photo": {...}` line per place, keeping the rest of
/// the hand-formatted file untouched.
String writePhoto(String source, String placeId, Photo? photo) {
  final start = source.indexOf('"id": "$placeId"');
  if (start < 0) return source;
  final next = source.indexOf('"id": "', start + 1);
  final end = next < 0 ? source.length : next;
  var block = source.substring(start, end);
  final value = jsonEncode(photo?.toJson() ?? const {'image_url': '', 'author': '', 'licence': '', 'source_url': ''});
  final photoLine = RegExp(r',\n      "photo": \{[^\n]*\}');
  block = block.replaceAll(photoLine, '');
  final urlLine = RegExp(r'("muenchen_de_url": "[^"\n]*")');
  final match = urlLine.firstMatch(block);
  if (match == null) {
    stderr.writeln('  WARNING: no muenchen_de_url line for $placeId, not written');
    return source;
  }
  block = block.replaceRange(match.end, match.end, ',\n      "photo": $value');
  return source.replaceRange(start, end, block);
}

Future<void> main(List<String> args) async {
  final file = File(_placesPath);
  var source = await file.readAsString();
  final decoded = _map(jsonDecode(source));
  final items = decoded['items'];
  if (items is! List) throw StateError('places.json has no items');

  var found = 0;
  final missing = <String>[];
  for (final item in items) {
    final id = _str(_map(item)['id']);
    if (id.isEmpty || (args.isNotEmpty && !args.contains(id))) continue;
    stdout.writeln(id);
    final photo = await findPhoto(id);
    if (photo != null) {
      found++;
      stdout.writeln('  OK ${photo.licence} – ${photo.author}');
    } else {
      missing.add(id);
    }
    source = writePhoto(source, id, photo);
  }
  jsonDecode(source); // still valid JSON?
  await file.writeAsString(source);
  _client.close();
  final total = args.isEmpty ? items.length : args.length;
  stdout.writeln('\n$found/$total places have a photo. Without: ${missing.join(', ')}');
}
