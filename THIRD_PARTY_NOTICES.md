# Third-party notices

The Glimga source code is MIT-licensed (see [LICENSE](LICENSE)). The following content is not ours
and keeps its own licence.

## Photos – Wikimedia Commons

Every bundled photo (`assets/images/places/`, `assets/images/events/`, `assets/images/fallback/`) is a
freely licensed file from [Wikimedia Commons](https://commons.wikimedia.org/) (CC0, CC BY or CC BY-SA,
individual per file), resized for the app. Author, licence and source page are stored next to each
photo and shown in the app on the **Photo credits** page (Me menu):

- places: `photo` field in [assets/data/places.json](assets/data/places.json)
- events: `photo` field in [assets/data/events.json](assets/data/events.json)
- general Munich views: [lib/data/fallback_photos.dart](lib/data/fallback_photos.dart)

A test (`test/settings/photo_credits_test.dart`) fails if any bundled photo has no credit. The
screenshots in `docs/screenshots/` show some of these photos inside the app.

## Map data and tiles – OpenStreetMap

Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, available under the
[Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/). Map tiles are loaded from
tile.openstreetmap.org (subject to the OSM tile usage policy); the attribution is shown on every map.

## Routing – OSRM / FOSSGIS

Walking routes are computed with [OSRM](https://project-osrm.org/) (BSD-2-Clause) on the routing
service of [FOSSGIS e.V.](https://routing.openstreetmap.de/) (routed-foot profile), on OpenStreetMap
data (© OpenStreetMap contributors, ODbL). The ready-made walks are pre-computed at build time
(`tools/walk_routes/build_routes.py`); "I want to go somewhere" asks the service at runtime. A
production version would use its own routing server.

## Weather – Open-Meteo

Weather data by [Open-Meteo.com](https://open-meteo.com/), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Coordinates and facts

Place coordinates were checked against Wikipedia and OpenStreetMap (Nominatim); facts for the "secret
of the day" against Wikipedia (sources per item in [docs/DATA_SOURCES.md](docs/DATA_SOURCES.md)).
All texts are written in our own words.

## Fonts

- **Figtree** – SIL Open Font License 1.1, bundled in `assets/google_fonts/` with its
  [OFL.txt](assets/google_fonts/OFL.txt).

## Icons

- **Phosphor Icons** via the `phosphor_flutter` package – MIT License.

## Software packages

Flutter and the Dart/Flutter packages listed in `pubspec.yaml` keep their own licences (mostly BSD,
MIT and Apache 2.0); the app lists them under About & privacy → Open-source licences.

## Name and logo

The Glimga name, logo and mascot (`assets/branding/`) belong to the Glimga team and are not covered
by the MIT licence.
