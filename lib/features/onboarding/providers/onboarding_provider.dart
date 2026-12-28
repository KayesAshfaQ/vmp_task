import 'package:flutter/foundation.dart';

import '../../../core/services/preferences_service.dart';

/// Feature-first provider managing Screen 1 (`What are you into?`) state.
class OnboardingProvider extends ChangeNotifier {
  OnboardingProvider({PreferencesService? preferences})
    : _preferences = preferences,
      _selectedInterestIds = Set<String>.from(
        preferences?.selectedInterests ?? const <String>[],
      ),
      _isCompleted = preferences?.onboardingCompleted ?? false,
      _isSkipped = preferences?.onboardingSkipped ?? false;

  final PreferencesService? _preferences;

  final Set<String> _selectedInterestIds;
  bool _isCompleted;
  bool _isSkipped;

  static const int minRequiredInterests = 3;

  Set<String> get selectedInterestIds => Set.unmodifiable(_selectedInterestIds);
  bool get isCompleted => _isCompleted;
  bool get isSkipped => _isSkipped;
  int get selectedCount => _selectedInterestIds.length;
  bool get hasMinimumInterests => selectedCount >= minRequiredInterests;

  bool isSelected(String interestId) =>
      _selectedInterestIds.contains(interestId);

  Future<void> toggleInterest(String interestId) async {
    if (_selectedInterestIds.contains(interestId)) {
      _selectedInterestIds.remove(interestId);
    } else {
      _selectedInterestIds.add(interestId);
    }
    notifyListeners();
    await _preferences?.setSelectedInterests(_selectedInterestIds);
  }

  Future<void> completeOnboarding() async {
    _isCompleted = true;
    _isSkipped = false;
    notifyListeners();
    await _preferences?.setSelectedInterests(_selectedInterestIds);
    await _preferences?.setOnboardingCompleted(true);
    await _preferences?.setOnboardingSkipped(false);
  }

  Future<void> skipOnboarding() async {
    _isCompleted = true;
    _isSkipped = true;
    notifyListeners();
    await _preferences?.setOnboardingCompleted(true);
    await _preferences?.setOnboardingSkipped(true);
  }

  Future<void> reset() async {
    _selectedInterestIds.clear();
    _isCompleted = false;
    _isSkipped = false;
    notifyListeners();
    await _preferences?.setSelectedInterests(const <String>[]);
    await _preferences?.setOnboardingCompleted(false);
    await _preferences?.setOnboardingSkipped(false);
  }
}
