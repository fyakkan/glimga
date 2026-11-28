import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../data/models/common.dart';
import '../data/models/weather.dart';

/// One icon set for the whole app: Material Symbols Rounded.
/// No emoji anywhere – meaning is carried by these icons or by words.
abstract final class GlimgaIcons {
  static const sparkle = Symbols.auto_awesome_rounded;
  static const settings = Symbols.settings_rounded;
  static const back = Symbols.arrow_back_ios_new_rounded;
  static const close = Symbols.close_rounded;
  static const check = Symbols.check_rounded;
  static const next = Symbols.arrow_forward_rounded;
  static const skipCard = Symbols.arrow_back_rounded;
  static const favorite = Symbols.favorite_rounded;
  static const bookmark = Symbols.bookmark_rounded;
  static const location = Symbols.location_on_rounded;
  static const info = Symbols.info_rounded;
  static const lightbulb = Symbols.lightbulb_rounded;
  static const duration = Symbols.schedule_rounded;
  static const free = Symbols.celebration_rounded;
  static const paid = Symbols.euro_rounded;
  static const indoor = Symbols.home_rounded;
  static const outdoor = Symbols.park_rounded;
  static const clock = Symbols.nest_clock_farsight_analog_rounded;
  static const calendar = Symbols.calendar_today_rounded;
  static const sunset = Symbols.wb_twilight_rounded;
  static const speech = Symbols.record_voice_over_rounded;
  static const openLink = Symbols.open_in_new_rounded;
  static const smile = Symbols.sentiment_very_satisfied_rounded;
  static const mission = Symbols.flag_rounded;
  static const streak = Symbols.local_fire_department_rounded;
  static const walk = Symbols.directions_walk_rounded;
  static const news = Symbols.newspaper_rounded;
  static const demo = Symbols.science_rounded;
  static const reset = Symbols.restart_alt_rounded;
  static const replay = Symbols.replay_rounded;
  static const language = Symbols.translate_rounded;
  static const local = Symbols.location_city_rounded;
  static const visitor = Symbols.map_rounded;
  static const anyone = Symbols.groups_rounded;
  static const money = Symbols.savings_rounded;
  static const empty = Symbols.bedtime_rounded;
  static const error = Symbols.sentiment_dissatisfied_rounded;
  static const done = Symbols.task_alt_rounded;
  static const evening = Symbols.wb_twilight_rounded;
  static const summer = Symbols.sunny_rounded;
  static const christmas = Symbols.featured_seasonal_and_gifts_rounded;
  static const tabToday = Symbols.today_rounded;
  static const tabSurprise = Symbols.sentiment_very_satisfied_rounded;
  static const tabWalk = Symbols.directions_walk_rounded;
  static const tabMe = Symbols.person_rounded;
  static const lock = Symbols.lock_rounded;
  static const camera = Symbols.photo_camera_front_rounded;
  static const noCamera = Symbols.no_photography_rounded;
  static const face = Symbols.face_rounded;
  static const route = Symbols.route_rounded;
  static const map = Symbols.map_rounded;
  static const directions = Symbols.directions_rounded;
  static const offline = Symbols.cloud_off_rounded;
  static const event = Symbols.event_rounded;
  static const grid = Symbols.grid_view_rounded;
  static const photo = Symbols.photo_library_rounded;
  static const filters = Symbols.tune_rounded;
  static const chevron = Symbols.chevron_right_rounded;
  static const privacy = Symbols.shield_rounded;

  static IconData weather(WeatherCondition c, {bool isDay = true}) => switch (c) {
        WeatherCondition.clear => isDay ? Symbols.sunny_rounded : Symbols.bedtime_rounded,
        WeatherCondition.partlyCloudy =>
          isDay ? Symbols.partly_cloudy_day_rounded : Symbols.partly_cloudy_night_rounded,
        WeatherCondition.cloudy => Symbols.cloud_rounded,
        WeatherCondition.fog => Symbols.foggy_rounded,
        WeatherCondition.drizzle => Symbols.rainy_light_rounded,
        WeatherCondition.rain => Symbols.rainy_rounded,
        WeatherCondition.snow => Symbols.weather_snowy_rounded,
        WeatherCondition.thunderstorm => Symbols.thunderstorm_rounded,
        WeatherCondition.unknown => Symbols.partly_cloudy_day_rounded,
      };

  static IconData company(Company c) => switch (c) {
        Company.alone => Symbols.person_rounded,
        Company.kids => Symbols.child_care_rounded,
        Company.friends => Symbols.group_rounded,
        Company.partner => Symbols.favorite_rounded,
        Company.grandparents => Symbols.elderly_rounded,
      };

  static IconData category(String category) => switch (category) {
        'park' => Symbols.park_rounded,
        'view' => Symbols.landscape_rounded,
        'museum' => Symbols.museum_rounded,
        'market' => Symbols.storefront_rounded,
        'church' => Symbols.church_rounded,
        'water' => Symbols.water_rounded,
        'beergarden' => Symbols.sports_bar_rounded,
        'food' => Symbols.restaurant_rounded,
        'christmas_market' => Symbols.featured_seasonal_and_gifts_rounded,
        'kids' => Symbols.toys_rounded,
        'animals' => Symbols.pets_rounded,
        'square' => Symbols.location_city_rounded,
        'festival' => Symbols.festival_rounded,
        'ice_skating' => Symbols.ice_skating_rounded,
        'swimming' => Symbols.pool_rounded,
        'garden' => Symbols.local_florist_rounded,
        _ => Symbols.auto_awesome_rounded,
      };
}
