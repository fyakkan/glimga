# Glimga – Progress

Feature freeze: **Sunday 06:00 Berlin**. Last update: Sat 28 Nov 2026 (UI feedback round: 14 changes in 10 steps; QA on the Android emulators + iOS simulator, real phones not connected).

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
- [x] ~~Event of the day~~ replaced by Munich secret of the day (UI feedback round)
- [x] Tiny mission (streak, demo controls)
- [x] Good news card: 4 real items (Rathaus Umschau, 27 Nov 2026), own wording, no samples
- [x] Glimmer Walk "Surprise me" (OSM map, Open in Maps)
- [x] Place photos (Wikimedia Commons script + app)
- [x] Skeletons + loading/empty/error states everywhere
- [x] Walk mode A "I want to go somewhere" (3 destinations)
- [x] Fix: place photos bundled as assets (no network needed)
- [x] Walk: "Start walk in Google Maps" (all stops) + in-app step guide
- [x] Phase 3 on Android emulators (phone API 36 + tablet API 34): tiles, photos, offline, Open in Maps, haptics
- [x] Phase 3 fixes on the real Android phone (photos offline, walk route, step guide)
- [ ] Smile unlock on the real phone (real face, front camera) + haptics with sound on
- [ ] **What's next:** news pipeline (tools/news_pipeline, Python, offline) – today good_news.json is picked by hand
- [x] Phase 4 step 1: full-bleed photo cards, every card with a photo (events + Munich fallbacks)
- [x] Phase 4 step 2: real data – 10 events verified on muenchen.de, place winter hours, sources (docs/DATA_SOURCES.md)
- [x] Phase 4 step 3: real "3 good things" (no samples)
- [x] Phase 4 step 4: Google Maps walk links use stop names (checked in the Maps app, all 7 walks)
- [x] Phase 4 step 5: icon + splash configured (waiting for assets/branding/icon.png)
- [x] Phase 4 step 6: QA on emulators, release APK, screenshots, README
- [ ] Real data: open data exports (not used)
- [x] Responsive check (phone emulator EN/DE 1.3x, tablet portrait + landscape, widget tests 320–1280 dp)
- [ ] App icon + splash generated (needs assets/branding/icon.png, then 2 commands)
- [ ] Release APK installed on the real demo phone (built; phone not connected during Phase 4)
- [ ] iOS on the real iPhone: release build compiles + signs (Personal Team) and installs; launch blocked until the developer profile is trusted on the phone; full iOS QA not done
- [ ] Backup demo video
- [x] UI feedback round steps 1-9 (removals + Photo credits, swipe feel + Skip, filter sheet, secret
      of the day, generic fallbacks, Me menu, fonts, Phosphor icons, Christmas look)
- [x] UI feedback round step 10 on emulators/simulator (EN, DE 1.3x, tablet, iOS sim)
- [ ] UI feedback round on the real Android phone and the real iPhone (not connected)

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
- **Place photos** (since the device-test fix: bundled as assets, see above):
  `dart run tools/place_photos/fetch_place_photos.dart [ids]` (Dart;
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

## Device-test fixes (Sat 28 Nov, 16:25–17:00)

**Fix 1 – place photos did not show on the real phone.**
- Diagnosis (15 min box): NOT reproducible here – no physical phone was connected, only emulators.
  On the emulator photos load in debug AND release builds; all 33 Wikimedia URLs answer 200 from
  this Mac with the app's User-Agent and with dart:io's default one; INTERNET is in the main
  manifest; the JSON field parses (photos render in tests and on the emulator). The widget's
  `errorBuilder` swallowed load errors silently, so the phone log would not have shown the cause.
  Most likely cause (unconfirmed): Wikimedia refusing/throttling requests from the phone's network
  (403/429 – its UA policy wants contact info, ours had none) or a slow/blocked network at the venue.
- Fix regardless of cause: photos ship in the app. `dart run tools/place_photos/fetch_place_photos.dart
  --bundle` re-downloads the already-chosen files (no new picks; via the Commons file page in
  `source_url`), max 800 px wide (tall photos max 800 px high), JPEG q80, into
  `assets/images/places/<id>.jpg`. UA: `GlimgaPlacePhotos/0.2 (https://github.com/fyakkan/glimga; ...)`,
  override with `GLIMGA_CONTACT`. places.json: `image_url` -> `image_asset` (+ author, licence,
  source_url). App: `AssetImage` with a 200 ms fade (none with reduce-motion), drawn fallback for
  no photo / missing asset. `cached_network_image` removed; `image` is a dev dependency (tool only).
- Size: 33 photos, 5,062,448 bytes = 4.83 MiB. (tierpark-hellabrunn is only 300 px wide – the
  original Commons file is that small; looks soft on the card.)
- Verified on the phone emulator, release APK, fresh install IN AIRPLANE MODE: Asamkirche,
  Frauenkirche and Glockenspiel cards show their photo; More info shows photo + "Photo: Steffen Flor,
  CC BY-SA 4.0, Wikimedia Commons".

**Fix 2 – walk: whole route in Google Maps + stop-by-stop guide** (both walk modes).
- "Start walk in Google Maps": `https://www.google.com/maps/dir/?api=1&travelmode=walking&destination=<last>&waypoints=<1>%7C<2>`
  (no origin). Same URL on iOS (opens the Google Maps app if installed, else the browser).
- Step guide under the map ("Schritt für Schritt"): "Stop 1 of 3" + name + the stop's line,
  "Directions to this stop" (single walking link), "I'm here – next stop" / "I'm here – finish".
  Current stop = big navy marker with amber ring, map centres on it (zoom 16); visited stops white.
  Finish: star confetti + haptic + "Walk complete!" card; counts as one glimmer on Me per walk and
  day (`walk_done_v1`). Progress per date in `walk_progress_v1_<date>` ("walk-<id>" / "route-<id>").
  "Restart walk" (link while walking, button when done; the glimmer stays).
- Verified on the phone emulator (release APK, GPS set to Karlsplatz): Start walk -> Google Maps app,
  walking mode, "Your location -> 2 stops -> destination", A Asamkirche, B Viktualienmarkt,
  C Marienplatz, 25 min / 1.9 km. Directions to this stop -> walking route to Viktualienmarkt.
  I'm here -> marker 2 highlighted + centred; finish -> confetti + "Walk complete!"; Me says
  "You did 1 glimmer this week"; state survives leaving the page and killing the app; Restart -> stop
  1. German at system font 1.3x: start button wraps to 2 lines, guide fits, no overflow.
- Seen once on the emulator: the very first "Start walk" while Maps showed its location-permission
  prompt (Maps had been opened before with a geo: link) ended in Maps with only stop 1 as destination
  in driving mode. After granting the permission, the same button gave the full walking route every
  time (cold and warm Maps). Likely a Maps first-run quirk – re-check on the real phone.
- Tests: 186 (URL builder, progress per date, glimmer once per walk/day, restart, page flows incl.
  German 1.3x and tablet landscape, photo assets exist/size/fallback).

## Real phone check (Sat 28 Nov 16:54–17:01, Samsung SM-A276B, Android 16, release APK)

- Old build (16:08 debug, network photos) on the phone, home WiFi: the BMW Welt photo DID load.
  So the original "no photos" was not reproducible – most likely the network at the time of the
  test. Not proven.
- New build, AIRPLANE MODE: BMW Welt, Müller'sches Volksbad, Museum Brandhorst cards show their
  bundled photo; More info shows photo + "Photo: Raimond Spekking, CC BY-SA 4.0, Wikimedia Commons".
  Weather: "Offline – last known weather".
- Walk (online): real OSM tiles render. "Start walk in Google Maps" -> Google Maps app (Turkish UI),
  walking ("Yaya"), "Konumunuz -> 2 durak -> destination"; stop list A Sendlinger Str. (Asamkirche),
  B Liesl-Karlstadt-Brunnen (Viktualienmarkt), C Marienplatz – correct order. (Phone was in Garching,
  so 4 h 21 min / 19 km.) The emulator's "only stop 1, driving" result did NOT happen here.
- "Directions to this stop" -> walking route to stop 1. "I'm here" -> marker 2 highlighted + centred.
  Leaving and reopening kept the progress. Finish -> confetti + "Walk complete!"; Me 3 -> 4 glimmers.
- Haptics NOT verified: the phone is in Silent mode; Android logged every app haptic (also from the
  old build) as `ignored_unsupported`. Re-check with sound/vibrate mode on.
- **Finding (not fixed):** Google Maps labels coordinate stops with the nearest business
  ("MAC Cosmetics, Sendlinger Str.", "Tobacco Newspapers Lotto ...") instead of "Asamkirche" /
  "Fischbrunnen". Works, but looks odd in a demo. Possible fix: pass Google place IDs
  (`destination_place_id`, `waypoint_place_ids`) per stop – needs a human-checked place ID per stop.
- Left on the phone: today's "Old town glimmers" walk is finished (tap "Restart walk" before a demo).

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

## Phase 4 – final build (Sat 28 Nov, 18:30–19:45)

**What changed**
- Today card = one rounded photo (radius 22): "why now" chip top-left, round save button (bookmark,
  filled when saved, same saved list) top-right, white title + area + timing on a dark scrim, "More
  info" link; tap anywhere opens details. Timing: exact only for places / verified events, else
  "Usually in Advent" / "Anytime". The deck fills the space under the header: the card shrinks, the
  buttons never do (tiny cards drop the chip and the link row; the card stays tappable).
- Every card has a photo: events got their own Commons photo (6 kept after human review; rejected
  files are listed in the tool), all others fall back to 5 general Munich photos picked by category.
  Added assets 2.8 MB (events + fallbacks, max 1000 px, JPEG 80). Next 2 photos are precached.
- Contrast: the scrim under any text is >= 62 % black, which gives white text >= 6.2:1 even on a
  pure white pixel; a test checks every bundled photo (lowest 5.74:1, luitpoldpark.jpg).
- Real data: events.json = 10 verified 2026 events (incl. Krampuslauf, Himmelswerkstatt), the 4
  summer events removed (over). Hours support weekday and date overrides (Sundays, 24 Dec, closed
  days). places.json: winter hours + free/paid checked, source_url/muenchen_de_url where real.
  All 44 URLs answered 200 on 28 Nov. Unsupported description claims were reworded.
- Good news: 4 real items from the Rathaus Umschau of 27 Nov (own words, links 200), no samples.
- Google Maps: waypoints/destination are "<name>, München" (`maps_name` per stop); checked in the
  Google Maps app on the emulator: all stops resolve correctly, except "Olympiaberg" (found the
  whole Olympiapark) -> that stop keeps coordinates, which Maps labels "Olympiaberg".
- Icon/splash: flutter_launcher_icons + flutter_native_splash configured (cream #FBF6EE, icon centred,
  Android 12 splash, adaptive icon with inset, iOS without alpha). Adding them moved two dev-only
  tools back (cli_util 0.6.1 -> 0.4.2, coverage 1.16.2 -> 1.15.1); no app package changed.

**Verified (release APK on emulators; the real phones were not connected)**
- Phone emulator (API 36, 1080x2400), EN: onboarding (3 steps) -> Today photo card -> save button
  ("Saved") -> swipe right / left -> Surprise: camera permission prompt, live camera, Skip ->
  "Unlocked!", event of the day (verified hours, muenchen.de button) -> Bingo (3 of 9) -> Walk
  "Surprise me": map with tiles, "Start walk in Google Maps" (app-built URL -> Asamkirche,
  Viktualienmarkt, Fischbrunnen), step guide "Stop 2 of 3" -> "I want to go somewhere" ->
  English Garden route -> Me: 1 glimmer, saved idea listed.
- DE + 1.3x + airplane mode: German card, "Offline – letztes bekanntes Wetter", photos offline,
  walk map from cached tiles, walk progress kept.
- Tablet emulator (API 34): Today landscape (card max 520 dp, header right) and portrait.
- Bugs found and fixed: card timing ellipsized in German ("Geöffnet bis 21:…"); buttons pushed
  under the nav bar when the offline line appears after the header was measured (regression test).
- Release APK: `build/app/outputs/flutter-apk/app-release.apk`, 91.0 MB (90,969,699 bytes).
- Screenshots: `docs/screenshots/` (phone x6, tablet x1, JPEG).

**Not verified**
- Real Android phone (not connected): the whole Phase 4 flow, smile with a real face, haptics.
- iPhone (iPhone 13 Pro, iOS 26.6.2): build + signing + install work; launch was blocked until the
  developer profile is trusted (Settings > General > VPN & Device Management); afterwards the phone
  was disconnected. No iOS QA (safe areas, camera prompt, Maps) done yet.
- App icon + splash not generated (no `assets/branding/icon.png` yet).
- Pink Christmas / Haidhausen / Adventsspektakel "free" status: not stated on the pages (public
  markets, kept free). Viktualienmarkt hours are the city's minimum selling hours.

## UI feedback round (Sat 28 Nov, 14 changes in 10 steps)

**What changed** (one commit per step)
1. Removals: no wordmark/logo in the Today top bar or the tablet rail (demo switch: long-press the
   greeting); card without why-now chip, save button and More info (tap opens the sheet); sheet
   without photo credit and category row, with a Save / Saved action; Me without licence text.
   Licence compliance: a **Photo credits** page lists every bundled photo (author, licence, source
   link; a test checks every jpg in assets/images is listed). OSM attribution stays on the map.
   Onboarding keeps its wordmark on purpose (it introduces the app; it is not an app bar).
2. Swipe: flutter_card_swiper treated its "threshold" as **pixels** (cards flew after 50 px, ~14 %
   of the width), ignored fling speed and used a pan recogniser (36 px slop), so the page stole
   diagonal swipes steeper than 30 degrees. Replaced by a small `SwipeDeck`: horizontal-drag
   recogniser (card vs page decided at 45 degrees after the touch slop, then axis-locked), a card
   goes at **38 % of its width** or a fling **>= 800 dp/s** (after >= 32 dp), otherwise it springs
   back. "Next" -> **Skip** (DE "Weiter": "Überspringen" needs ~150 px, the button has ~110 px on a
   360 dp phone even at 1.0x), no arrow. The drag label is plain white text with a soft shadow that
   fades in with the distance (picked over "nothing": it says what letting go will do).
   BouncingScrollPhysics on Android left as is (project rule: iOS feel on both platforms); with the
   new recogniser the page and the card no longer fight over diagonal drags.
3. Filters live in a sheet behind a 56 dp button top right (amber dot when any filter is set);
   changes re-rank the deck immediately; persisted in shared_preferences; onboarding company is
   only the starting value; company setting removed from Me.
4. Surprise tab: smile/Skip reveals the **Munich secret of the day** (17 secrets, DE + EN, own
   words, each checked against its source text, all source URLs HTTP 200, one per day,
   deterministic). Show on map = Google Maps "<place>, München". Event of the day removed (events
   still rank on Today). Bingo moved to Today under "3 good things".
5. Fallback photos: 8 generic distant Munich views (skyline with Frauenkirche, city with the Alps,
   Olympiaberg and Alter Peter views, Isar), CC BY / CC BY-SA, source pages 200, max 1000 px,
   JPEG 80, **1.5 MB** in total (all bundled images 7.6 MB). Per card id, never the same view on two
   cards in a row (tested over 40 days x every time filter).
6. Me = grouped menu (56+ dp rows): Saved ideas, Filters, Language, Are you from Munich?, Photo
   credits, About & privacy (what Glimga is, camera on the phone only, nothing stored or sent,
   data sources, Open-Meteo attribution, open-source licences, show the welcome again).
7. Fonts: platform font for text (Roboto / SF Pro); **Fraunces** (SIL OFL, static SemiBold + Bold,
   72 KB each, bundled) for large titles. "Agrave Pro" does exist on Google Fonts (added Oct 2026)
   but it is a handwriting sans, not a serif, so Fraunces was used. Figtree + google_fonts removed.
   Tests load real Roboto + Fraunces (`test/flutter_test_config.dart`).
8. Icons: Phosphor (MIT) everywhere, regular; fill for the selected tab (sun, gift, footprints,
   user). Walk: path, map pin (start), compass (directions), checkered flag (destination).
9. Christmas look 20 Nov - 6 Jan (demo switch: Auto / on / off): twinkling fairy lights along the
   top edge of every page, pale firs in the bottom corners, three baubles on Today (own band above
   the greeting), lights along the bottom bar. Drawn in code, behind content, IgnorePointer, no
   animation with reduce motion; tree opacity keeps every text colour AA (tested).
10. QA fixes: German 1.3x with Roboto broke long words in bingo tiles ("Lebkuchenh|erz") and
   "Zurücksetzen" in the filter sheet. Bingo tiles got narrower side padding and 12 items were
   reworded (e.g. "Lebkuchen-Herz", "Musik auf der Straße"); a test measures every bingo word with
   real Roboto at 360 dp / 1.3x. Filter buttons are stacked. Deck back cards peek slimly again.

**Verified**
- `flutter analyze` clean, **232 tests** pass (new: filter persistence, secret of the day
  deterministic + sources, no repeated fallback in a row, Christmas date range + AA + reduce motion,
  Photo credits lists every bundled photo, swipe thresholds/axis, bingo words fit, fonts, icons).
- Android phone **emulator** (API 36, release APK), EN: onboarding, Today, card sheet (Save), filter
  sheet (dot badge, persistence across restart), Bingo on Today, Surprise -> Skip -> secret ->
  Show on map (Google Maps opened on "Mariensäule, München"), Walk "Surprise me" map, Me menu,
  Photo credits, About. DE + 1.3x: every screen, no overflow, no word broken mid-word (after fixes).
- Swipe feel probes with real input events (release): 25 % drag springs back, 45 % drag swipes,
  a quick 57 dp flick swipes, a steep diagonal drag on the card scrolls the page and leaves the card.
- Tablet emulator (landscape): Christmas lights/baubles right of the rail, no overlap.
- **iOS simulator** (iPhone 16, iOS 18.3, debug): onboarding, Today EN and DE at the largest
  test text size (XXXL): SF Pro body, Fraunces titles, lights clear of the Dynamic Island, no
  overflow. (No tap automation on the simulator, so only the first screens.)
- Screenshots: `docs/screenshots/` (11 phone, 1 tablet, 1 iOS simulator).

**Not verified**
- Real Android phone and real iPhone: neither was connected. The swipe/scroll feel by hand (incl.
  whether bouncing feels too loose on Android) still needs a real finger.
- iOS beyond the Today screen (sheets, camera prompt, Maps) only via widget tests.
- The secret "Eisbach wave": the story is historical (1970s, legal since 2010); whether the wave is
  up right now was not checked (it was gone for a while in late 2025).

## Scenic walks on real paths (Sun 29 Nov)

- Every walk now carries its **real walking path**, pre-computed at build time by
  `tools/walk_routes/build_routes.py` (one OSRM request per walk to the FOSSGIS `routed-foot` service on
  routing.openstreetmap.de, polite User-Agent, 1.5 s pause). Stored in the JSON as an encoded polyline
  (~1 point per 12 m) plus distance, per-leg distances and walking time at 4.5 km/h. The app never calls
  a routing service; route and stops show offline, only tiles may be missing.
- **Route data © OpenStreetMap contributors, routed with OSRM.** Stop coordinates checked against
  de.wikipedia.org and OpenStreetMap (Nominatim) on 29 Nov.
- Map: teal rounded route line with a white edge, numbered stops on top, camera fits the whole route;
  dashed straight lines and the "straight lines" note removed. Header: type icon, distance + time, why
  it's beautiful; routes add "We take you the beautiful way via …".
- Surprise me: walk of the day by date; rain/snow puts rain-friendly walks first, shortest first;
  "Show another" cycles through all walks.
- Sanity check (route vs straight-line legs): ratio 1.2–1.4 for most; above 1.6 and accepted: the
  Olympiapark walks (2.1–2.2, switchback paths up the Olympiaberg), Hofgarten–Residenz (1.7, the
  garden court is entered round the corner), Isar and to-English-Garden (1.7, bridges to the island /
  tea house). Park walks run on unnamed park paths; roads only as bridges and short crossings.
- Verified on the Android emulator (release): English Garden loop, Along the Isar and To Marienplatz
  follow real paths; stop numbers and leg minutes match; Google Maps opened in walking mode with the
  Isar stops in order (Deutsches Museum, Muffathalle, Prater Island, Maximilianeum, Angel of Peace).
  Bug found and fixed: after "Show another" the map kept the previous walk's camera.
- Not verified: real phone; the other routes in Google Maps (names unchanged where reused;
  Olympiaberg, Theatron, Japanese tea house and the Kabinettsgarten go to Maps as coordinates).

Walks (Surprise me):
  - `altstadt-glimmers` (city, rain ok): 1.0 km, ~13 min – Asamkirche → Maypole at Viktualienmarkt → Fish Fountain at Marienplatz
  - `englischer-garten-loop` (nature): 5.7 km, ~76 min – Eisbach wave by the Haus der Kunst → Japanese Tea House → Monopteros → Chinese Tower → Seehaus at Kleinhesseloher See → back to start
  - `isar-river` (river): 3.0 km, ~40 min – Deutsches Museum → Muffatwerk → Praterinsel → Maximilianeum → Angel of Peace
  - `olympiapark-view` (view): 2.5 km, ~33 min – Olympic Tower → Theatron by the Olympic lake → Olympiaberg (view) → back to start
  - `nymphenburg-park` (nature): 3.2 km, ~42 min – Nymphenburg Palace → Amalienburg → Badenburg → Pagodenburg → back to start
  - `hofgarten-residenz` (city, rain ok): 0.8 km, ~11 min – Diana Temple in the Hofgarten → Residenz garden court (Kabinettsgarten) → Feldherrnhalle on Odeonsplatz

Routes (I want to go somewhere):
  - `to-marienplatz` (city, rain ok): 0.9 km, ~12 min – Diana Temple in the Hofgarten → Feldherrnhalle on Odeonsplatz → Marienplatz
  - `to-englischer-garten` (nature): 2.0 km, ~27 min – Eisbach wave by the Haus der Kunst → Japanese Tea House → Monopteros → Chinese Tower
  - `to-olympiapark` (view): 1.4 km, ~19 min – Olympiaberg (view) → Theatron by the Olympic lake → Olympic Tower
  - `to-deutsches-museum` (river): 1.5 km, ~20 min – Gärtnerplatz → Reichenbach Bridge → Deutsches Museum

## Any destination with scenic runtime routing (Sun 29 Nov)

- "I want to go somewhere": tap the map (pin can be dragged) or pick a place (popular spots + places.json,
  optional local filter); ready-made routes stay. Start = your location (geolocator, permission asked
  with a friendly line) or a start tapped on the map, or the demo switch "Pretend I'm at Marienplatz".
- Scenic route at runtime: up to 3 points from assets/data/scenic_points.json (34 points, coordinates
  checked against Wikipedia / OpenStreetMap) inside a 30 % detour ellipse, nature/river preferred, then ONE
  request to OSRM routed-foot (routing.openstreetmap.de), cached in memory. **Route data © OpenStreetMap
  contributors, routed with OSRM. Production: own routing server.** Start and destination are sent to the
  routing service only when a route is asked for (About & privacy says so).
- Errors: calm message, Try again, "Open in Google Maps directly". Routes > 8 km get a U-Bahn hint.
- Verified on the Android emulator (release): Marienplatz -> Chinese Tower via Residenz garden / Hofgarten,
  Japanese Tea House, Monopteros (real park paths); -> Deutsches Museum via the Isar (Ludwigsbrücke);
  tapped pin -> direct route with the "no green detour" note; Google Maps opened in walking mode with
  the same 3 waypoints (coordinates) and the destination.
- Note: the destination map takes drag gestures, so scrolling the page over it pans the map.
- iOS: NSLocationWhenInUseUsageDescription added (only that key committed, local plist edits kept out).

## In progress

- Nothing. UI feedback round stopped for review.

## Next

- Plug in the Android phone: install the release APK, run the flow once (smile with a real face,
  haptics with sound on), tap "Restart walk" before the demo.
- iPhone: trust the developer profile, `flutter run --release`, then the iOS checklist.
- Put the icon in `assets/branding/icon.png`, run the two commands, rebuild.
- **What's next (pitch):** offline news pipeline (`tools/news_pipeline`), community likes (backend).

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

- Events and place hours verified on 28 Nov 2026 (docs/DATA_SOURCES.md); holiday exceptions not on the
  sources are modelled as closed. Summer hours are not in the data (winter only).
- Map tiles come from tile.openstreetmap.org (fine for a demo; heavy use needs another tile
  provider per the OSM tile policy).
- The "photo" fields of eisbach-wave and botanischer-garten are deliberately empty (see above).
- Newer package majors (ML Kit 1.x, camera 0.12.2, google_fonts 9, permission_handler 13) need a
  newer Flutter/Dart SDK or AGP 9 – deliberately not upgraded mid-hackathon.
- Sunset is computed for Munich assuming the device runs on Berlin time.
- Not yet tested on a real Android phone (none connected during Phase 1) or on an iOS simulator/device.
- Default Flutter launcher icon + splash until `assets/branding/icon.png` exists (config is ready).
- Reskin deviations from the kit (intentional): no
  avatar illustration on Settings, both Today action buttons use radius 12 (kit mixes pill and 12),
  body text min 16 instead of the kit's 12–14 px labels, display title 40 instead of 56 (1.3x text).
- Smile detection itself (ML Kit on a real face) is NOT verified: the emulator camera shows a
  virtual scene with no face. Verified on the emulator: permission dialog (deny + allow), camera
  opens (Camera2 + ML Kit face detector load), live preview, "no face" hint after 10 s, camera
  released on tab switch and on Home (camera service log), Skip, demo "force smile success".
  Needs a real phone: actual smile -> meter -> unlock, front-camera orientation, iOS camera.
- At 1.3x text on a small phone the Today card is compact (why-now chip and the link row hidden on
  very short cards; tap the card for More info) so the buttons stay visible.
- `adb input swipe` in quick succession produces "inconsistent event" drops on the emulator – a test
  harness artefact, not an app bug; use single gestures when scripting device checks.
