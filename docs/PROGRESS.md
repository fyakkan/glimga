# Glimga – Progress

Feature freeze: **Sunday 06:00 Berlin**. Last update: Sat 28 Nov 2026 16:30 (Phase 3 verified on Android emulators).

## Checklist

- [x] Scaffold + security (analysis_options, .gitignore, .claude/settings.json, permissions, secret scan)
- [x] Theme + responsive layout + onboarding + prefs
- [x] Today screen + weather (Open-Meteo, 5 s timeout, cache, demo fallback)
- [x] Suggestion engine + swipe + filters + demo switch
- [x] UI reskin (Phase 1.5): Glimga theme tokens, iOS-style interactions, no emoji
- [x] Sheets close on drag-down (iOS-style)
- [x] Tab shell: Today / Surprise / Walk / Me (bottom bar on phones, rail on tablets)
- [x] Swipe made obvious (deck, one-time peek, first-use hint)
- [x] Smile unlock (camera + ML Kit + Skip path) – needs a real device test
- [x] Bingo of the day
- [x] Event of the day
- [x] Tiny mission (streak, demo controls)
- [x] Good news card (sample items labelled)
- [x] Glimmer Walk "Surprise me" (OSM map, Open in Maps)
- [x] Place photos (Wikimedia Commons script + app)
- [x] Skeletons + loading/empty/error states everywhere
- [x] Walk mode A "I want to go somewhere" (3 destinations)
- [x] Phase 3 on Android emulators (phone API 36 + tablet API 34): tiles, photos, offline, Open in Maps, haptics
- [ ] Phase 3 + smile unlock on a real Android phone (real face, front camera, real network)
- [ ] News pipeline (tools/news_pipeline, Python, offline)
- [ ] Real data verification (event dates 2026, place hours, muenchen.de URLs, open data exports)
- [ ] Responsive check on devices (small phone / large phone / tablet portrait + landscape)
- [ ] Polish pass (animations, empty/error states, big-text check, app icon)
- [ ] Release APK on demo phone
- [ ] iOS build on real iPhone (needs Mac + Xcode + signing)
- [ ] Backup demo video

## Done (Phase 1)

- Project scaffolded in place (`de.glimga.glimga`), Android + iOS only.
- Android: INTERNET + CAMERA permissions, https `<queries>` for url_launcher, `minSdk 24`, label "Glimga".
- iOS: deployment target 15.5 (Podfile + Xcode project), `NSCameraUsageDescription`,
  `PERMISSION_CAMERA=1` for permission_handler, de/en localizations.
- Nunito bundled in `assets/google_fonts/`, `allowRuntimeFetching = false`, OFL licence registered.
- Theme: warm palette (all text pairs WCAG AA, checked), radius 24 cards, ≥56 dp buttons, body ≥18 sp.
- Responsive helper (`core/responsive.dart`): compact <600, medium 600–840, expanded >840.
  Today uses one column on phones, two columns on tablets.
- Onboarding (language, from Munich?, company) + Settings (same + saved ideas + replay intro + about/licences).
- Seed data: 35 places, 12 events (all `verified: false`), 23 missions, 36 bingo items, 21 phrases,
  4 walks, demo weather, 5 sample news items. All `muenchen_de_url` empty.
- 73 tests: JSON parsing with broken input, seed data integrity, sun times, weather fallbacks,
  engine rules, filter combinations, widget tests (phone, small phone @1.3x, tablet portrait/landscape,
  save via button, details sheet, full onboarding).
- Verified on Android emulators (Medium Phone API 36 + Pixel Tablet landscape) with live Open-Meteo:
  onboarding (DE), Today, details sheet, demo switch (rain, Advent + sun), swipe right → saved.
  `flutter build ios --no-codesign` succeeds (pods + ML Kit link, target 15.5).
- UX fixes from device testing: cards no longer scroll inside the page (glanceable card + "More info"
  sheet), Next / "I'll do it" visible without scrolling on phones, header moves to the right column on
  tablets, demo-mode banner wraps instead of truncating.

## Done (Phase 1.5 – UI reskin)

- Tokens in `lib/theme/glimga_theme.dart` (cream / navy / amber glimmer / teal, all pairs AA-checked),
  Figtree bundled (OFL) instead of Nunito, Material Symbols Rounded icons (`glimga_icons.dart`).
- Structure from the community UI kit (walkthrough, home, profile frames): big left-aligned display
  titles, flat 1.5 px bordered cards (radius 12), dark info box for "why now", underlined tabs,
  hairline separators, pill primary CTA.
- iOS-style on both platforms: `GlimgaScrollBehavior` (bounce, no stretch/glow), no ripple anywhere,
  `GlimgaPressable` dim/scale feedback, Cupertino page transitions, CupertinoSwitch, iOS-style
  pull-to-refresh and activity indicator. Haptic selection click on main buttons.
- All emoji removed from lib/ and assets/ (incl. `emoji` fields in missions/bingo/news JSON and
  models); `test/no_emoji_test.dart` guards it. 80 tests.
- Verified on phone + tablet emulators: bounce at the bottom (springs back), press dims without
  ripple, card swipe still works, buttons visible without scrolling on phone and tablet landscape.

## Done (Phase 2)

- Sheets: `showGlimgaSheet` (DraggableScrollableSheet, clamping physics) – drag down on content closes.
- Shell: IndexedStack keeps tab state; hidden tabs pause tickers; `ShellTabScope` tells a tab if it is
  visible. Phone bottom bar (labels shrink-to-fit, >= 14 sp), tablet NavigationRail-style rail.
  DE tab labels: Heute / Lächeln / Bummel / Ich (short on purpose for 1.3x text).
- Me tab: settings + saved ideas + real weekly glimmer counter (counts "I'll do it" on this device).
- Walk tab: finished intro, two disabled options marked "Soon".
- Swipe: visible deck (offset + scale), gentle tilt, one-time peek (prefs flag), first-use hint;
  demo switch resets both.
- Surprise: `SmileService` interface (ML Kit implementation + test fakes), `SmileGate` (>= 0.7 for
  0.5 s, 10 s no-face), live meter, Skip always visible, camera released on tab switch/background.
  Unlock lasts for the day. Confetti = drawn stars, scaled by smile; skipped when reduce-motion is on.
  Bingo 3x3 by date + season, stored per date, line/full-card celebrations. Event of the day via the
  engine with a place fallback; unverified events say "usually in Advent", never exact dates/times.
- Fixes found while verifying on emulators: camera permission dialog (app `inactive`) no longer
  cancels the start; "Try again" after a camera failure; nav rail full height; shell keeps one stable
  structure so a 0x0 first frame on cold start no longer leaves the pages under the rail; bingo uses
  two columns only >= 840 dp and shrinks long words (max 20 %) instead of breaking them mid-word.
- 116 tests.

## Done (Phase 3)

- **Tiny mission** (`features/mission/`): one per day, deterministic by date + season, outdoor missions
  (`"outdoor": true` in missions.json) skipped on rain/snow. Done is stored per date
  (`mission_done_v1`, "date=id"); once done the mission is kept even if the weather changes. Calm
  streak ("3-day streak"; streak survives until the day is over; no guilt wording). Done missions
  count toward "glimmers this week" on Me. Confetti + haptic. Demo: "Reset mission", "Set streak to
  5" (the 5 days before today; tap Done to see 6).
- **3 good things** (`features/good_news/`): newest 3 from good_news.json, headline + our summary +
  source + "Read" (only when an https URL exists). All shipped items are `"sample": true` and show a
  visible "Sample" label plus a note "Samples, not real news". Skeleton / empty / error states.
- **Glimmer Walk "Surprise me"** (`features/glimmer_walk/`): flutter_map + OSM tiles
  (`userAgentPackageName: de.glimga.glimga`, visible "© OpenStreetMap contributors"), numbered markers,
  dashed straight lines, "Straight lines show direction, not the exact path.", stop list with walking
  minutes and "Open in Maps" (geo: on Android, Apple Maps on iOS, Google Maps web fallback). Walk of
  the day by date; rain/snow -> shortest walk. 3+ tile errors -> calm offline message + Try again;
  the stop list keeps working. Tablet landscape: map left, list right.
- **Walk data:** stops reference `places.json` via `place_id` (one source of coordinates). Checked
  against de.wikipedia coordinates: fixed Friedensengel (~250 m off), Monopteros (~85 m),
  Olympiaberg (~140 m, now the summit). Kunstareal walk: Alter Botanischer Garten is not in
  places.json, so that stop was replaced by the Alte Pinakothek lawn. A walk with an unknown place or
  a stop outside Munich is dropped, never guessed.
- **Walk mode A**: destination picker (Marienplatz, Englischer Garten, Olympiapark) -> one curated
  route each in `assets/data/routes.json` (3-4 waypoints, last = destination), same map view.
  Waypoints are places.json places; the only extra point (Olympiaturm) carries Wikipedia-checked
  coordinates.
- **Place photos:** `dart run tools/place_photos/fetch_place_photos.dart [ids]` (Dart, dart:io only;
  python on this Mac has no CA certs). Article lead image (or Commons search for a few places),
  licence must be CC0/PD/CC BY/CC BY-SA, people-category filter, JPEG only, thumbnail must return
  200. Stored as `"photo": {image_url, author, licence, source_url}`. 31/35 places have a photo;
  eisbach-wave and botanischer-garten were reviewed by eye and left empty (surfer as main subject /
  only plant close-ups); flaucher + karlsplatz via search. App: `cached_network_image` with an
  identifying User-Agent (Wikimedia returns 403 without one), shimmer while loading, drawn fallback on
  error, attribution "Photo: author, licence, Wikimedia Commons" (links to the source page) in More
  info. Card photo band ~30 % of the card; slim drawn strip when there is no photo (events); no band
  on cards < 340 dp (small phone at 1.3x) so title + "why now" keep their room.
- **States:** `Skeleton` (theme shimmer, rests after ~8 s, static with reduce-motion), `SkeletonCard`,
  `ContentGate` (loading / error with Try again). Skeletons for weather, deck, mission, news, map,
  bingo, event, saved ideas, route picker. The centred `LoadingView` spinner is gone.
- Fixes: swipe peek controller was created lazily inside dispose() (assertion when no card was ever
  shown); German "Nächster" -> "Weiter" (broke mid-word at 1.3x); phone card taller at 1.0x.
- 168 tests (mission, streak, good news states, walk choice/rain/offline, routes, photos, states).

## Verification (Phase 3)

- No Android SDK / Xcode on the Mac used for Phase 3 -> **no phone or emulator run**.
- Instead: real screens rendered to PNG inside `flutter test` with the real fonts + icon font
  (temporary test, not committed): Today on 390x844 EN, 360x740 DE @1.3x, tablet 1280x800 and
  800x1280; Walk "Surprise me" phone; route tablet landscape; route picker DE @1.3x; More info sheet.
  Found and fixed the card layout issues listed above.
- NOT verified: real OSM tiles rendering (flutter_map's tile cache needs path_provider, absent in
  tests), photos actually displaying (URLs return 200 with the app's User-Agent, checked with curl),
  offline map on a device, "Open in Maps" intents, haptics, iOS anything.

## Verification (Phase 3 on emulators, Sat 28 Nov 16:20)

Debug APK on `emulator-5554` (Medium Phone, API 36, 1080x2400, DE) and `emulator-5556`
(tablet, API 34, 2560x1600 landscape, EN). All checked by screenshot + logcat:

- Today: live Open-Meteo weather (0 °C, cloudy, dry). Place cards show the Wikimedia photo band
  (Müller'sches Volksbad); events show the drawn strip. More info shows the photo + attribution link.
- Walk "Surprise me": real OSM tiles, numbered markers, dashed lines, "© OpenStreetMap-Mitwirkende".
- "In Karten öffnen" -> `geo:` intent -> Google Maps opens with an "Asamkirche" pin at the right spot.
- Airplane mode, route "Olympiapark" (tiles not cached): calm "Hoppla!" map message, stop list keeps
  working; network back + "Nochmal versuchen" -> tiles load.
- Cold start in airplane mode: cached weather + "Offline – letztes bekanntes Wetter", no errors in
  logcat (only the expected tile host lookup failures, printed in debug).
- Mission: demo "Reset mission" + "Set streak to 5" -> Done -> star confetti, "6 Tage am Stück".
  Haptics confirmed via `dumpsys vibrator_manager`: mediumImpact (KEYBOARD_TAP) on Done,
  selectionClick (CLOCK_TICK) on button presses.
- Tablet landscape: Today two columns (card left, header/mission/filters right), Walk map left +
  stop list right, rail navigation.
- Seen, not fixed (polish pass): the photo credit in More info is a centred, bold link and wraps to
  two centred lines on phones; the sample news source reads "Glimga sample" in the German UI.

## In progress

- Nothing. Phase 3 stopped for review.

## Next

- Real Android phone: smile unlock with a real face (front camera orientation), release APK, quick
  re-run of the emulator checks above.
- Real data verification (events, place hours, muenchen.de URLs), news pipeline (Phase 4 replaces
  the sample news).

## Backlog / future phases (not built)

- **Walk mode A – "I want to go somewhere":** destination picked from big buttons (no typing); route
  via parks, water or nice views. Hackathon version: 3–4 hand-curated routes in JSON. Future: real
  green-preferring routing (e.g. openrouteservice) through our own small proxy so no key ships in the
  app.
- **Walk mode B – "Surprise me":** 3-stop Glimmer Walk on an OSM map (Phase 3 as planned).
- **Place photos from Wikimedia Commons** (no key): image URL, author and licence stored per place in
  JSON; attribution shown in the More info sheet; `cached_network_image` with a skeleton placeholder
  and a drawn fallback on error.
- **Skeleton loaders** (shimmer) for weather, cards and news; full loading/empty/error states on every
  screen.
- **Community likes:** pitch "what's next" only (needs a backend). Never fake counts in the app.
- **App icon and splash screen** (Phase 4).

## Known issues / notes

- Event dates/hours are **estimates** from previous years → verify (set `verified: true`).
- Place opening hours are conservative approximations → verify for demo-relevant places.
- Map tiles come from tile.openstreetmap.org (fine for a demo; heavy use needs another tile
  provider per the OSM tile policy).
- The "photo" fields of eisbach-wave and botanischer-garten are deliberately empty (see above).
- Newer package majors (ML Kit 1.x, camera 0.12.2, google_fonts 9, permission_handler 13) need a
  newer Flutter/Dart SDK or AGP 9 – deliberately not upgraded mid-hackathon.
- Sunset is computed for Munich assuming the device runs on Berlin time.
- Not yet tested on a real Android phone (none connected during Phase 1) or on an iOS simulator/device.
- Default Flutter launcher icon + splash screen still in place (polish pass).
- Reskin deviations from the kit (intentional): no
  avatar illustration on Settings, both Today action buttons use radius 12 (kit mixes pill and 12),
  body text min 16 instead of the kit's 12–14 px labels, display title 40 instead of 56 (1.3x text).
- Smile detection itself (ML Kit on a real face) is NOT verified: the emulator camera shows a
  virtual scene with no face. Verified on the emulator: permission dialog (deny + allow), camera
  opens (Camera2 + ML Kit face detector load), live preview, "no face" hint after 10 s, camera
  released on tab switch and on Home (camera service log), Skip, demo "force smile success".
  Needs a real phone: actual smile -> meter -> unlock, front-camera orientation, iOS camera.
- At 1.3x text on a phone the Today card shows less (why-now line cut, rest under "More info") so
  the buttons stay visible.
- `adb input swipe` in quick succession produces "inconsistent event" drops on the emulator – a test
  harness artefact, not an app bug; use single gestures when scripting device checks.
