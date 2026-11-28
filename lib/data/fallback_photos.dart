import 'models/place.dart';

/// General Munich views (free licences, bundled) for cards without their
/// own photo, so every card shows a real picture. Views from a distance
/// only: no single building that could be mistaken for the card's place
/// and no people as the main subject. Picked by a human from Commons and
/// downloaded by `tools/place_photos/fetch_place_photos.dart --fallbacks`.
/// Credits are listed on the Photo credits page.
const fallbackPhotos = <String, PlacePhoto>{
  // Frauenkirche towers and the Alps behind the city
  'munich-alps-cityview': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-alps-cityview.jpg',
    author: 'Guido Radig',
    licence: 'CC BY 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:M%C3%BCnchen_-_Stadtansicht_mit_Alpenpanorama.jpg',
  ),
  // rooftops with the Alps on the horizon
  'munich-alps-rooftops': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-alps-rooftops.jpg',
    author: 'Amrei-Marie',
    licence: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Siemens_-_M%C3%BCnchen_vor_Alpenpanorama.jpg',
  ),
  // skyline with the Frauenkirche from the Olympiapark
  'munich-frauenkirche-skyline': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-frauenkirche-skyline.jpg',
    author: 'Diego Delso',
    licence: 'CC BY-SA 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Vista_panor%C3%A1mica_desde_Olympiapark,_M%C3%BAnich,_Alemania_2012-04-28,_DD_03.JPG',
  ),
  // Isar gravel bank in autumn
  'munich-isar-autumn': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-isar-autumn.jpg',
    author: 'Rufus46',
    licence: 'CC BY-SA 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Weideninsel_Isar_Muenchen-1.jpg',
  ),
  // green Isar water from a bridge
  'munich-isar-weir': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-isar-weir.jpg',
    author: 'Rufus46',
    licence: 'CC BY-SA 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Isar_an_der_Wittelsbacher_Bruecke_Muenchen-5.jpg',
  ),
  // old-town skyline from the Luitpoldhügel
  'munich-luitpoldhuegel-skyline': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-luitpoldhuegel-skyline.jpg',
    author: 'Friedrich Grössing',
    licence: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Luitpoldhuegel-2022.jpg',
  ),
  // view from the Olympiaberg to the Alps
  'munich-olympiaberg-view': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-olympiaberg-view.jpg',
    author: 'Amrei-Marie',
    licence: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Blick_vom_Olympiaberg_auf_den_Central_Tower_M%C3%BCnchen_und_die_ADAC-Zentrale.jpg',
  ),
  // rooftops seen from the Alter Peter tower
  'munich-view-alter-peter': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-view-alter-peter.jpg',
    author: 'Jorge Royan',
    licence: 'CC BY-SA 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Munich_-_View_from_Alter_Peter_tower_-_8246.jpg',
  ),
};

/// The fallbacks in a stable order (sorted by key).
final List<PlacePhoto> fallbackPhotoList = [
  for (final key in fallbackPhotos.keys.toList()..sort()) ?fallbackPhotos[key],
];

/// Preferred fallback for a card: a stable hash of its id (same card, same
/// photo, on every device and every day).
int fallbackIndexFor(String id) {
  if (fallbackPhotoList.isEmpty) return 0;
  final hash = id.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  return hash % fallbackPhotoList.length;
}

/// Gives every photo-less item in [ranked] order a fallback: its preferred
/// one, or the next one in the list when the card right before it would
/// show the same photo. [photoOf] reads an item's own photo (empty = none),
/// [withPhoto] returns the item with a photo set.
List<T> assignFallbackPhotos<T>(
  List<T> ranked, {
  required PlacePhoto Function(T item) photoOf,
  required String Function(T item) idOf,
  required T Function(T item, PlacePhoto photo) withPhoto,
}) {
  final pool = fallbackPhotoList;
  if (pool.isEmpty) return ranked;
  var previous = '';
  final out = <T>[];
  for (final item in ranked) {
    final own = photoOf(item);
    if (!own.isEmpty) {
      previous = own.imageAsset;
      out.add(item);
      continue;
    }
    var index = fallbackIndexFor(idOf(item));
    if (pool.length > 1 && pool[index].imageAsset == previous) index = (index + 1) % pool.length;
    previous = pool[index].imageAsset;
    out.add(withPhoto(item, pool[index]));
  }
  return out;
}
