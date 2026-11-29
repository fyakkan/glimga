import 'package:flutter/widgets.dart';

import '../data/models/common.dart';
import '../data/models/weather.dart';
import '../features/suggestions/engine/suggestion_models.dart';

/// All UI text in German and English.
///
/// Hand-written instead of generated ARB files: two languages, no build step,
/// and every string is visible in one place.
class AppStrings {
  const AppStrings(this.language);

  static AppStrings of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode;
    return AppStrings(code == 'de' ? AppLanguage.de : AppLanguage.en);
  }

  final AppLanguage language;

  bool get _de => language == AppLanguage.de;
  String _t(String de, String en) => _de ? de : en;

  String get localeName => _de ? 'de_DE' : 'en_GB';

  // ---------- General ----------
  String get appName => 'Glimga';
  String get tagline => _t(
        'Die kleinen hellen Momente, die München zum Leuchten bringen.',
        'The small bright moments that make Munich shine.',
      );
  String get retry => _t('Nochmal versuchen', 'Try again');
  String get loading => _t('Einen Moment …', 'Just a moment …');
  String get comingSoon => _t('Kommt bald', 'Coming soon');
  String get soonBadge => _t('Bald', 'Soon');
  String get close => _t('Schließen', 'Close');
  String get back => _t('Zurück', 'Back');
  String get next => _t('Weiter', 'Next');
  String get skip => _t('Überspringen', 'Skip');
  String get settings => _t('Einstellungen', 'Settings');
  String get errorTitle => _t('Hoppla!', 'Oops!');
  String get errorBody => _t(
        'Da ist etwas schiefgelaufen. Probier es gleich nochmal.',
        'Something went wrong. Please try again in a moment.',
      );

  // ---------- Onboarding ----------
  String get welcomeTitle => _t('Willkommen bei Glimga', 'Welcome to Glimga');
  // The app name appears only once on the welcome page (in the title).
  String get welcomeBody => _t(
        'Jeden Tag sagen wir dir, was du in München Schönes machen kannst.',
        'Every day, we tell you one nice thing to do in Munich.',
      );
  String get chooseLanguage => _t('Welche Sprache?', 'Which language?');
  String get fromMunichQuestion => _t('Bist du aus München?', 'Are you from Munich?');
  String get fromMunichYes => _t('Ja, ich bin Münchner*in', "Yes, I'm a local");
  String get fromMunichNo => _t('Nein, ich bin neu oder zu Besuch', "No, I'm new or visiting");
  String get fromMunichHint => _t(
        'Dann zeigen wir dir kleine bairische Wörter, z. B. „Servus“ = Hallo/Tschüss.',
        'We will show you little Bavarian words, e.g. "Servus" = hello / bye.',
      );
  String get companyQuestion =>
      _t('Mit wem bist du meistens unterwegs?', 'Who do you usually go out with?');
  String get companyHint => _t(
        'Das kannst du jederzeit ändern.',
        'You can change this any time.',
      );
  String get letsGo => _t("Los geht's!", "Let's go!");

  // ---------- Company ----------
  String company(Company c) => switch (c) {
        Company.alone => _t('Allein', 'Alone'),
        Company.kids => _t('Mit Kindern', 'With kids'),
        Company.friends => _t('Mit Freunden', 'With friends'),
        Company.partner => _t('Zu zweit', 'With my partner'),
        Company.grandparents => _t('Mit Oma & Opa', 'With grandparents'),
      };

  // ---------- Today ----------
  String greeting(DateTime now) {
    final h = now.hour;
    if (h >= 5 && h < 11) return _t('Guten Morgen!', 'Good morning!');
    if (h >= 18 || h < 5) return _t('Guten Abend!', 'Good evening!');
    return 'Servus!';
  }

  String get whatToDo => _t('Was machst du heute?', 'What will you do today?');
  String sunsetAt(String time) => _t('Sonnenuntergang $time', 'Sunset $time');
  String get weatherLoading => _t('Wetter wird geladen …', 'Loading weather …');
  String get weatherOffline =>
      _t('Offline – letztes bekanntes Wetter', 'Offline – last known weather');
  String get weatherDemo => _t('Beispielwetter (offline)', 'Sample weather (offline)');
  String get demoActive => _t('Demo-Modus aktiv · tippen zum Beenden', 'Demo mode · tap to end');

  String weatherWord(WeatherCondition c) => switch (c) {
        WeatherCondition.clear => _t('sonnig', 'sunny'),
        WeatherCondition.partlyCloudy => _t('heiter', 'bright'),
        WeatherCondition.cloudy => _t('bewölkt, trocken', 'cloudy, dry'),
        WeatherCondition.fog => _t('neblig', 'foggy'),
        WeatherCondition.drizzle => _t('Nieselregen', 'drizzle'),
        WeatherCondition.rain => _t('Regen', 'rain'),
        WeatherCondition.snow => _t('Schnee', 'snow'),
        WeatherCondition.thunderstorm => _t('Gewitter', 'thunderstorm'),
        WeatherCondition.unknown => _t('trocken', 'dry'),
      };

  String get gettingDark => _t('bald dunkel', 'getting dark');
  String get alreadyDark => _t('schon dunkel', 'dark already');

  // ---------- Filters ----------
  String get filtersTitle => _t('Was passt zu dir?', 'What suits you?');
  String get timeLabel => _t('Wie viel Zeit?', 'How much time?');
  String timeBudget(TimeBudget t) => switch (t) {
        TimeBudget.short => '30 min',
        TimeBudget.medium => '2 h',
        TimeBudget.day => _t('Ganzer Tag', 'Whole day'),
      };
  String get companyLabel => _t('Mit wem?', 'With whom?');
  String get filtersButton => _t('Filter', 'Filters');
  String get filtersOn => _t('Filter aktiv', 'filters on');
  String get filtersOnShort => _t('Aktiv', 'On');
  String get reset => _t('Zurücksetzen', 'Reset');
  String get apply => _t('Anwenden', 'Apply');
  String get freeToday => _t('Heute kostenlos', 'Free today');
  String get freeTodayHint => _t('Nur Sachen ohne Eintritt', 'Only things that cost nothing');

  // ---------- Suggestion card ----------
  String get free => _t('Kostenlos', 'Free');
  String get paid => '€';
  String get paidLabel => _t('Mit Eintritt', 'Paid entry');
  String get indoor => _t('Drinnen', 'Indoors');
  String get outdoor => _t('Draußen', 'Outdoors');
  String durationLabel(int minutes) {
    if (minutes < 60) return '~$minutes min';
    final hours = minutes / 60;
    final text = hours == hours.roundToDouble()
        ? hours.round().toString()
        : hours.toStringAsFixed(1).replaceAll('.', _de ? ',' : '.');
    return '~$text h';
  }

  String opensAt(String time) => _t('Öffnet um $time', 'Opens at $time');
  String openUntil(String time) => _t('Geöffnet bis $time', 'Open until $time');
  String get anytime => _t('Jederzeit', 'Anytime');
  String get saveIdea => _t('Merken', 'Save');
  String get savedIdea => _t('Gemerkt', 'Saved');
  String get removedSaved => _t('Nicht mehr gemerkt.', 'Removed from saved ideas.');
  String get moreInfo => _t('Mehr Infos', 'More info');
  String get moreOnMuenchenDe => _t('Mehr auf muenchen.de', 'More on muenchen.de');
  String get linkFailed =>
      _t('Link konnte nicht geöffnet werden.', 'Could not open the link.');
  String get bavarianHint => _t('Bairisch für Anfänger', 'Bavarian for beginners');
  String get notVerified => _t('Termine noch ohne Gewähr', 'Dates not yet verified');
  // Short on purpose: "Nächster" broke mid-word on a 360 dp phone at 1.3x.
  /// "Überspringen" does not fit the half-width button (not even at 1.0x
  /// on a 360 dp phone), so German says "Weiter".
  String get skipCard => _t('Weiter', 'Skip');
  String get illDoIt => _t('Mach ich!', "I'll do it!");
  String get savedSnack => _t('Gemerkt! Viel Spaß.', 'Saved! Have fun.');
  String get stackEndTitle => _t("Das war's für jetzt!", "That's all for now!");
  String get stackEndBody => _t(
        'Du hast alle Vorschläge gesehen. Nochmal von vorn?',
        "You've seen every idea for right now. Start again?",
      );
  String get startOver => _t('Von vorn', 'Start over');
  String get emptyTitle => _t('Gerade passt nichts', 'Nothing fits right now');
  String get emptyBody => _t(
        'Probier andere Filter – oder ruh dich aus für morgen.',
        'Try other filters – or rest up for tomorrow.',
      );
  String get resetFilters => _t('Filter zurücksetzen', 'Reset filters');

  /// "Why now" text for the most important reason.
  String reason(WhyReason r) => switch (r) {
        WhyReason.coldDryMarket => _t(
            'perfektes Wetter für Glühwein & Lichter',
            'perfect weather for mulled wine & lights',
          ),
        WhyReason.lightsAfterDark =>
          _t('im Dunkeln leuchtet es am schönsten', 'it glows best after dark'),
        WhyReason.rainyIndoor => _t('drinnen bleibst du trocken', 'stay dry indoors'),
        WhyReason.snowyIndoor => _t('drinnen ist es warm', 'warm and cosy indoors'),
        WhyReason.coolOff => _t('Abkühlung am Wasser', 'cool off by the water'),
        WhyReason.sunnyOutdoor => _t('ab in die Sonne!', 'get out in the sun!'),
        WhyReason.cosyIndoor => _t('drinnen ist es gemütlich', 'cosy indoors'),
        WhyReason.pleasantOutdoor => _t('schönes Wetter zum Rausgehen', 'nice weather for a stroll'),
        WhyReason.beforeDark => _t('schaffst du noch vor der Dunkelheit', 'you can still do it before dark'),
        WhyReason.happeningToday => _t('nur jetzt – heute geöffnet', 'only now – open today'),
        WhyReason.freeFun => _t('kostet nichts', 'costs nothing'),
        WhyReason.goodForCompany => _t('passt gut zu euch', 'a good fit for you'),
        WhyReason.fitsTime => _t('passt in deine Zeit', 'fits your time'),
      };

  String categoryLabel(String category) => switch (category) {
        'park' => _t('Park', 'Park'),
        'view' => _t('Aussicht', 'View'),
        'museum' => _t('Museum', 'Museum'),
        'market' => _t('Markt', 'Market'),
        'church' => _t('Kirche', 'Church'),
        'water' => _t('Am Wasser', 'By the water'),
        'beergarden' => _t('Biergarten', 'Beer garden'),
        'food' => _t('Essen', 'Food'),
        'christmas_market' => _t('Christkindlmarkt', 'Christmas market'),
        'kids' => _t('Für Kinder', 'For kids'),
        'animals' => _t('Tiere', 'Animals'),
        'square' => _t('Platz', 'Square'),
        'festival' => _t('Fest', 'Festival'),
        'ice_skating' => _t('Eislaufen', 'Ice skating'),
        'swimming' => _t('Baden', 'Swimming'),
        'garden' => _t('Garten', 'Garden'),
        _ => _t('Sehenswert', 'Worth seeing'),
      };

  // ---------- More today ----------
  String get moreToday => _t('Noch mehr für heute', 'More for today');
  String get smileButton =>
      _t('Lächle für die Überraschung des Tages', "Smile for today's surprise");
  String get smileSub => _t('Bingo & Event des Tages', 'Bingo & event of the day');
  String get missionTitle => _t('Mini-Mission', 'Tiny mission');
  String get missionSub => _t('Eine kleine gute Tat', 'One small good deed');
  String get walkTitle => _t('Glimmer-Spaziergang', 'Glimmer Walk');
  String get walkSub => _t('3 Stationen, ganz nah', '3 stops, close by');
  String get newsTitle => _t('3 gute Dinge in München heute', '3 good things in Munich today');
  String get newsSub => _t('Gute Nachrichten aus München', 'Good news from Munich');

  // ---------- Demo switch ----------
  String get demoTitle => _t('Demo-Schalter', 'Demo switch');
  String get demoBody => _t(
        'Simuliere Wetter und Datum, um die Regeln live zu zeigen.',
        'Simulate weather and date to show the rules live.',
      );
  String get demoWeather => _t('Wetter', 'Weather');
  String get demoDate => _t('Datum', 'Date');
  String get demoLive => _t('Echt', 'Live');
  String get demoSun => _t('Sonne', 'Sun');
  String get demoRain => _t('Regen', 'Rain');
  String get demoSnow => _t('Schnee', 'Snow');
  String get demoToday => _t('Heute', 'Today');
  String get demoSummer => _t('Sommer', 'Summer');
  String get demoChristmas => _t('Advent', 'Christmas');
  String get demoEvening => _t('Abend', 'Evening');
  String get demoTime => _t('Uhrzeit', 'Time');
  String get demoNow => _t('Jetzt', 'Now');
  String get demoReset => _t('Alles zurücksetzen', 'Reset everything');
  String get demoTheme => _t('Weihnachts-Look', 'Christmas look');
  String get demoThemeAuto => _t('Automatisch', 'Auto');
  String get demoThemeOn => _t('Weihnachten an', 'Christmas on');
  String get demoThemeOff => _t('Aus', 'Off');

  // ---------- Settings ----------
  String get languageLabel => _t('Sprache', 'Language');
  String get fromMunichSetting => _t('Ich bin aus München', "I'm from Munich");
  String get fromMunichSettingHint => _t(
        'Aus: Wir zeigen dir bairische Wörter auf den Karten.',
        'Off: we show Bavarian words on the cards.',
      );
  String get usualCompany => _t('Meistens unterwegs …', 'Usually going out …');
  String get anyone => _t('Egal', 'Anyone');
  String get savedPlans => _t('Gemerkte Ideen', 'Saved ideas');
  String get noSavedPlans => _t(
        'Noch keine gemerkten Ideen – tippe auf einer Karte, die dir gefällt, auf „Merken“.',
        'No saved ideas yet – tap Save on a card you like.',
      );
  String get remove => _t('Entfernen', 'Remove');
  String get showIntroAgain => _t('Begrüßung nochmal zeigen', 'Show the welcome again');
  String get aboutTitle => _t('Über Glimga', 'About Glimga');
  String get freshStart => _t('Heute neu starten', 'Start today fresh');
  String get freshStartQuestion => _t(
        'Überraschung, Bingo, Mission, Spaziergang und Karten von heute zurücksetzen?',
        "Reset today's surprise, bingo, mission, walk and cards?",
      );
  String get freshStartConfirm => _t('Zurücksetzen', 'Reset');
  String get cancel => _t('Abbrechen', 'Cancel');
  String get freshStartDone => _t('Neu gestartet', 'Fresh start');
  String get aboutPrivacy => _t('Über Glimga & Datenschutz', 'About & privacy');
  String get aboutWhat => _t(
        'Glimga schlägt dir eine schöne Sache vor, die du jetzt in München machen kannst – '
            'passend zu Wetter, Jahreszeit, Tageszeit und Begleitung. Dazu ein Geheimnis des Tages, '
            'ein Bingo und kleine Spaziergänge.',
        'Glimga suggests one nice thing to do in Munich right now – matching the weather, '
            'the season, the time of day and who you are with. Plus a secret of the day, '
            'a bingo and short walks.',
      );
  String get privacyTitle => _t('Datenschutz', 'Privacy');
  String get privacyCamera => _t(
        'Die Kamera wird nur auf deinem Handy ausgewertet, um ein Lächeln zu erkennen. '
            'Kein Bild wird gespeichert oder gesendet.',
        'The camera is processed on your phone only, to detect a smile. '
            'No image is ever saved or sent.',
      );
  String get privacyNothingSent => _t(
        'Kein Konto, keine Werbung, keine Analyse. Deine Einstellungen, gemerkten Ideen und '
            'Fortschritte bleiben auf diesem Gerät.',
        'No account, no ads, no tracking. Your settings, saved ideas and progress stay on '
            'this device.',
      );
  String get dataSourcesTitle => _t('Datenquellen', 'Data sources');
  String get dataSourcesBody => _t(
        'Orte und Termine: von Hand geprüft, vor allem auf muenchen.de. '
            'Gute Nachrichten: Rathaus Umschau der Stadt München. '
            'Geheimnisse: geprüft mit Wikipedia. '
            'Karte: © OpenStreetMap-Mitwirkende. Fotos: Wikimedia Commons (siehe Fotonachweise).',
        'Places and dates: checked by hand, mostly on muenchen.de. '
            "Good news: the city's Rathaus Umschau. "
            'Secrets: checked with Wikipedia. '
            'Map: © OpenStreetMap contributors. Photos: Wikimedia Commons (see Photo credits).',
      );
  String get openSourceLicences => _t('Open-Source-Lizenzen', 'Open-source licences');
  String get onPhoneOnly => _t('Nur auf deinem Handy', 'On your phone only');
  String get aboutBody => _t(
        'Ein Projekt für den hackaTUM 2026 – Challenge „Happy vibes Munich“ der Landeshauptstadt München.',
        'A hackaTUM 2026 project for the City of Munich challenge "Happy vibes Munich".',
      );
  String get weatherAttribution =>
      _t('Wetterdaten: Open-Meteo.com (CC BY 4.0)', 'Weather data: Open-Meteo.com (CC BY 4.0)');


  // ---------- Navigation ----------
  String get tabToday => _t('Heute', 'Today');
  // Short on purpose: must fit a phone tab at 1.3x text.
  String get tabSurprise => _t('Lächeln', 'Surprise');
  String get tabWalk => _t('Bummel', 'Walk');
  String get tabMe => _t('Ich', 'Me');

  // ---------- Swipe hint ----------
  String get swipeHintFirst => _t('Wische – oder tippe auf die Knöpfe', 'Swipe or tap the buttons');

  // ---------- Walk tab ----------
  String get walkIntro => _t(
        'Kleine Spaziergänge, die dich an schöne Ecken von München führen – '
            'über Parks, am Wasser entlang und zu Aussichten, die man leicht übersieht.',
        'Little walks that lead you to lovely corners of Munich – through parks, '
            'along the water and to views that are easy to miss.',
      );
  String get walkGoSomewhere => _t('Ich will wohin', 'I want to go somewhere');
  String get walkGoSomewhereSub =>
      _t('Ein schöner Weg zu deinem Ziel', 'A nicer way to where you are going');
  String get walkSurpriseMe => _t('Überrasch mich', 'Surprise me');
  String get walkSurpriseMeSub => _t('Drei Stationen ganz in der Nähe', 'Three stops close by');

  // ---------- Me tab ----------
  String get meTitle => _t('Ich', 'Me');
  String glimmersThisWeek(int n) => _de
      ? 'Du hast diese Woche $n Glimmer erlebt'
      : 'You did $n ${n == 1 ? 'glimmer' : 'glimmers'} this week';
  String get glimmersHint => _t(
        'Zählt jedes „Mach ich!“, jede erledigte Mini-Mission und jeden geschafften Spaziergang auf diesem Gerät.',
        'Counts every "I\'ll do it", every tiny mission and every walk finished on this device.',
      );

  // ---------- Surprise tab ----------
  String get surpriseTitle => _t('Überraschung des Tages', "Today's surprise");
  String get surpriseIntro => _t(
        'Lächle in die Kamera und schalte das Münchner Geheimnis des Tages frei.',
        "Smile at the camera to unlock today's Munich secret.",
      );
  String get privacyNote => _t(
        'Nichts wird gespeichert oder gesendet. Dein Lächeln bleibt auf diesem Handy.',
        'Nothing is saved or sent. Your smile stays on this phone.',
      );
  String get startSmile => _t('Kamera starten', 'Start camera');
  String get skipSmile => _t('Überspringen', 'Skip');
  String get smileStarting => _t('Kamera startet …', 'Starting camera …');
  String get smileLookHere => _t('Schau in die Kamera und lächle!', 'Look at the camera and smile!');
  String get smileKeepGoing => _t('Schön! Noch kurz halten …', 'Lovely! Hold it a moment …');
  String get smileNoFace => _t(
        'Wir sehen gerade kein Gesicht. Mehr Licht hilft – oder überspring einfach.',
        "We can't see a face right now. More light helps – or just skip.",
      );
  String get smilePermissionDenied => _t(
        'Ohne Kamera-Erlaubnis geht es nicht – kein Problem, überspring einfach.',
        'No camera permission – no problem, just skip.',
      );
  String get smileNoCamera =>
      _t('Keine Frontkamera gefunden. Überspring einfach.', 'No front camera found. Just skip.');
  String get smileError =>
      _t('Die Kamera macht gerade Probleme. Überspring einfach.', 'The camera is having trouble. Just skip.');
  String get smileMeter => _t('Lächel-Meter', 'Smile meter');
  String get unlockedTitle => _t('Freigeschaltet!', 'Unlocked!');
  String get unlockedBody => _t('Morgen wartet ein neues Geheimnis.', 'A new secret is waiting tomorrow.');
  String get unlockedBySmile =>
      _t('Freigeschaltet durch dein schönes Lächeln', 'Unlocked by your beautiful smile');
  String get todaysSecretIntro => _t('Hier ist das Geheimnis des Tages', "Here's today's secret");
  String get secretTitle => _t('Münchner Geheimnis des Tages', 'Munich secret of the day');
  String get showOnMap => _t('Auf der Karte zeigen', 'Show on map');
  String get secretSource => _t('Quelle', 'Source');
  String get secretNone => _t('Heute kein Geheimnis', 'No secret today');
  String get secretNoneBody =>
      _t('Schau morgen wieder vorbei.', 'Come back tomorrow.');
  String get mapFailed =>
      _t('Karte konnte nicht geöffnet werden.', 'Could not open the map.');
  String get bingoTitle => _t('Bingo des Tages', 'Bingo of the day');
  String get bingoHint =>
      _t('Tippe an, was du heute in München entdeckst.', 'Tap what you spot in Munich today.');
  String get bingoLine => _t('Bingo! Eine Reihe ist voll.', 'Bingo! You got a line.');
  String get bingoFull =>
      _t('Volle Karte! Du bist ein echtes Münchner Kindl.', "Full card! You're a true Münchner Kindl.");
  String bingoProgress(int done, int total) => _t('$done von $total entdeckt', '$done of $total spotted');
  String get eventTitle => _t('Event des Tages', 'Event of the day');
  String get tipTitle => _t('Tipp des Tages', 'Tip of the day');
  String get noEventToday => _t(
        'Heute läuft kein besonderes Event – aber hier ist ein schöner Tipp.',
        'No special event today – but here is a lovely tip.',
      );

  /// Vague timing for unverified events ("usually in Advent").
  String usualTime(int month) => switch (month) {
        11 || 12 => _t('Meist im Advent', 'Usually in Advent'),
        6 || 7 || 8 => _t('Meist im Sommer', 'Usually in summer'),
        9 || 10 => _t('Meist im Herbst', 'Usually in autumn'),
        3 || 4 || 5 => _t('Meist im Frühling', 'Usually in spring'),
        _ => _t('Meist im Winter', 'Usually in winter'),
      };

  // ---------- Demo switch (extra) ----------
  String get demoSurprise => _t('Überraschung', 'Surprise');
  String get demoForceSmile => _t('Lächeln erzwingen', 'Force smile success');
  String get demoLockSurprise => _t('Wieder sperren', 'Lock again');
  String get demoResetHints => _t('Wisch-Tipp zurücksetzen', 'Reset swipe hint');
  String get demoMission => _t('Mini-Mission', 'Tiny mission');
  String get demoResetMission => _t('Mission zurücksetzen', 'Reset mission');
  String get demoStreakFive => _t('Serie auf 5 setzen', 'Set streak to 5');

  // ---------- Tiny mission ----------
  String get missionDone => _t('Erledigt', 'Done');
  String get missionDoneState => _t('Erledigt – schön gemacht!', 'Done – nicely done!');
  String get missionDoneToast => _t('Mission erledigt. Danke!', 'Mission done. Thank you!');
  String get missionHintFresh =>
      _t('Jeder Tag ist ein guter Tag zum Anfangen.', 'Any day is a good day to start.');
  String missionStreak(int days) => days == 1
      ? _t('1 Tag geschafft', '1 day so far')
      : _t('$days Tage am Stück', '$days-day streak');

  // ---------- Good news ----------
  String get newsEmpty => _t('Noch keine guten Nachrichten gespeichert.', 'No good news cached yet.');
  String get newsError => _t(
        'Die guten Nachrichten lassen sich gerade nicht laden.',
        "The good news can't be loaded right now.",
      );
  String get newsSample => _t('Beispiel', 'Sample');
  String get newsSampleNote => _t(
        'Beispiele, keine echten Nachrichten. Echte Meldungen folgen bald.',
        'Samples, not real news. Real items are coming soon.',
      );
  String newsSource(String source) => _t('Quelle: $source', 'Source: $source');
  String get newsRead => _t('Lesen', 'Read');

  // ---------- Glimmer Walk ----------
  String walkTypeLabel(String type) => switch (type) {
        'nature' => _t('Natur', 'Nature'),
        'river' => _t('Am Fluss', 'River'),
        'view' => _t('Aussicht', 'View'),
        _ => _t('Stadt', 'City'),
      };
  String walkLength(int meters, int minutes) {
    final km = (meters / 1000).toStringAsFixed(1);
    return _t('${km.replaceAll('.', ',')} km · etwa $minutes Min.', '$km km · about $minutes min');
  }
  String walkVia(String names) =>
      _t('Wir nehmen den schönen Weg über $names.', 'We take you the beautiful way via $names.');
  String get walkShowAnother => _t('Anderen Spaziergang zeigen', 'Show another');
  String get walkOpenInMaps => _t('In Karten öffnen', 'Open in Maps');
  String get walkStartHere => _t('Hier geht es los', 'Start here');
  String walkMinutesFromLast(int n) =>
      _t('Etwa $n Min. zu Fuß vom letzten Halt', 'About $n min walk from the last stop');
  String walkDuration(int minutes, String area) {
    final base = _t('Etwa $minutes Min.', 'About $minutes min');
    return area.isEmpty ? base : '$base · $area';
  }
  String walkStop(int n) => _t('Halt $n', 'Stop $n');
  String get walkRainy => _t(
        'Heute ist es nass – darum der kürzeste Spaziergang.',
        "It's wet today – so here is the shortest walk.",
      );
  String get walkMapError => _t(
        'Die Karte lädt gerade nicht (kein Internet?). Die Stationen unten funktionieren trotzdem.',
        "The map can't load right now (no internet?). The stops below still work.",
      );
  String get walkMapLabel => _t('Karte mit den Stationen', 'Map with the stops');
  String get walkNone => _t('Heute gibt es keinen Spaziergang.', 'No walk available today.');
  String get walkNoneBody => _t(
        'Schau morgen wieder vorbei – oder probier eine Idee auf „Heute“.',
        'Come back tomorrow – or try an idea on Today.',
      );
  String get walkMapsFailed =>
      _t('Keine Karten-App gefunden.', 'No maps app found.');
  String get osmAttribution => _t('© OpenStreetMap-Mitwirkende', '© OpenStreetMap contributors');
  String get walkStartInGoogleMaps => _t('Spaziergang in Google Maps starten', 'Start walk in Google Maps');
  String get walkStartInGoogleMapsSub => _t(
        'Alle Stationen der Reihe nach, zu Fuß, ab deinem Standort.',
        'All stops in order, on foot, from where you are.',
      );
  String get walkGuideTitle => _t('Schritt für Schritt', 'Step by step');
  String walkStepOf(int n, int total) => _t('Halt $n von $total', 'Stop $n of $total');
  String get walkDirectionsToStop => _t('Weg zu diesem Halt', 'Directions to this stop');
  String get walkImHereNext => _t('Bin da – nächster Halt', "I'm here – next stop");
  String get walkImHereFinish => _t('Bin da – fertig!', "I'm here – finish");
  String get walkComplete => _t('Spaziergang geschafft!', 'Walk complete!');
  String get walkCompleteBody =>
      _t('Schön gemacht. Das zählt als Glimmer.', 'Well done. That counts as a glimmer.');
  String get walkRestart => _t('Spaziergang neu starten', 'Restart walk');
  String walkStepsDone(int done, int total) =>
      _t('$done von $total Stationen geschafft', '$done of $total stops done');

  // ---------- Place photos ----------
  String photoAttribution(String author, String licence) =>
      _t('Foto: $author, $licence, Wikimedia Commons', 'Photo: $author, $licence, Wikimedia Commons');
  String photoOf(String name) => _t('Foto: $name', 'Photo: $name');
  String get photoCredits => _t('Fotonachweise', 'Photo credits');
  String get photoCreditsIntro => _t(
        'Alle Fotos in Glimga stehen unter freien Lizenzen. Tippe auf ein Foto, um die Quelle zu öffnen.',
        'All photos in Glimga are under free licences. Tap a photo to open its source page.',
      );
  String get munichView => _t('Blick auf München', 'View of Munich');
  String get openSource => _t('Quelle öffnen', 'Open source page');
  String get bingoEmpty => _t('Heute gibt es kein Bingo.', 'No bingo today.');
  String get bingoEmptyBody =>
      _t('Morgen wartet eine neue Karte auf dich.', 'A new card is waiting for you tomorrow.');

  // ---------- Walk mode A ----------
  String get routeQuestion => _t('Wohin möchtest du?', 'Where would you like to go?');
  String get routeIntro => _t(
        'Tippe ein Ziel an. Wir zeigen dir einen schöneren Weg dorthin – durch Parks, am Wasser entlang und an Aussichten vorbei.',
        'Tap a destination. We show you a nicer way there – through parks, along the water and past lovely views.',
      );
  String routeTo(String destination) => _t('Zum Ziel: $destination', 'To $destination');
  String routeMeta(int minutes, int stops) =>
      _t('Etwa $minutes Min. · $stops Stationen', 'About $minutes min · $stops stops');
  String get routesNone => _t('Gerade gibt es keine Wege.', 'No routes right now.');

  // ---------- Any destination (runtime scenic routing) ----------
  String get destHint => _t(
        'Tippe auf die Karte, wohin du willst – oder wähle unten einen Ort.',
        'Tap the map where you want to go – or pick a place below.',
      );
  String get locating => _t('Wir suchen deinen Standort …', 'Finding your location …');
  String get locationWhy => _t(
        'Dein Standort ist nur der Startpunkt des Wegs.',
        'We use your location only as the start of the route.',
      );
  String get noLocation => _t(
        'Wir wissen nicht, wo du bist. Setz deinen Start auf der Karte – oder nimm den Demo-Standort.',
        "We don't know where you are. Set your start on the map – or use the demo location.",
      );
  String get setStart => _t('Start auf der Karte setzen', 'Set start on the map');
  String get tapForStart => _t('Tippe jetzt auf die Karte, wo du bist.', 'Now tap the map where you are.');
  String get useDemoLocation => _t('Demo-Standort (Marienplatz)', 'Use demo location (Marienplatz)');
  String get demoLocationOn => _t('Demo: Du startest am Marienplatz.', 'Demo: you start at Marienplatz.');
  String get goHere => _t('Hierhin gehen', 'Go here');
  String get yourPin => _t('Deine Markierung', 'Your pin');
  String get yourStart => _t('Dein Start', 'Your start');
  String get readyRoutes => _t('Fertige schöne Wege', 'Ready-made beautiful routes');
  String get pickPlace => _t('Oder wähle einen Ort', 'Or pick a place');
  String get filterPlaces => _t('Orte filtern', 'Filter places');
  String beautifulWay(String names) => _t('Der schöne Weg: über $names', 'The beautiful way: via $names');
  String get noGreenDetour => _t(
        'Hier gibt es keinen grünen Umweg – das ist der direkte Weg.',
        "No green detour on this one, here's the direct way.",
      );
  String longWalk(String hours) => _t(
        'Das ist ein langer Weg – etwa $hours Std. Vielleicht ein Stück mit der U-Bahn?',
        "That's a long walk – about $hours h. Maybe take the U-Bahn part of the way?",
      );
  String get findingRoute => _t('Wir suchen den schönen Weg …', 'Finding the beautiful way …');
  String get routeFailed => _t(
        'Gerade finden wir keinen Weg (kein Internet?).',
        "We couldn't find a route right now (no internet?).",
      );
  String get openMapsDirect => _t('Direkt in Google Maps öffnen', 'Open in Google Maps directly');
  String get pickInMunich => _t('Bitte wähle einen Punkt in München.', 'Please pick a point in Munich.');
  String get demoLocation => _t('Standort', 'Location');
  String get demoRealLocation => _t('Echter Standort', 'Use real location');
  String get demoAtMarienplatz => _t('Ich bin am Marienplatz', "Pretend I'm at Marienplatz");
  String get privacyRouting => _t(
        'Wenn du einen Weg zu einem frei gewählten Ziel suchst, gehen nur Start und Ziel an den Routing-Dienst routing.openstreetmap.de (OSRM).',
        'When you ask for a route to a destination of your choice, only the start and destination go to the routing service routing.openstreetmap.de (OSRM).',
      );
}
