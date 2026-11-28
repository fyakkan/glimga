# CLAUDE.md – Glimga

Read this file and `docs/PROGRESS.md` before doing anything. Full spec (human-readable):
https://app.notion.com/p/426af5807db6812ba713c9c5026ede20

## Product

**Glimga** = glimmer + Minga (Bavarian for Munich). hackaTUM 2026, City of Munich challenge
"Happy vibes Munich". A warm, playful app for **all ages**: big text, high contrast, large tap
targets, no login, no typing, one main action per screen. **AI is invisible – no chatbot.**

Home ("Today"): greeting + weather, a swipeable stack of ONE-AT-A-TIME suggestion cards (what to do
today in Munich, based on weather, date/season, time of day and filters), a "Smile for today's
surprise" tab (on-device smile detection unlocks the Munich secret of the day), Bingo of the day, a Tiny
mission of the day, a Glimmer Walk (3-stop mini walk on a map) and a small "3 good things in Munich
today" card read from cached JSON. Cards link to the official muenchen.de page where one matches
("More on muenchen.de") – we **complement** the city's tips, we don't copy them.

**Feature freeze: Sunday 06:00 Berlin time.** Quality and zero crashes beat feature count.

## Platforms

Android + iOS only, **phones and tablets**. No web. Responsive layouts for small phone (<360dp),
normal phone, large phone, tablet portrait and landscape (≥600dp: two-column or centred layouts,
never a stretched phone UI). Respect system text scaling (test at 1.3x, app caps at 1.8x) without
overflow. Primary demo device: a real Android phone.

- Android: `minSdk = 24` (ML Kit needs ≥21; camera_android_camerax + Flutter 3.41 default to 24).
- iOS: deployment target **15.5** (required by google_mlkit_face_detection). Set in
  `ios/Podfile` and `ios/Runner.xcodeproj`.

## Non-negotiable engineering rules

1. Flutter stable, Dart 3, sound null safety. `analysis_options.yaml`: flutter_lints +
   `strict-casts`, `strict-inference`, `strict-raw-types` = true. **`flutter analyze` must be clean
   before every commit.**
2. **No `!` bang operator** unless provably safe, with a comment. Prefer `?.`, `??`, early returns
   and pattern matching.
3. Every `fromJson` tolerates missing/wrong-typed fields with safe defaults and never throws; bad
   items are skipped (and logged). Every async load has loading / error / empty UI states. The app
   must **never show a red error screen or a blank screen** (`main.dart` installs a friendly
   `ErrorWidget.builder` and global error handlers).
4. Camera + ML Kit wrapped in try/catch; on any failure, denied permission or no front camera,
   show the **Skip** path. Permissions: Android `CAMERA` in AndroidManifest; iOS
   `NSCameraUsageDescription` = "Glimga uses the camera only on your device to detect a smile. No
   image is saved or sent." permission_handler on iOS needs `PERMISSION_CAMERA=1` (set in Podfile).
5. **Security:** no API keys anywhere in the Flutter app. Weather = Open-Meteo (no key). News =
   pre-generated `assets/data/good_news.json`. `.gitignore` covers `.env`, `*.env`, `**/.env`,
   `google-services.json`, `GoogleService-Info.plist`, `key.properties`, `*.jks`, `*.keystore`,
   `.claude/settings.local.json`. Commit only `.env.example` files with empty values. Before
   pushing, run: `git grep -i "api_key\|sk-\|secret\|token"`.
6. **Git attribution:** commits use the human developer's own git identity. **NEVER** add a
   `Co-Authored-By: Claude` trailer or any "Generated with Claude Code" line to commits or PRs.
   `.claude/settings.json` sets `{"includeCoAuthoredBy": false}`. After committing, check with
   `git log -1 --format=%B`.
7. **No emoji anywhere in the app or data.** Meaning is carried by icons (Phosphor Icons, MIT,
   via `lib/theme/glimga_icons.dart`, one set only) or plain words.
   `test/no_emoji_test.dart` scans `lib/` and `assets/` and fails on any emoji.
8. **UI only through theme tokens** (`lib/theme/glimga_theme.dart`): colours, text styles, spacing,
   radii. No hard-coded colours or sizes in screens. Keep AA contrast (4.5:1 text, 3:1 large
   text/icons); amber `glimmer` is a fill only, never text/icons on cream.
9. **iOS-style interaction on both platforms:** bouncing scroll and no stretch/glow
   (`GlimgaScrollBehavior`; never override `physics` except the deliberately non-scrolling card
   body), no ripple/splash/highlight anywhere, press feedback via `GlimgaPressable` (dim to 0.6,
   scale 0.97, 100 ms), Cupertino page transitions. `ThemeData.platform` is never faked.
   Tap targets >= 48 dp, body text >= 16 sp.
10. Small commits with clear messages (`feat:` / `fix:` / `chore:` / `test:` / `docs:`).
   One person coding → `main`; two people → short-lived branches (`feat/smile-unlock`), merge often,
   pull before you start.

## Folder structure

```txt
lib/
  main.dart                 # error handlers, prefs, fonts, ProviderScope
  app.dart                  # MaterialApp, theme, locale, onboarding vs. Today
  theme/                    # glimga_theme.dart (tokens, ThemeData, scroll behaviour), glimga_icons.dart
  core/                     # responsive helper, json readers, sun times, widgets (GlimgaPressable,
                            # GlimgaButton/Card/Chip/...), links
  data/                     # models/, app_prefs, content + weather repositories, providers
  features/
    onboarding/             # first launch: language, local?, company
    today/                  # Today screen, weather controller, header, demo switch
    suggestions/            # engine/ (pure Dart rules), controllers, card + stack + filters
    smile_unlock/  bingo/  glimmer_walk/  mission/  good_news/   # Phase 2/3
    settings/               # settings controller + screen
  l10n/app_strings.dart     # all UI strings, de + en (hand-written, no codegen)
assets/data/*.json          # places, events, missions, bingo_items, phrases, walks,
                            # demo_weather, good_news
assets/fonts/               # bundled Fraunces title font (+ OFL) – no runtime font fetching
tools/news_pipeline/        # Python, offline, NOT part of the app
test/                       # unit + widget tests
docs/PROGRESS.md            # handoff status
```

### Key design decisions

- **State:** Riverpod 3 (`Notifier` / `FutureProvider`, no codegen, no legacy `StateProvider`).
- **Suggestion engine** (`lib/features/suggestions/engine/`) is pure Dart and unit-tested:
  hard filters (season, closed day/hours, rain/snow → indoor only, after dark → outdoor only if
  `good_after_dark`, time budget, free, company) then scoring (cold+dry in Christmas season →
  markets; sunny+warm → outdoor; hot → water; dusk → short things) plus a stable per-day jitter.
- **Sunset** is computed offline (NOAA approximation, `core/sun.dart`) so demo dates work too.
- **Weather:** cached result shown instantly, Open-Meteo refreshed in the background (5 s timeout),
  fallback cache → `demo_weather.json` → built-in constant. Never blocks the UI.
- **Hidden demo switch:** long-press the "Glimga" wordmark → simulate weather (sun/rain/snow), date
  (summer/Christmas) and evening (45 min before sunset).
- **Content rules:** `events.json` items stay `"verified": false` until a human checks real 2026
  dates. `muenchen_de_url` stays empty unless a human confirmed the URL (only https *.muenchen.de is
  accepted by the parser). Place opening hours are conservative approximations.
- **Strings:** add new UI text to `lib/l10n/app_strings.dart` in both languages.
- **Design:** structure (spacing scale, radii, type hierarchy, flat bordered cards, dark info box,
  underlined tabs) follows a community UI kit; colours, wordmark and copy are Glimga's own. Text uses
  the platform font (Roboto / SF Pro), large titles Fraunces (OFL, bundled). No kit logos or
  illustrations.

## How to run

```bash
flutter pub get
flutter analyze          # must say "No issues found!"
flutter test
flutter run              # pick the connected Android phone
flutter build apk --release
```

Pinned for compatibility with the local Flutter 3.41.5 / Dart 3.11 SDK: `google_mlkit_face_detection
0.14.x`, `camera 0.12.0`, `permission_handler 12.x` (13.x needs AGP 9 / Kotlin
2.3 / compileSdk 37), `intl 0.20.2` (pinned by flutter_localizations).

## Handoff protocol

**Before stopping (or running out of tokens):**
1. `flutter analyze` and `flutter test` green.
2. Commit + push everything.
3. Update `docs/PROGRESS.md`: done / in progress / next / known bugs.

**Next session starts by:**
1. `git pull`
2. Reading `CLAUDE.md` + `docs/PROGRESS.md` (+ the Notion spec if needed).
3. Running `flutter analyze` and `flutter test`.
4. Continuing with the next unchecked item in `docs/PROGRESS.md`.
