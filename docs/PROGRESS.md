# Glimga – Progress

Feature freeze: **Sunday 06:00 Berlin**. Last update: Sat 28 Nov 2026 (Phase 2: navigation, swipe hints, Surprise tab).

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
- [ ] Tiny mission
- [ ] Glimmer Walk map
- [ ] Good news card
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
- 118 tests.

## In progress

- Nothing.

## Next (Phase 2)

Smile unlock + Bingo of the day + Event of the day (see plan in the Phase 1 summary / below).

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
- Tiny mission and "3 good things" are not on Today yet (Phase 3).
- Newer package majors (ML Kit 1.x, camera 0.12.2, google_fonts 9, permission_handler 13) need a
  newer Flutter/Dart SDK or AGP 9 – deliberately not upgraded mid-hackathon.
- Sunset is computed for Munich assuming the device runs on Berlin time.
- Not yet tested on a real Android phone (none connected during Phase 1) or on an iOS simulator/device.
- Default Flutter launcher icon + splash screen still in place (polish pass).
- Reskin deviations from the kit (intentional): no bottom nav / tabs (features don't exist yet), no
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
