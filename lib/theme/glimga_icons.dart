import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../data/models/common.dart';
import '../data/models/weather.dart';

/// One icon set for the whole app: Phosphor Icons (MIT), regular weight;
/// the fill weight only for the selected navigation item.
/// No emoji anywhere – meaning is carried by these icons or by words.
abstract final class GlimgaIcons {
  static const IconData sparkle = PhosphorIconsRegular.sparkle;
  static const IconData settings = PhosphorIconsRegular.gear;
  static const IconData back = PhosphorIconsRegular.caretLeft;
  static const IconData close = PhosphorIconsRegular.x;
  static const IconData check = PhosphorIconsRegular.check;
  static const IconData next = PhosphorIconsRegular.arrowRight;
  static const IconData favorite = PhosphorIconsRegular.heart;
  static const IconData bookmark = PhosphorIconsRegular.bookmarkSimple;
  static const IconData location = PhosphorIconsRegular.mapPin;
  static const IconData info = PhosphorIconsRegular.info;
  static const IconData lightbulb = PhosphorIconsRegular.lightbulb;
  static const IconData duration = PhosphorIconsRegular.clock;
  static const IconData free = PhosphorIconsRegular.confetti;
  static const IconData paid = PhosphorIconsRegular.currencyEur;
  static const IconData indoor = PhosphorIconsRegular.house;
  static const IconData outdoor = PhosphorIconsRegular.tree;
  static const IconData clock = PhosphorIconsRegular.clock;
  static const IconData calendar = PhosphorIconsRegular.calendarBlank;
  static const IconData sunset = PhosphorIconsRegular.sunHorizon;
  static const IconData speech = PhosphorIconsRegular.chatCircleText;
  static const IconData openLink = PhosphorIconsRegular.arrowSquareOut;
  static const IconData smile = PhosphorIconsRegular.smiley;
  static const IconData mission = PhosphorIconsRegular.flag;
  static const IconData streak = PhosphorIconsRegular.fire;
  static const IconData walk = PhosphorIconsRegular.personSimpleWalk;
  static const IconData news = PhosphorIconsRegular.newspaper;
  static const IconData demo = PhosphorIconsRegular.flask;
  static const IconData reset = PhosphorIconsRegular.arrowCounterClockwise;
  static const IconData replay = PhosphorIconsRegular.arrowClockwise;
  static const IconData language = PhosphorIconsRegular.translate;
  static const IconData local = PhosphorIconsRegular.buildings;
  static const IconData visitor = PhosphorIconsRegular.mapTrifold;
  static const IconData anyone = PhosphorIconsRegular.usersThree;
  static const IconData money = PhosphorIconsRegular.piggyBank;
  static const IconData empty = PhosphorIconsRegular.moon;
  static const IconData error = PhosphorIconsRegular.smileySad;
  static const IconData done = PhosphorIconsRegular.checkCircle;
  static const IconData evening = PhosphorIconsRegular.sunHorizon;
  static const IconData summer = PhosphorIconsRegular.sun;
  static const IconData christmas = PhosphorIconsRegular.gift;
  static const IconData lock = PhosphorIconsRegular.lock;
  static const IconData camera = PhosphorIconsRegular.camera;
  static const IconData noCamera = PhosphorIconsRegular.cameraSlash;
  static const IconData face = PhosphorIconsRegular.smileyBlank;
  static const IconData route = PhosphorIconsRegular.path;
  static const IconData map = PhosphorIconsRegular.mapTrifold;
  static const IconData directions = PhosphorIconsRegular.compass;
  static const IconData destination = PhosphorIconsRegular.flagCheckered;
  static const IconData offline = PhosphorIconsRegular.cloudSlash;
  static const IconData event = PhosphorIconsRegular.calendarStar;
  static const IconData grid = PhosphorIconsRegular.gridFour;
  static const IconData photo = PhosphorIconsRegular.images;
  static const IconData filters = PhosphorIconsRegular.slidersHorizontal;
  static const IconData chevron = PhosphorIconsRegular.caretRight;
  static const IconData privacy = PhosphorIconsRegular.shieldCheck;
  static const IconData freshStart = PhosphorIconsRegular.arrowsClockwise;

  // Navigation: regular when unselected, fill when selected.
  // Surprise = smiley (smile to unlock).
  static const IconData tabToday = PhosphorIconsRegular.sun;
  static const IconData tabTodaySelected = PhosphorIconsFill.sun;
  static const IconData tabSurprise = PhosphorIconsRegular.smiley;
  static const IconData tabSurpriseSelected = PhosphorIconsFill.smiley;
  static const IconData tabWalk = PhosphorIconsRegular.footprints;
  static const IconData tabWalkSelected = PhosphorIconsFill.footprints;
  static const IconData tabMe = PhosphorIconsRegular.user;
  static const IconData tabMeSelected = PhosphorIconsFill.user;

  static IconData weather(WeatherCondition c, {bool isDay = true}) => switch (c) {
        WeatherCondition.clear => isDay ? PhosphorIconsRegular.sun : PhosphorIconsRegular.moon,
        WeatherCondition.partlyCloudy => isDay ? PhosphorIconsRegular.cloudSun : PhosphorIconsRegular.cloudMoon,
        WeatherCondition.cloudy => PhosphorIconsRegular.cloud,
        WeatherCondition.fog => PhosphorIconsRegular.cloudFog,
        WeatherCondition.drizzle => PhosphorIconsRegular.cloudRain,
        WeatherCondition.rain => PhosphorIconsRegular.cloudRain,
        WeatherCondition.snow => PhosphorIconsRegular.cloudSnow,
        WeatherCondition.thunderstorm => PhosphorIconsRegular.cloudLightning,
        WeatherCondition.unknown => PhosphorIconsRegular.cloudSun,
      };

  /// Walk types: nature / river / view / city.
  static IconData walkType(String type) => switch (type) {
        'nature' => PhosphorIconsRegular.tree,
        'river' => PhosphorIconsRegular.waves,
        'view' => PhosphorIconsRegular.mountains,
        _ => PhosphorIconsRegular.buildings,
      };

  static IconData company(Company c) => switch (c) {
        Company.alone => PhosphorIconsRegular.user,
        Company.kids => PhosphorIconsRegular.baby,
        Company.friends => PhosphorIconsRegular.users,
        Company.partner => PhosphorIconsRegular.heart,
        Company.grandparents => PhosphorIconsRegular.armchair,
      };

  static IconData category(String category) => switch (category) {
        'park' => PhosphorIconsRegular.tree,
        'view' => PhosphorIconsRegular.mountains,
        'museum' => PhosphorIconsRegular.bank,
        'market' => PhosphorIconsRegular.storefront,
        'church' => PhosphorIconsRegular.church,
        'water' => PhosphorIconsRegular.waves,
        'beergarden' => PhosphorIconsRegular.beerStein,
        'food' => PhosphorIconsRegular.forkKnife,
        'christmas_market' => PhosphorIconsRegular.gift,
        'kids' => PhosphorIconsRegular.puzzlePiece,
        'animals' => PhosphorIconsRegular.pawPrint,
        'square' => PhosphorIconsRegular.buildings,
        'festival' => PhosphorIconsRegular.ticket,
        'ice_skating' => PhosphorIconsRegular.snowflake,
        'swimming' => PhosphorIconsRegular.swimmingPool,
        'garden' => PhosphorIconsRegular.flower,
        _ => PhosphorIconsRegular.sparkle,
      };
}
