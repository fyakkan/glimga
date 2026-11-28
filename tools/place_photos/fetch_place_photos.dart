// Finds ONE free photo per place in assets/data/places.json via the
// Wikimedia APIs (no key), BUNDLES it into the app as
// assets/images/places/<id>.jpg (max 800 px wide, JPEG ~80) and writes the
// attribution into places.json as "photo": {image_asset, author, licence,
// source_url}. The app never loads photos from the network.
//
// Run from the repo root (on a dev machine, NOT part of the app):
//   dart run tools/place_photos/fetch_place_photos.dart            (pick + bundle, all places)
//   dart run tools/place_photos/fetch_place_photos.dart id1 id2    (pick + bundle, only these)
//   dart run tools/place_photos/fetch_place_photos.dart --bundle   (NO new picks: re-download
//                                                                   the photos already chosen)
//   dart run tools/place_photos/fetch_place_photos.dart --events   (same for events.json ->
//                                                                   assets/images/events/, max 1000 px)
//   dart run tools/place_photos/fetch_place_photos.dart --fallbacks (general Munich photos ->
//                                                                   assets/images/fallback/, prints the
//                                                                   Dart entries for lib/data/fallback_photos.dart)
//
// Wikimedia's User-Agent policy wants contact info. Default: the project's
// repository URL; override with GLIMGA_CONTACT=<url or e-mail>.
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
// dart:io / dart:convert + package:image (dev dependency) for resizing.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const _defaultContact = 'https://github.com/fyakkan/glimga';
final _userAgent = 'GlimgaPlacePhotos/0.2 (${Platform.environment['GLIMGA_CONTACT'] ?? _defaultContact}; '
    'hackaTUM 2026 student project; offline data script) dart:io';
const _placesPath = 'assets/data/places.json';
const _eventsPath = 'assets/data/events.json';
const _assetDir = 'assets/images/places';
const _eventAssetDir = 'assets/images/events';
const _fallbackAssetDir = 'assets/images/fallback';
// Places were bundled at 800 px; events and fallbacks fill a whole card, so 1000 px.
const _maxWidth = 800;
const _maxWidthLarge = 1000;
const _jpegQuality = 80;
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

/// Event id -> German Wikipedia article titles (lead image), like [articles].
const Map<String, List<String>> eventArticles = {
  'christkindlmarkt-marienplatz': ['Münchner Christkindlmarkt'],
  'tollwood-sommer': ['Tollwood-Festival', 'Tollwood'],
  'oktoberfest': ['Oktoberfest'],
  'jakobidult': ['Auer Dult'],
  'kocherlball': ['Kocherlball'],
};

/// Files a human looked at and rejected (wrong subject, wrong season or
/// people as the main subject). Never picked again.
const Set<String> rejectedFiles = {
  'Residenz München Weihnachtsdorf 01.jpg', // entrance hall with a Covid sign, no Christmas village
  'Tollwood,_Múnich,_Alemania,_2012-07-15,_DD_02.jpg', // summer festival site, not the winter one
  'Kocherlball.jpg', // dancing people are the main subject
  '10 m hohe Traube aus Riesenweihnachtskugeln (11547305135).jpg', // art filter + watermark
};

/// Event-specific overrides of [rejectedFiles]: the summer Tollwood photo
/// is right for the summer festival.
const Map<String, Set<String>> allowedFiles = {
  'tollwood-sommer': {'Tollwood,_Múnich,_Alemania,_2012-07-15,_DD_02.jpg'},
};

/// Commons searches for events without a usable article lead image.
const Map<String, String> eventSearches = {
  'weihnachtsdorf-residenz': 'Weihnachtsdorf Kaiserhof Residenz München',
  'tollwood-winter': 'Tollwood Winterfestival Theresienwiese',
  'mittelaltermarkt-wittelsbacherplatz': 'Mittelaltermarkt Wittelsbacherplatz',
  'christkindlmarkt-chinesischer-turm': 'Chinesischer Turm Weihnachtsmarkt München',
  'pink-christmas': 'Pink Christmas Stephansplatz München',
  'weihnachtsmarkt-haidhausen': 'Weißenburger Platz Weihnachtsmarkt',
  'eiszauber-karlsplatz': 'Münchner Eiszauber',
};

/// General Munich views used when a card has no own photo: from a distance,
/// no single building that could be mistaken for the card's place, no
/// people as the main subject. Picked by a human from Commons searches on
/// 2026-11-28 ("File:" = that exact file; otherwise a search). Dropped:
/// Monopteros, Olympiaturm and Glockenspiel (specific places), the
/// Reichenbachbrücke view (Deutsches Museum tower in the middle) and a
/// 960x305 Isar panorama (too low for a portrait card).
const Map<String, String> fallbackSearches = {
  'munich-frauenkirche-skyline': 'Munich skyline Frauenkirche',
  'munich-alps-cityview': 'File:München - Stadtansicht mit Alpenpanorama.jpg',
  'munich-alps-rooftops': 'File:Siemens - München vor Alpenpanorama.jpg',
  'munich-olympiaberg-view': 'File:Blick vom Olympiaberg auf den Central Tower München und die ADAC-Zentrale.jpg',
  'munich-luitpoldhuegel-skyline': 'File:Luitpoldhuegel-2022.jpg',
  'munich-isar-weir': 'File:Isar an der Wittelsbacher Bruecke Muenchen-5.jpg',
  'munich-isar-autumn': 'File:Weideninsel Isar Muenchen-1.jpg',
  'munich-view-alter-peter': 'File:Munich - View from Alter Peter tower - 8246.jpg',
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

  /// Wikimedia thumbnail to download (never stored in places.json).
  final String imageUrl;
  final String author;
  final String licence;
  final String sourceUrl;
}

const _emptyPhoto = {'image_asset': '', 'author': '', 'licence': '', 'source_url': ''};

Map<String, String> _photoJson(String assetPath, Photo p) => {
      'image_asset': assetPath,
      'author': p.author,
      'licence': p.licence,
      'source_url': p.sourceUrl,
    };

Future<Uint8List?> _download(String url) async {
  for (var attempt = 0; attempt < 4; attempt++) {
    await Future<void>.delayed(_pause);
    try {
      final req = await _client.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(seconds: 30));
      final builder = BytesBuilder(copy: false);
      await res.forEach(builder.add);
      if (res.statusCode == 200) return builder.takeBytes();
      final retryAfter = int.tryParse(res.headers.value('retry-after') ?? '') ?? 15 * (attempt + 1);
      stderr.writeln('  download HTTP ${res.statusCode}, waiting ${retryAfter}s');
      await Future<void>.delayed(Duration(seconds: retryAfter));
    } on Object catch (e) {
      stderr.writeln('  download failed ($e), retrying');
      await Future<void>.delayed(Duration(seconds: 5 * (attempt + 1)));
    }
  }
  return null;
}

/// Downloads [photo], scales it to at most [_maxWidth] px wide, saves it as
/// JPEG and returns the asset path (null when anything fails).
Future<String?> bundlePhoto(String placeId, Photo photo, {String dir = _assetDir, int maxWidth = _maxWidth}) async {
  final bytes = await _download(photo.imageUrl);
  if (bytes == null) return null;
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    stderr.writeln('  could not decode the image');
    return null;
  }
  // Max 800 px wide; tall photos also max 800 px high (cards crop to a wide
  // band anyway, so extra height is only bytes).
  final img.Image scaled;
  if (decoded.height > decoded.width && decoded.height > maxWidth) {
    scaled = img.copyResize(decoded, height: maxWidth, interpolation: img.Interpolation.average);
  } else if (decoded.width > maxWidth) {
    scaled = img.copyResize(decoded, width: maxWidth, interpolation: img.Interpolation.average);
  } else {
    scaled = decoded;
  }
  final path = '$dir/$placeId.jpg';
  await Directory(dir).create(recursive: true);
  await File(path).writeAsBytes(img.encodeJpg(scaled, quality: _jpegQuality));
  stdout.writeln('  saved $path (${scaled.width}x${scaled.height}, ${(File(path).lengthSync() / 1024).round()} KB)');
  return path;
}

/// Thumbnail URL (~960 px) of a Commons file page – used by --bundle to
/// re-download a photo that was already picked, without picking again.
Future<String?> _thumbOf(String sourceUrl) async {
  const prefix = 'https://commons.wikimedia.org/wiki/';
  if (!sourceUrl.startsWith(prefix)) return null;
  final title = Uri.decodeComponent(sourceUrl.substring(prefix.length));
  final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
    'action': 'query',
    'prop': 'imageinfo',
    'iiprop': 'url',
    'iiurlwidth': '960',
    'titles': title,
    'format': 'json',
    'formatversion': '2',
  });
  final pages = _map(_map(await _getJson(uri))['query'])['pages'];
  if (pages is! List || pages.isEmpty) return null;
  final infos = _map(pages.first)['imageinfo'];
  if (infos is! List || infos.isEmpty) return null;
  final info = _map(infos.first);
  final thumb = _str(info['thumburl']);
  final url = thumb.isNotEmpty ? thumb : _str(info['url']);
  return _isWikimediaImage(url) ? url : null;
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

Future<Photo?> findPhoto(
  String placeId, {
  Map<String, List<String>> articleMap = articles,
  Map<String, String> searchMap = searches,
  Set<String> skipIds = skip,
}) async {
  if (skipIds.contains(placeId)) {
    stdout.writeln('  skipped after human review (see `skip`)');
    return null;
  }
  final search = searchMap[placeId];
  final candidates = <String>[];
  if (search != null && search.startsWith('File:')) {
    candidates.add(search.substring(5));
  } else if (search != null) {
    candidates.addAll(await _searchFiles(search));
    stdout.writeln('  search "$search": ${candidates.length} files');
  } else {
    for (final title in articleMap[placeId] ?? const <String>[]) {
      final file = await _leadImage(title);
      if (file == null) {
        stderr.writeln('  no free lead image for "$title"');
        continue;
      }
      candidates.add(file);
    }
  }
  for (final file in candidates) {
    if (rejectedFiles.contains(file) && !(allowedFiles[placeId]?.contains(file) ?? false)) {
      stdout.writeln('  rejected by a human: $file');
      continue;
    }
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
String writePhoto(String source, String placeId, Map<String, String> photo) {
  final start = source.indexOf('"id": "$placeId"');
  if (start < 0) return source;
  final next = source.indexOf('"id": "', start + 1);
  final end = next < 0 ? source.length : next;
  var block = source.substring(start, end);
  final value = jsonEncode(photo);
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

/// Picks + bundles one photo per event in events.json (same rules).
Future<void> _events(List<String> ids) async {
  final file = File(_eventsPath);
  var source = await file.readAsString();
  final items = _map(jsonDecode(source))['items'];
  if (items is! List) throw StateError('events.json has no items');
  final missing = <String>[];
  for (final item in items) {
    final id = _str(_map(item)['id']);
    if (id.isEmpty || (ids.isNotEmpty && !ids.contains(id))) continue;
    stdout.writeln(id);
    final photo = await findPhoto(id, articleMap: eventArticles, searchMap: eventSearches, skipIds: const {});
    final asset = photo == null ? null : await bundlePhoto(id, photo, dir: _eventAssetDir, maxWidth: _maxWidthLarge);
    if (photo != null && asset != null) {
      stdout.writeln('  OK ${photo.licence} – ${photo.author}');
      source = writePhoto(source, id, _photoJson(asset, photo));
    } else {
      missing.add(id);
      source = writePhoto(source, id, _emptyPhoto);
    }
  }
  jsonDecode(source);
  await file.writeAsString(source);
  stdout.writeln('\nEvents without a photo: ${missing.join(', ')}');
}

/// Bundles the general Munich fallback photos and prints Dart entries.
Future<void> _fallbacks(List<String> ids) async {
  final lines = <String>[];
  for (final id in fallbackSearches.keys) {
    if (ids.isNotEmpty && !ids.contains(id)) continue;
    stdout.writeln(id);
    final photo = await findPhoto(id, articleMap: const {}, searchMap: fallbackSearches, skipIds: const {});
    final asset = photo == null ? null : await bundlePhoto(id, photo, dir: _fallbackAssetDir, maxWidth: _maxWidthLarge);
    if (photo == null || asset == null) {
      stdout.writeln('  NO PHOTO');
      continue;
    }
    lines.add('  PlacePhoto(imageAsset: ${jsonEncode(asset)}, author: ${jsonEncode(photo.author)}, '
        'licence: ${jsonEncode(photo.licence)}, sourceUrl: ${jsonEncode(photo.sourceUrl)}),');
  }
  stdout.writeln('\n--- Dart entries ---\n${lines.join('\n')}');
}

Future<void> main(List<String> args) async {
  final ids0 = args.where((a) => !a.startsWith('--')).toList();
  if (args.contains('--events')) {
    stdout.writeln('User-Agent: $_userAgent');
    await _events(ids0);
    _client.close();
    return;
  }
  if (args.contains('--fallbacks')) {
    stdout.writeln('User-Agent: $_userAgent');
    await _fallbacks(ids0);
    _client.close();
    return;
  }
  final bundleOnly = args.contains('--bundle');
  final ids = args.where((a) => !a.startsWith('--')).toList();
  stdout.writeln('User-Agent: $_userAgent');
  final file = File(_placesPath);
  var source = await file.readAsString();
  final decoded = _map(jsonDecode(source));
  final items = decoded['items'];
  if (items is! List) throw StateError('places.json has no items');

  var found = 0;
  var total = 0;
  final missing = <String>[];
  for (final item in items) {
    final map = _map(item);
    final id = _str(map['id']);
    if (id.isEmpty || (ids.isNotEmpty && !ids.contains(id))) continue;
    total++;
    stdout.writeln(id);
    Photo? photo;
    if (bundleOnly) {
      // Same file as before: keep author/licence/source, only re-download.
      final old = _map(map['photo']);
      final sourceUrl = _str(old['source_url']);
      if (sourceUrl.isEmpty) {
        stdout.writeln('  no photo picked, skipped');
        missing.add(id);
        continue;
      }
      final thumb = await _thumbOf(sourceUrl);
      if (thumb != null) photo = Photo(thumb, _str(old['author']), _str(old['licence']), sourceUrl);
    } else {
      photo = await findPhoto(id);
    }
    final asset = photo == null ? null : await bundlePhoto(id, photo);
    if (photo != null && asset != null) {
      found++;
      stdout.writeln('  OK ${photo.licence} – ${photo.author}');
      source = writePhoto(source, id, _photoJson(asset, photo));
    } else {
      missing.add(id);
      // In --bundle mode a failed download keeps the old entry untouched.
      if (!bundleOnly) source = writePhoto(source, id, _emptyPhoto);
    }
  }
  jsonDecode(source); // still valid JSON?
  await file.writeAsString(source);
  _client.close();
  stdout.writeln('\n$found/$total places have a bundled photo. Without: ${missing.join(', ')}');
}
