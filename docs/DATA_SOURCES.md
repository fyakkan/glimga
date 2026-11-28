# Data sources

What was checked for the shipped data, and where. All pages were opened on **2026-11-28** and answered HTTP 200.
Times are as written on the source. Where a source is silent, the app is conservative (treats the day as closed) and the line says so.

## Events (`assets/data/events.json`)

Removed: Tollwood summer festival, Kocherlball, Jakobidult and Oktoberfest. All four took place in summer/autumn 2026 and are over; their 2027 dates are not published.

- **Christmas market at Marienplatz** (`christkindlmarkt-marienplatz`) – verified: 20 Nov – 24 Dec 2026, closed 22 Nov; Mon–Sat 10–21, Sun 10–20, 24 Dec 10–14; includes Rindermarkt and Kripperlmarkt at Alter Peter. Source: https://www.muenchen.de/veranstaltungen/muenchner-christkindlmarkt-marienplatz
- **Christmas village in the Residenz courtyard** (`weihnachtsdorf-residenz`) – verified: 16 Nov – 22 Dec 2026; daily 11–21, last day 11–20; free entry. Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/weihnachtsdorf-der-residenz
- **Medieval market at Wittelsbacherplatz** (`mittelaltermarkt-wittelsbacherplatz`) – verified: 20 Nov – 23 Dec 2026 (Münchner Adventsspektakel); daily 11–21; closed 22 Nov. Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/muenchner-adventsspektakel
- **Tollwood Winter Festival** (`tollwood-winter`) – verified: 24 Nov – 23 Dec 2026; opens Mon–Fri 14:00, Sat/Sun 11:00; market closes Sun/Mon 22:30, Tue–Sat 23:30; 23 Dec until 22:00; free entry to the grounds (some shows ticketed). Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/tollwood-winterfestival-2026
- **Christmas market at the Chinese Tower** (`christkindlmarkt-chinesischer-turm`) – verified: 19 Nov – 23 Dec 2026; Wed–Fri 11:30–20:30, Sat/Sun 11–20:30, 21–23 Dec 11–20:30; Mon/Tue not listed = treated as closed. Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/weihnachtsmarkt-am-chinesischen-turm
- **Pink Christmas at Stephansplatz** (`pink-christmas`) – verified: 20 Nov – 20 Dec 2026; Mon–Fri 16–22, Sat/Sun 14–22. Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/pink-christmas
- **Haidhausen Christmas market at Weißenburger Platz** (`weihnachtsmarkt-haidhausen`) – verified: 20 Nov – 24 Dec 2026; daily 11–21, 24 Dec 10–14; closed 22 Nov. Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/haidhauser-weihnachtsmarkt
- **Ice skating at Münchner Eiszauber** (`eiszauber-karlsplatz`) – verified: 13 Nov 2026 – 10 Jan 2027; daily 10:30–22; ice closed 15 + 22 Nov; paid (8–14 euros per time block). Source: https://www.muenchen.de/veranstaltungen/freizeit/weihnachtsmarkt-christkindlmarkt/muenchner-eiszauber
- **Krampus run through the old town** (`krampuslauf`) – verified: Sun 13 Dec 2026, 15–17, Frauenplatz to Altes Rathaus. Source: https://www.muenchen.de/veranstaltungen/weihnachten/krampuslauf-2026
- **Angel workshop in the town hall** (`himmelswerkstatt`) – verified: 26 Nov – 13 Dec 2026, daily 14:30–16 and 16:30–18, children 6–12, free with online booking at the Kindermuseum. Source: https://www.muenchen.de/veranstaltungen/kinder/himmelswerkstatt-christkindlmarkt-2026

## Places (`assets/data/places.json`)

Winter hours and free/paid status. `muenchen_de_url` is only set where a real muenchen.de page about the place exists.

- **Surfers at the Eisbach wave** (`eisbach-wave`): Open space; watching is free. Page: English Garden overview. No own muenchen.de page found. Source: https://www.muenchen.de/en/sights/attractions/english-garden
- **Monopteros in the English Garden** (`monopteros`): Open space, free. Source: https://www.muenchen.de/en/sights/monopteros
- **Beer garden at the Chinese Tower** (`chinesischer-turm`): Beer garden, seasonal (spring–autumn only in the app). Page: English Garden overview. Winter hours not checked (not suggested in winter). Source: https://www.muenchen.de/en/sights/attractions/english-garden
- **Rowing boat on Kleinhesseloher See** (`kleinhesseloher-see`): Rowing boats, seasonal (spring/summer only in the app). Page: English Garden overview. Boat hours/prices not checked. Source: https://www.muenchen.de/en/sights/attractions/english-garden
- **Stroll through Viktualienmarkt** (`viktualienmarkt`): Minimum selling hours Nov–Mar: Mon–Fri 10–17, Sat 10–15, Sun closed; looking is free. Source: https://www.muenchen.de/en/sights/attractions/viktualienmarkt-top-sight-munich
- **Glockenspiel at Marienplatz** (`marienplatz-glockenspiel`): Glockenspiel daily 11 and 12, Mar–Oct also 17 (as in the description); square free. Source: https://www.muenchen.de/sehenswuerdigkeiten/top-sehenswuerdigkeiten/marienplatz
- **Climb the Alter Peter tower** (`alter-peter`): Tower winter (Nov–Mar): Mon–Fri 9–18:30, Sat/Sun/holidays 9–19:30; Christmas and New Year's Eve 9–14 (applied to 24 + 31 Dec); closed 25 Dec, 1 Jan; paid (5 euros). Source: https://www.muenchen.de/sehenswuerdigkeiten/kirchen-und-kloester/st-peter
- **Find the Devil's Footprint in the Frauenkirche** (`frauenkirche-teufelstritt`): Daily 8–20; interior free. Source: https://www.muenchen.de/en/sights/churches/cathedral-church-our-lady-all-about-frauenkirche-munich
- **Be amazed in the Asamkirche** (`asamkirche`): Nov–Mar daily 9–18, Fridays 13–18; free. Source: https://www.muenchen.de/en/sights/churches/asam-church-late-baroque-masterpiece-sendlinger-strasse
- **Deutsches Museum** (`deutsches-museum`): Daily 9–17 (last entry 16:30); closed 24, 25, 31 Dec 2026 and 1 Jan 2027; paid. Source: https://www.deutsches-museum.de/museumsinsel/besuch/oeffnungszeiten
- **Pinakothek der Moderne** (`pinakothek-der-moderne`): Tue–Sun 10–18, Thu 10–20, Mon closed; 10 euros, Sundays 1 euro. Source: https://www.pinakothek-der-moderne.de/besuch-planen/
- **Alte Pinakothek** (`alte-pinakothek`): Tue/Wed 10–20, Thu–Sun 10–18, Mon closed; 12 euros, Sundays 4 euros (5 Nov 2026 – 6 Apr 2027): description changed from "1 euro" to "cheaper on Sundays". Source: https://www.pinakothek.de/de/besuch
- **Museum Brandhorst** (`museum-brandhorst`): Tue–Sun 10–18, Thu 10–20, Mon closed; closed 24, 25, 31 Dec; 7 euros, Sundays 1 euro. Source: https://www.muenchen.de/sehenswuerdigkeiten/museen/museum-brandhorst
- **Lenbachhaus – The Blue Rider** (`lenbachhaus`): Tue–Sun 10–18, Thu 10–20, Mon closed; 10 euros. Source: https://www.muenchen.de/sehenswuerdigkeiten/museen/lenbachhaus-muenchen
- **Look around BMW Welt** (`bmw-welt`): Building Mon–Sat 7:30–24, Sun 9–24; exhibitions staffed 9–18 (used); free entry. Source is the city's business directory (branchenbuch.portal.muenchen.de); no muenchen.de article found, so muenchen_de_url stays empty. Source: https://branchenbuch.portal.muenchen.de/mhp/1352438/
- **View from the Olympiaberg** (`olympiaberg`): Open space, free. Source: https://www.muenchen.de/sehenswuerdigkeiten/aussichtspunkte/olympiaberg
- **SEA LIFE in the Olympic Park** (`sea-life`): Mon–Fri 10–17, Sat/Sun 9–18 (Bavarian holidays 9–18 not modelled); closed 24 Dec; paid. Source: https://www.muenchen.de/node/5647
- **Music in the Hofgarten** (`hofgarten`): Open space, free. No muenchen.de page found (left empty). Source: –
- **Nymphenburg Palace Park** (`nymphenburg-park`): Park free to enter. Source: https://www.muenchen.de/en/sights/parks/nymphenburg-palace-park
- **Greenhouses at the Botanical Garden** (`botanischer-garten`): Winter (25 Oct 2026 – 27 Mar 2027): grounds 9–16:30, greenhouses close 30 min earlier = 9–16; closed 24 + 31 Dec; greenhouses paid. Source: https://www.muenchen.de/en/sights/museums/botanical-garden
- **Museum of Man and Nature** (`museum-mensch-natur`): Tue–Fri 9–17, Sat/Sun 10–18, Mon closed; closed 24, 25, 31 Dec, 1 Jan; paid. Source: https://www.muenchen.de/en/sights/museums/museum-mensch-und-natur-en
- **Asian gardens in Westpark** (`westpark`): Open space, free. Source: https://www.muenchen.de/en/sights/parks/westpark
- **Gravel beaches at the Flaucher** (`flaucher`): Open space, free. No muenchen.de page found (left empty). Source: –
- **Swim in the Müller'sches Volksbad** (`muellersches-volksbad`): Mon 15–22, Tue–Thu 7:30–22, Fri/Sat 11–21, Sun 10–18; 24 + 31 Dec and 1 Jan have special hours that are not published, so treated as closed; paid. Source: https://www.muenchen.de/freizeit/hallenbaeder/muellersches-volksbad
- **Hellabrunn Zoo** (`tierpark-hellabrunn`): 25 Oct 2026 – 19 Mar 2027 daily 9–17; 24 + 31 Dec 9–16; paid. Source: https://www.hellabrunn.de/en/park-visit/general-information/opening-hours-and-directions
- **The Bavaria statue above the Theresienwiese** (`bavaria-theresienwiese`): Open space, free (statue interior not suggested). No muenchen.de page found (left empty). Source: –
- **Evening light at Königsplatz** (`koenigsplatz`): Open space, free. Source: https://www.muenchen.de/en/sights/konigsplatz-munich-sights-events-and-history
- **People-watching at Gärtnerplatz** (`gaertnerplatz`): Open space, free. Source: https://www.muenchen.de/sehenswuerdigkeiten/sehenswerte-plaetze/gaertnerplatz
- **Deer at the Hirschgarten** (`hirschgarten`): Park free to enter. Source: https://www.muenchen.de/en/sights/parks/hirschgarten
- **Up the Luitpold hill** (`luitpoldpark`): Park free to enter. Source: https://www.muenchen.de/en/sights/parks/luitpoldpark
- **Brass band at the Hofbräuhaus** (`hofbraeuhaus`): Daily 11–24, last drinks 23:30 (used as closing time); paid. No muenchen.de article found. Source: https://www.hofbraeuhaus.de/
- **Munich Residenz** (`residenz`): Winter (20 Oct – 31 Mar) daily 10–17, last entry 16; 10 euros. Source: https://www.muenchen.de/sehenswuerdigkeiten/museen/residenz
- **Cool your feet at the Stachus fountain** (`karlsplatz-brunnen`): Open space, free (fountain runs in summer, place is seasonal in the data). Source: https://www.muenchen.de/sehenswuerdigkeiten/sehenswerte-plaetze/karlsplatz-stachus
- **Walk to the lit-up Maximilianeum** (`maximilianeum`): Outside view only, free. Source: https://www.muenchen.de/en/sights/maximilianeum
- **The golden Angel of Peace** (`friedensengel`): Open space, free. Page: Maximiliansanlagen. Source: https://www.muenchen.de/en/sights/parks/maximiliansanlagen

## Photos

Every photo comes from Wikimedia Commons with a free licence; author, licence and file page are stored next to the image (`photo` in the JSON, `lib/data/fallback_photos.dart` for the general Munich views) and listed on the Photo credits page (Me menu). Picked by `tools/place_photos/fetch_place_photos.dart`, reviewed by a human; rejected files are listed in the tool.

## Munich secrets (assets/data/secrets.json)

Checked on 28 Nov 2026: each fact was read in the source text (German Wikipedia) and the URL returned
HTTP 200. Stories are in our own words. Left out because no source backed them: Juliet's statue at
the Old Town Hall, the Wolpertinger museum, "Englischer Garten is larger than Central Park".

- **The Devil's footprint** (Frauenkirche): https://de.wikipedia.org/wiki/Frauenkirche_(M%C3%BCnchen)
- **The shirkers' alley** (Viscardigasse): https://de.wikipedia.org/wiki/Dr%C3%BCckebergergasse
- **Rub the lion's nose** (Residenz): https://de.wikipedia.org/wiki/M%C3%BCnchner_Residenz
- **When the Glockenspiel dances** (Marienplatz): https://de.wikipedia.org/wiki/Neues_Rathaus_(M%C3%BCnchen)
- **Washing the empty purse** (Fish Fountain): https://de.wikipedia.org/wiki/Fischbrunnen_(M%C3%BCnchen)
- **How the Eisbach wave began** (Eisbach by the Haus der Kunst): https://de.wikipedia.org/wiki/Eisbach_(Isar)
- **Kilometre zero** (Mary Column): https://de.wikipedia.org/wiki/Mariens%C3%A4ule_(M%C3%BCnchen)
- **A hill made of rubble** (Olympiaberg): https://de.wikipedia.org/wiki/Olympiaberg
- **Who was Stachus?** (Stachus): https://de.wikipedia.org/wiki/Stachus
- **306 steps to the Föhn view** (Alter Peter): https://de.wikipedia.org/wiki/St._Peter_(M%C3%BCnchen)
- **A temple on a hill built by hand** (Monopteros): https://de.wikipedia.org/wiki/Englischer_Garten_(M%C3%BCnchen)
- **Inside the Bavaria's head** (Bavaria statue): https://de.wikipedia.org/wiki/Bavaria_(Statue)
- **A window onto the altar** (Asamkirche): https://de.wikipedia.org/wiki/Asamkirche_(M%C3%BCnchen)
- **Fountains for comedians** (Viktualienmarkt): https://de.wikipedia.org/wiki/Viktualienmarkt
- **A "Musäum" in a city gate** (Isartor): https://de.wikipedia.org/wiki/Valentin-Karlstadt-Mus%C3%A4um
- **A piece of Florence** (Feldherrnhalle): https://de.wikipedia.org/wiki/Feldherrnhalle
- **Only the brass band goes up** (Chinese Tower): https://de.wikipedia.org/wiki/Chinesischer_Turm_(M%C3%BCnchen)

## Walks (assets/data/walks.json, routes.json)

Stop coordinates checked against de.wikipedia.org and OpenStreetMap (Nominatim) on 29 Nov 2026. Walking paths pre-computed by `tools/walk_routes/build_routes.py`: route data © OpenStreetMap contributors, routed with OSRM (FOSSGIS `routed-foot`, routing.openstreetmap.de).
