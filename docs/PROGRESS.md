# Glimga – Progress

Feature freeze: **Sunday 06:00 Berlin**. Last update: Sat 28 Nov 2026 (end of Phase 1).

## Checklist

- [x] Scaffold + security (analysis_options, .gitignore, .claude/settings.json, permissions, secret scan)
- [x] Theme + responsive layout + onboarding + prefs
- [x] Today screen + weather (Open-Meteo, 5 s timeout, cache, demo fallback)
- [x] Suggestion engine + swipe + filters + demo switch
- [ ] Smile unlock (camera + ML Kit + Skip path)
- [ ] Bingo of the day
- [ ] Event of the day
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

## In progress

- Nothing.

## Next (Phase 2)

Smile unlock + Bingo of the day + Event of the day (see plan in the Phase 1 summary / below).

## Known issues / notes

- Event dates/hours are **estimates** from previous years → verify (set `verified: true`).
- Place opening hours are conservative approximations → verify for demo-relevant places.
- "More for today" tiles (smile, mission, walk, news) show "Coming soon" until Phase 2/3.
- Newer package majors (ML Kit 1.x, camera 0.12.2, google_fonts 9, permission_handler 13) need a
  newer Flutter/Dart SDK or AGP 9 – deliberately not upgraded mid-hackathon.
- Sunset is computed for Munich assuming the device runs on Berlin time.
- Not yet tested on a real Android phone (none connected during Phase 1) or on an iOS simulator/device.
- Default Flutter launcher icon + splash screen still in place (polish pass).
- "Outdoors" pill always uses the 🌤️ emoji regardless of weather (cosmetic).
- `adb input swipe` in quick succession produces "inconsistent event" drops on the emulator – a test
  harness artefact, not an app bug; use single gestures when scripting device checks.
