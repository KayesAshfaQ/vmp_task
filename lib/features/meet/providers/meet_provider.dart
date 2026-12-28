import 'package:flutter/foundation.dart';

import '../../onboarding/models/interest_item.dart';
import '../data/mock_profiles.dart';
import '../models/user_profile.dart';

/// Feature-first provider powering dynamic shared-interest ranking,
/// active/verified/distance filtering, and tailored 1-tap icebreakers.
class MeetProvider extends ChangeNotifier {
  final List<UserProfile> _allProfiles = MockProfiles.all;

  bool _activeAndVerifiedOnly = true;
  int _maxDistanceKm = 20;
  int _selectedSubTab = 0; // 0 = For you, 1 = Daily Picks

  bool get activeAndVerifiedOnly => _activeAndVerifiedOnly;
  int get maxDistanceKm => _maxDistanceKm;
  int get selectedSubTab => _selectedSubTab;

  void toggleActiveAndVerifiedOnly() {
    _activeAndVerifiedOnly = !_activeAndVerifiedOnly;
    notifyListeners();
  }

  void setSelectedSubTab(int index) {
    if (_selectedSubTab == index) return;
    _selectedSubTab = index;
    notifyListeners();
  }

  void reset() {
    _activeAndVerifiedOnly = true;
    _maxDistanceKm = 20;
    _selectedSubTab = 0;
    notifyListeners();
  }

  List<String> sharedInterestsFor(
    UserProfile profile,
    Set<String> userInterests,
  ) {
    if (userInterests.isEmpty) return const <String>[];
    return profile.interests
        .where((id) => userInterests.contains(id))
        .toList(growable: false);
  }

  List<UserProfile> rankedProfiles(Set<String> userInterests) {
    final filtered = _allProfiles.where((profile) {
      if (profile.distanceKm > _maxDistanceKm) return false;
      if (_activeAndVerifiedOnly) {
        return profile.isActiveNow && profile.isFaceVerified;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final sharedA = sharedInterestsFor(a, userInterests).length;
      final sharedB = sharedInterestsFor(b, userInterests).length;
      if (sharedB != sharedA) return sharedB.compareTo(sharedA);
      if (a.isActiveNow != b.isActiveNow) return a.isActiveNow ? -1 : 1;
      return a.distanceKm.compareTo(b.distanceKm);
    });

    if (_selectedSubTab == 1 && filtered.length > 5) {
      return filtered.sublist(0, 5);
    }
    return filtered;
  }

  int countMatchingActiveProfiles(Set<String> userInterests) {
    final activeNearby = _allProfiles.where(
      (p) => p.isActiveNow && p.isFaceVerified && p.distanceKm <= _maxDistanceKm,
    );
    if (userInterests.isEmpty) return activeNearby.length;
    final matched = activeNearby
        .where((p) => sharedInterestsFor(p, userInterests).isNotEmpty)
        .length;
    return matched > 0 ? matched : activeNearby.length;
  }

  UserProfile? findById(String id) {
    for (final profile in _allProfiles) {
      if (profile.id == id) return profile;
    }
    return null;
  }

  List<String> starterIcebreakersFor(
    UserProfile profile,
    Set<String> userInterests,
  ) {
    final shared = sharedInterestsFor(profile, userInterests);
    final orderedIds = <String>[
      ...shared,
      ...profile.interests.where((id) => !shared.contains(id)),
    ];

    final starters = <String>[];
    for (final id in orderedIds) {
      final item = InterestCatalog.findById(id);
      if (item == null) continue;
      starters.add(item.icebreakerTemplate.replaceAll('{area}', profile.area));
      if (starters.length == 3) break;
    }

    if (starters.isEmpty) {
      starters.add(
        'Hey ${profile.firstName}! Nice seeing someone active around ${profile.area}. What\'s been the highlight of your week?',
      );
    }
    return starters;
  }

  String primaryIcebreakerFor(
    UserProfile profile,
    Set<String> userInterests,
  ) => starterIcebreakersFor(profile, userInterests).first;
}
