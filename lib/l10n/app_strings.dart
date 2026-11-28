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
  String get comingSoon => _t('Kommt bald ✨', 'Coming soon ✨');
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
  String get welcomeTitle => _t('Servus! 👋', 'Servus! 👋');
  String get welcomeBody => _t(
        'Glimga sagt dir jeden Tag, was du in München Schönes machen kannst.',
        'Every day, Glimga tells you one nice thing to do in Munich.',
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
  String companyEmoji(Company c) => switch (c) {
        Company.alone => '🧍',
        Company.kids => '🧒',
        Company.friends => '👯',
        Company.partner => '💑',
        Company.grandparents => '👵',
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

  String weatherEmoji(WeatherCondition c, {bool isDay = true}) => switch (c) {
        WeatherCondition.clear => isDay ? '☀️' : '🌙',
        WeatherCondition.partlyCloudy => isDay ? '🌤️' : '☁️',
        WeatherCondition.cloudy => '☁️',
        WeatherCondition.fog => '🌫️',
        WeatherCondition.drizzle => '🌦️',
        WeatherCondition.rain => '🌧️',
        WeatherCondition.snow => '❄️',
        WeatherCondition.thunderstorm => '⛈️',
        WeatherCondition.unknown => '🌤️',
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
  String get freeToday => _t('Heute kostenlos', 'Free today');
  String get freeTodayHint => _t('Nur Sachen ohne Eintritt', 'Only things that cost nothing');

  // ---------- Suggestion card ----------
  String get free => _t('Kostenlos', 'Free');
  String get paid => '€';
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
  String openUntil(String time) => _t('Heute bis $time', 'Today until $time');
  String get moreInfo => _t('Mehr Infos', 'More info');
  String get moreOnMuenchenDe => _t('Mehr auf muenchen.de', 'More on muenchen.de');
  String get linkFailed =>
      _t('Link konnte nicht geöffnet werden.', 'Could not open the link.');
  String get bavarianHint => _t('Bairisch für Anfänger', 'Bavarian for beginners');
  String get notVerified => _t('Termine noch ohne Gewähr', 'Dates not yet verified');
  String get swipeHint =>
      _t('Wische nach rechts zum Merken, links für den nächsten.', 'Swipe right to save, left for the next one.');
  String get nextCard => _t('Nächster', 'Next');
  String get illDoIt => _t('Mach ich!', "I'll do it!");
  String get savedSnack => _t('Gemerkt! Viel Spaß ✨', 'Saved! Have fun ✨');
  String get stackEndTitle => _t("Das war's für jetzt!", "That's all for now!");
  String get stackEndBody => _t(
        'Du hast alle Vorschläge gesehen. Nochmal von vorn?',
        "You've seen every idea for right now. Start again?",
      );
  String get startOver => _t('Von vorn', 'Start over');
  String get emptyTitle => _t('Gerade passt nichts 🤔', 'Nothing fits right now 🤔');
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
      _t('😊 Lächle für die Überraschung des Tages', "😊 Smile for today's surprise");
  String get smileSub => _t('Bingo & Event des Tages', 'Bingo & event of the day');
  String get missionTitle => _t('Mini-Mission', 'Tiny mission');
  String get missionSub => _t('Eine kleine gute Tat', 'One small good deed');
  String get walkTitle => _t('Glimmer-Spaziergang', 'Glimmer Walk');
  String get walkSub => _t('3 Stationen, ganz nah', '3 stops, close by');
  String get newsTitle => _t('3 gute Dinge heute', '3 good things today');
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
  String get demoSun => _t('☀️ Sonne', '☀️ Sun');
  String get demoRain => _t('🌧️ Regen', '🌧️ Rain');
  String get demoSnow => _t('❄️ Schnee', '❄️ Snow');
  String get demoToday => _t('Heute', 'Today');
  String get demoSummer => _t('☀️ Sommer', '☀️ Summer');
  String get demoChristmas => _t('🎄 Advent', '🎄 Christmas');
  String get demoEvening => _t('🌆 Abend', '🌆 Evening');
  String get demoTime => _t('Uhrzeit', 'Time');
  String get demoNow => _t('Jetzt', 'Now');
  String get demoReset => _t('Alles zurücksetzen', 'Reset everything');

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
        'Noch nichts gemerkt. Wische eine Karte nach rechts!',
        'Nothing saved yet. Swipe a card to the right!',
      );
  String get remove => _t('Entfernen', 'Remove');
  String get showIntroAgain => _t('Begrüßung nochmal zeigen', 'Show the welcome again');
  String get aboutTitle => _t('Über Glimga', 'About Glimga');
  String get aboutBody => _t(
        'Ein Projekt für den hackaTUM 2026 – Challenge „Happy vibes Munich“ der '
            'Landeshauptstadt München. Kein Login, keine Werbung. Die Kamera wird '
            'nur auf deinem Gerät genutzt, kein Bild wird gespeichert oder gesendet.',
        'A hackaTUM 2026 project for the City of Munich challenge "Happy vibes '
            'Munich". No login, no ads. The camera is only used on your device – no '
            'image is ever saved or sent.',
      );
  String get weatherAttribution =>
      _t('Wetterdaten: Open-Meteo.com (CC BY 4.0)', 'Weather data: Open-Meteo.com (CC BY 4.0)');
  String get licenses => _t('Lizenzen', 'Licences');
}
