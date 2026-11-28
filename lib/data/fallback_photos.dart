import 'models/place.dart';

/// General Munich photos (free licences, bundled) for cards without their
/// own photo, so every card shows a real picture. Picked and downloaded by
/// `tools/place_photos/fetch_place_photos.dart --fallbacks`, reviewed by a
/// human. Attribution is shown in "More info" like for every other photo.
const fallbackPhotos = <String, PlacePhoto>{
  'munich-frauenkirche-skyline': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-frauenkirche-skyline.jpg',
    author: 'Diego Delso',
    licence: 'CC BY-SA 3.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Vista_panor%C3%A1mica_desde_Olympiapark,_M%C3%BAnich,_Alemania_2012-04-28,_DD_03.JPG',
  ),
  'munich-monopteros': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-monopteros.jpg',
    author: 'Rufus46',
    licence: 'CC BY-SA 3.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Englischer_Garten_Monopteros_Herbst-9.jpg',
  ),
  'munich-isar': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-isar.jpg',
    author: '-wuppertaler',
    licence: 'CC BY-SA 4.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:GER_M%C3%BCnchen,_Reichenbachbr%C3%BCcke_001.jpg',
  ),
  'munich-olympiapark': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-olympiapark.jpg',
    author: 'Mike is Michi',
    licence: 'CC BY-SA 4.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Olympiaturm_above_the_Olympiasee_Munich_2026.JPG',
  ),
  'munich-marienplatz': PlacePhoto(
    imageAsset: 'assets/images/fallback/munich-marienplatz.jpg',
    author: 'Christoph Braun',
    licence: 'CC0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:2019-11-16,_Glockenspiel,_Neues_M%C3%BCnchner_Rathaus,_IMG_7463_edit_Christoph_Braun.jpg',
  ),
};

/// Which general photo suits a category best (same card -> same photo).
const _byCategory = <String, String>{
  'park': 'munich-monopteros',
  'garden': 'munich-monopteros',
  'beergarden': 'munich-monopteros',
  'water': 'munich-isar',
  'swimming': 'munich-isar',
  'view': 'munich-olympiapark',
  'kids': 'munich-olympiapark',
  'animals': 'munich-olympiapark',
  'festival': 'munich-frauenkirche-skyline',
  'sight': 'munich-frauenkirche-skyline',
  'church': 'munich-frauenkirche-skyline',
  'museum': 'munich-frauenkirche-skyline',
  'christmas_market': 'munich-marienplatz',
  'market': 'munich-marienplatz',
  'square': 'munich-marienplatz',
  'food': 'munich-marienplatz',
  'ice_skating': 'munich-marienplatz',
};

/// A general Munich photo for a card, chosen deterministically: by category
/// first, otherwise by a stable hash of the id. Empty only if no fallback
/// photo is bundled at all.
PlacePhoto fallbackPhotoFor({required String category, required String id}) {
  final byCategory = fallbackPhotos[_byCategory[category]];
  if (byCategory != null) return byCategory;
  if (fallbackPhotos.isEmpty) return PlacePhoto.none;
  final keys = fallbackPhotos.keys.toList()..sort();
  final hash = id.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  return fallbackPhotos[keys[hash % keys.length]] ?? PlacePhoto.none;
}
