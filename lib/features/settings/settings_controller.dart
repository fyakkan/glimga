import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_prefs.dart';
import '../../data/models/common.dart';
import '../../data/providers.dart';

class UserSettings {
  const UserSettings({
    required this.language,
    this.onboardingDone = false,
    this.isLocal = false,
    this.defaultCompany,
  });

  final AppLanguage language;
  final bool onboardingDone;

  /// Locals do not see Bavarian phrase hints.
  final bool isLocal;
  final Company? defaultCompany;

  bool get showPhraseHints => !isLocal;

  UserSettings copyWith({
    AppLanguage? language,
    bool? onboardingDone,
    bool? isLocal,
    Company? Function()? defaultCompany,
  }) =>
      UserSettings(
        language: language ?? this.language,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        isLocal: isLocal ?? this.isLocal,
        defaultCompany: defaultCompany == null ? this.defaultCompany : defaultCompany(),
      );
}

/// Onboarding answers and settings, persisted in shared_preferences.
class SettingsController extends Notifier<UserSettings> {
  AppPrefs get _prefs => ref.read(appPrefsProvider);

  @override
  UserSettings build() {
    final prefs = ref.watch(appPrefsProvider);
    return UserSettings(
      language: AppLanguage.tryParse(prefs.getString(PrefKeys.language)) ??
          ref.watch(deviceLanguageProvider),
      onboardingDone: prefs.getBool(PrefKeys.onboardingDone) ?? false,
      isLocal: prefs.getBool(PrefKeys.isLocal) ?? false,
      defaultCompany: Company.tryParse(prefs.getString(PrefKeys.defaultCompany)),
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    await _prefs.setString(PrefKeys.language, language.name);
  }

  Future<void> setIsLocal({required bool isLocal}) async {
    state = state.copyWith(isLocal: isLocal);
    await _prefs.setBool(PrefKeys.isLocal, value: isLocal);
  }

  Future<void> setDefaultCompany(Company? company) async {
    state = state.copyWith(defaultCompany: () => company);
    if (company == null) {
      await _prefs.remove(PrefKeys.defaultCompany);
    } else {
      await _prefs.setString(PrefKeys.defaultCompany, company.name);
    }
  }

  Future<void> completeOnboarding({
    required bool isLocal,
    required Company? company,
  }) async {
    await setIsLocal(isLocal: isLocal);
    // The onboarding answer becomes the filter's starting value again.
    await _prefs.remove(PrefKeys.filterCompany);
    await setDefaultCompany(company);
    await _prefs.setString(PrefKeys.language, state.language.name);
    state = state.copyWith(onboardingDone: true);
    await _prefs.setBool(PrefKeys.onboardingDone, value: true);
  }

  Future<void> restartOnboarding() async {
    state = state.copyWith(onboardingDone: false);
    await _prefs.setBool(PrefKeys.onboardingDone, value: false);
  }
}

final settingsProvider =
    NotifierProvider<SettingsController, UserSettings>(SettingsController.new);
