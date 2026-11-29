## Inspiration

Munich already has great tip pages on muenchen.de: rainy-day ideas, free things, outings with kids. But they are static lists, and on a grey November afternoon nobody wants to read a list. We wanted one warm answer to *what could make me smile right now?*

The name says it: **Glimga = glimmer + Minga**, the Bavarian word for Munich. The small bright moments that make Munich shine.

## What it does

Glimga shows **one idea at a time**, picked for this moment:

- **Today:** a photo card chosen by live weather, season, time of day, company, time budget and "Free today". Swipe to skip or save; tap for details and the official muenchen.de link.
- **Smile unlock:** smile to unlock the **Munich secret of the day**, a little-known fact or hidden spot. Detected on the phone, nothing saved or sent, and **Skip** is always there.
- **Bingo of the day**, a **tiny mission** with a streak, and **3 good things in Munich today** from the city's press service, in our own words.
- **Walks** on real paths (English Garden, Isar, Olympiapark, Nymphenburg, old town), or **"I want to go somewhere"**: tap any point and Glimga takes you the beautiful way, through parks and along the Isar, then hands over to Google Maps.
- A subtle **Christmas look** from 20 November to 6 January.
- German and English, for all ages: big text, high contrast, no login, typing optional.

## How we built it

- **Flutter** for Android and iOS, phones and tablets, with Riverpod for state.
- A **rule-based suggestion engine** in pure Dart. There is no chatbot; the AI is invisible.
- **Google ML Kit face detection** on-device for the smile.
- **Open-Meteo** weather (no API key), cached with an offline fallback.
- **OpenStreetMap** via flutter_map and **OSRM** walking routes (FOSSGIS): pre-computed for curated walks, one runtime request for "go anywhere".
- 46 bundled **Wikimedia Commons** photos, each credited in the app.
- Event dates checked against muenchen.de (unverified ones only say "usually"); 17 secrets checked against their sources.
- **229 automated tests** in the current run.

## Challenges we ran into

- **The smile must never block anyone:** Skip from the first frame; denied permission, no front camera or a camera error all end on the Skip path.
- **Photos at the venue:** photos loaded from Wikimedia failed on the phone at the event (throttling or the network, never fully confirmed), so we bundled them. Cards now work offline.
- **ML Kit on iOS** needs iOS 15.5 and does not ship an arm64 simulator build, so simulator builds run under Rosetta.
- **Scenic routing without paid APIs:** up to three green or Isar points within a 30 % detour, routed on open data.
- **German at 1.3x text:** compound words broke mid-word and buttons were pushed off screen; we fixed both.
- **Swipe feel:** our card library treated its threshold as pixels, so we wrote our own swipe deck.

## Accomplishments that we're proud of

- One calm screen instead of a list, for everyone from kids to grandparents.
- Privacy by design: no account, no tracking, and on-device smile detection.
- Every photo credited, every event date checked, every secret sourced.
- Release builds run on a real Android phone and a real iPhone.

## What we learned

- Fewer choices make a happier app.
- Open data (OpenStreetMap, OSRM, Open-Meteo, Wikimedia Commons) goes a long way.
- Accessibility work is mostly small details: text scaling, tap targets and contrast.

## What's next for Glimga

- Community: "share a good moment" with other Munich people.
- Our own routing server instead of a shared public one.
- A live pipeline for positive city news.
- Deeper muenchen.de integration.
- Accessibility testing with older users.
