import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Stored state for the Just-in-Time notification permission ask.
enum NotificationPromptState {
  notAsked,
  granted,
  denied,
  permanentlyDenied,
  dismissed,
}

/// Thin persistence wrapper using `shared_preferences` (plus `dart:convert`
/// JSON for demo Meet & Chat state so swipes, matches, and messages survive
/// app restarts).
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _keySelectedInterests = 'selected_interests';
  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyOnboardingSkipped = 'onboarding_skipped';
  static const String _keyNotificationPromptState = 'notification_prompt_state';
  static const String _keyMeetStateJson = 'meet_state_json';
  static const String _keyChatStateJson = 'chat_state_json';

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

  Map<String, dynamic>? get meetStateJson => _readJsonMap(_keyMeetStateJson);

  Future<void> setMeetStateJson(Map<String, dynamic> data) async {
    await _prefs.setString(_keyMeetStateJson, jsonEncode(data));
  }

  Future<void> clearMeetState() async {
    await _prefs.remove(_keyMeetStateJson);
  }

  Map<String, dynamic>? get chatStateJson => _readJsonMap(_keyChatStateJson);

  Future<void> setChatStateJson(Map<String, dynamic> data) async {
    await _prefs.setString(_keyChatStateJson, jsonEncode(data));
  }

  Future<void> clearChatState() async {
    await _prefs.remove(_keyChatStateJson);
  }

  Map<String, dynamic>? _readJsonMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  Future<void> clearAll() async {
    await _prefs.remove(_keySelectedInterests);
    await _prefs.remove(_keyOnboardingCompleted);
    await _prefs.remove(_keyOnboardingSkipped);
    await _prefs.remove(_keyNotificationPromptState);
    await _prefs.remove(_keyMeetStateJson);
    await _prefs.remove(_keyChatStateJson);
  }
}
