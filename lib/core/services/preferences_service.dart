import 'package:shared_preferences/shared_preferences.dart';

/// Stored state for the Just-in-Time notification permission ask.
enum NotificationPromptState {
  notAsked,
  granted,
  denied,
  permanentlyDenied,
  dismissed,
}

/// Thin persistence wrapper using `shared_preferences`.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _keySelectedInterests = 'selected_interests';
  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyOnboardingSkipped = 'onboarding_skipped';
  static const String _keyNotificationPromptState = 'notification_prompt_state';

  static Future<PreferencesService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService(prefs);
  }

  List<String> get selectedInterests =>
      _prefs.getStringList(_keySelectedInterests) ?? const <String>[];

  Future<void> setSelectedInterests(Iterable<String> ids) async {
    await _prefs.setStringList(_keySelectedInterests, ids.toList());
  }

  bool get onboardingCompleted =>
      _prefs.getBool(_keyOnboardingCompleted) ?? false;

  Future<void> setOnboardingCompleted(bool value) async {
    await _prefs.setBool(_keyOnboardingCompleted, value);
  }

  bool get onboardingSkipped => _prefs.getBool(_keyOnboardingSkipped) ?? false;

  Future<void> setOnboardingSkipped(bool value) async {
    await _prefs.setBool(_keyOnboardingSkipped, value);
  }

  NotificationPromptState get notificationPromptState {
    final raw = _prefs.getString(_keyNotificationPromptState);
    return NotificationPromptState.values.firstWhere(
      (state) => state.name == raw,
      orElse: () => NotificationPromptState.notAsked,
    );
  }

  Future<void> setNotificationPromptState(NotificationPromptState state) async {
    await _prefs.setString(_keyNotificationPromptState, state.name);
  }

  Future<void> clearAll() async {
    await _prefs.remove(_keySelectedInterests);
    await _prefs.remove(_keyOnboardingCompleted);
    await _prefs.remove(_keyOnboardingSkipped);
    await _prefs.remove(_keyNotificationPromptState);
  }
}
