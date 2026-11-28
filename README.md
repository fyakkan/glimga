# Glimga

**Glimga = glimmer + Minga** (Bavarian for Munich). The small bright moments that make Munich shine.

A hackaTUM 2026 project for the City of Munich challenge "Happy vibes Munich". Glimga suggests one
nice thing to do in Munich right now – based on the live weather, the season, the time of day and
who you are with – and adds a bit of everyday joy around it:

- **Today:** a swipeable deck of full-photo cards ("I'll do it" / "Skip"); tap a card for the
  details and a short "why now" ("Dry, -1 °C → perfect weather for mulled wine & lights"). Filters
  (time, company, free) in a sheet, a tiny mission with a streak, "3 good things in Munich today"
  and the Munich Bingo of the day.
- **Surprise:** smile at the front camera to unlock the Munich secret of the day (a little-known
  fact or hidden spot, checked against a source, with "Show on map"). A Skip button is always there.
- **Walk:** a 3-stop Glimmer Walk on a map ("Surprise me"), or a nicer way to a destination. Start
  the whole route in Google Maps, or follow the in-app step-by-step guide.
- **Me:** glimmers this week, then a menu: saved ideas, filters, language, "Are you from Munich?",
  photo credits, about & privacy.
- **Christmas look** from 20 Nov to 6 Jan: fairy lights, firs and baubles, all drawn in code.

For all ages: big text, high contrast, large tap targets, no login, no typing, German and English.
Android + iOS, phones and tablets. The AI is invisible – there is no chatbot.

![Today card](docs/screenshots/phone-2-today-card.jpg)

## How to run

Flutter stable 3.41 / Dart 3.11.

```bash
flutter pub get
flutter analyze          # No issues found!
flutter test
flutter run              # pick a connected phone
flutter build apk --release
```

iOS: open `ios/Runner.xcworkspace`, choose your own team under Signing & Capabilities (and a
unique bundle id for a free account), then `flutter run --release`. Deployment target 15.5.

App icon and launch screen: put `assets/branding/icon.png` in place and run the two commands in
[assets/branding/README.md](assets/branding/README.md).

## Data sources

- **Places and events:** hand-curated JSON in `assets/data/`. 2026 event dates and winter opening
  hours were checked on official pages (mostly muenchen.de) on 28 Nov 2026 – one line per item in
  [docs/DATA_SOURCES.md](docs/DATA_SOURCES.md). Cards link to the official muenchen.de page where
  one exists: Glimga complements the city's tips, it does not copy them.
- **Weather:** [Open-Meteo](https://open-meteo.com/) (CC BY 4.0), no key. Cached; a demo file is
  the offline fallback. Sunset is computed on the device.
- **Maps:** © OpenStreetMap contributors (tiles); walks open in Google Maps via public URLs (no key).
- **Photos:** Wikimedia Commons, free licences only, bundled in the app; author, licence and source
  page are listed for every photo on the Photo credits page (Me menu).
- **Good news:** picked by hand from the city's press service (Rathaus Umschau), headlines and
  summaries in our own words with a link to the source. Next step: an offline pipeline in
  `tools/news_pipeline/`.
- **Secrets of the day:** checked against Wikipedia, told in our own words (sources in
  [docs/DATA_SOURCES.md](docs/DATA_SOURCES.md)).
- **Fonts and icons:** Fraunces (SIL Open Font License, bundled) for titles, the platform font for
  text; Phosphor Icons (MIT).

## Privacy

- **The camera is used only on the device** to detect a smile (Google ML Kit, on-device). No image
  is saved, uploaded or sent anywhere.
- No account, no login, no analytics, no ads. Nothing you do is sent to a server.
- Your settings, saved ideas, streak and walk progress stay on your phone (local app storage).
- The only network requests are the weather (Open-Meteo), map tiles (OpenStreetMap) and links you
  open yourself. There are no API keys in the app.

## Screenshots

Phone: onboarding, Today card, card details, filters, Bingo, Surprise, secret of the day, walk
map, Me, Photo credits, About; tablet and iOS simulator: Today – in
[docs/screenshots/](docs/screenshots/).

Developer notes: [CLAUDE.md](CLAUDE.md) and [docs/PROGRESS.md](docs/PROGRESS.md).
