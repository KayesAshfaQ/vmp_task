import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/preferences_service.dart';
import '../../onboarding/models/interest_item.dart';
import '../data/mock_profiles.dart';
import '../models/user_profile.dart';

enum SwipeDecision { pass, like, icebreaker }

class SwipeRecord {
  const SwipeRecord({
    required this.profileId,
    required this.decision,
    required this.wasMatch,
  });

  final String profileId;
  final SwipeDecision decision;
  final bool wasMatch;
}

/// Feature-first provider powering dynamic shared-interest ranking,
/// active/verified/distance filtering, swipe deck state, persistence,
/// and tailored icebreakers.
class MeetProvider extends ChangeNotifier {
  MeetProvider({this._preferences}) {
    _restoreState();
  }

  static const List<int> distanceOptionsKm = <int>[10, 20, 50];

  final PreferencesService? _preferences;
  final List<UserProfile> _allProfiles = MockProfiles.all;
  final Map<String, SwipeDecision> _swipedDecisions = <String, SwipeDecision>{};
  final List<SwipeRecord> _history = <SwipeRecord>[];
  final Set<String> _matchedProfileIds = <String>{};
  final Set<String> _excludedFromEpoch = <String>{};

  bool _activeAndVerifiedOnly = true;
  int _maxDistanceKm = 20;
  int _selectedSubTab = 0; // 0 = For you, 1 = Daily Picks
  int _deckGeneration = 0;
  bool _isDeckExhausted = false;

  bool get activeAndVerifiedOnly => _activeAndVerifiedOnly;
  int get maxDistanceKm => _maxDistanceKm;
  int get selectedSubTab => _selectedSubTab;
  int get deckGeneration => _deckGeneration;
  bool get isDeckExhausted => _isDeckExhausted;
  bool get canRewind => _history.isNotEmpty;

  int get passedCount =>
      _swipedDecisions.values.where((d) => d == SwipeDecision.pass).length;
  int get likedCount =>
      _swipedDecisions.values.where((d) => d != SwipeDecision.pass).length;
  int get matchedCount => _matchedProfileIds.length;
  bool isMatched(String profileId) => _matchedProfileIds.contains(profileId);

  void _restoreState() {
    final data = _preferences?.meetStateJson;
    if (data == null) return;

    final rawActive = data['activeAndVerifiedOnly'];
    if (rawActive is bool) {
      _activeAndVerifiedOnly = rawActive;
    }
    final rawDistance = data['maxDistanceKm'];
    if (rawDistance is num && distanceOptionsKm.contains(rawDistance.toInt())) {
      _maxDistanceKm = rawDistance.toInt();
    }

    final rawSwipes = data['swipedDecisions'];
    if (rawSwipes is Map) {
      for (final entry in rawSwipes.entries) {
        final key = entry.key;
        final val = entry.value;
        if (key is String && val is String) {
          final decision = SwipeDecision.values.where((d) => d.name == val);
          if (decision.isNotEmpty) {
            _swipedDecisions[key] = decision.first;
          }
        }
      }
    }

    final rawMatches = data['matchedProfileIds'];
    if (rawMatches is List) {
      _matchedProfileIds.addAll(rawMatches.whereType<String>());
    }

    // Keep restored swiped cards out of the fresh CardSwiper epoch.
    _excludedFromEpoch
      ..clear()
      ..addAll(_swipedDecisions.keys);
  }

  void _persistState() {
    final prefs = _preferences;
    if (prefs == null) return;
    final payload = <String, dynamic>{
      'activeAndVerifiedOnly': _activeAndVerifiedOnly,
      'maxDistanceKm': _maxDistanceKm,
      'swipedDecisions': _swipedDecisions.map(
        (key, value) => MapEntry(key, value.name),
      ),
      'matchedProfileIds': _matchedProfileIds.toList(growable: false),
    };
    unawaited(prefs.setMeetStateJson(payload));
  }

  void toggleActiveAndVerifiedOnly() {
    _activeAndVerifiedOnly = !_activeAndVerifiedOnly;
    _excludedFromEpoch
      ..clear()
      ..addAll(_swipedDecisions.keys);
    _isDeckExhausted = false;
    _deckGeneration++;
    _persistState();
    notifyListeners();
  }

  /// Cycles discovery radius cap: `10 km -> 20 km -> 50 km -> 10 km`.
  void cycleMaxDistanceKm() {
    final currentIndex = distanceOptionsKm.indexOf(_maxDistanceKm);
    final nextIndex =
        currentIndex < 0 ? 1 : (currentIndex + 1) % distanceOptionsKm.length;
    _maxDistanceKm = distanceOptionsKm[nextIndex];
    _excludedFromEpoch
      ..clear()
      ..addAll(_swipedDecisions.keys);
    _isDeckExhausted = false;
    _deckGeneration++;
    _persistState();
    notifyListeners();
  }

  void setSelectedSubTab(int index) {
    if (_selectedSubTab == index) return;
    _selectedSubTab = index;
    notifyListeners();
  }

  void resetDeck() {
    _swipedDecisions.clear();
    _history.clear();
    _matchedProfileIds.clear();
    _excludedFromEpoch.clear();
    _isDeckExhausted = false;
    _deckGeneration++;
    _persistState();
    notifyListeners();
  }

  void reviewPassedProfiles() {
    _swipedDecisions.removeWhere((_, decision) => decision == SwipeDecision.pass);
    _history.removeWhere((record) => record.decision == SwipeDecision.pass);
    _excludedFromEpoch
      ..clear()
      ..addAll(_swipedDecisions.keys);
    _isDeckExhausted = false;
    _deckGeneration++;
    _persistState();
    notifyListeners();
  }

  void markDeckExhausted() {
    if (_isDeckExhausted) return;
    _isDeckExhausted = true;
    notifyListeners();
  }

  SwipeRecord recordSwipe(UserProfile profile, SwipeDecision decision) {
    final wasMatch =
        decision == SwipeDecision.icebreaker ||
        (decision == SwipeDecision.like && profile.isActiveNow);
    final record = SwipeRecord(
      profileId: profile.id,
      decision: decision,
      wasMatch: wasMatch,
    );
    _swipedDecisions[profile.id] = decision;
    _history.add(record);
    if (wasMatch) {
      _matchedProfileIds.add(profile.id);
    }
    _persistState();
    notifyListeners();
    return record;
  }

  /// Records an icebreaker initiated outside the CardSwiper stack (e.g. from
  /// `Daily Picks`) and rebuilds the deck epoch so the card never reappears.
  SwipeRecord recordExternalIcebreaker(UserProfile profile) {
    final record = SwipeRecord(
      profileId: profile.id,
      decision: SwipeDecision.icebreaker,
      wasMatch: true,
    );
    _swipedDecisions[profile.id] = SwipeDecision.icebreaker;
    _matchedProfileIds.add(profile.id);
    _excludedFromEpoch
      ..clear()
      ..addAll(_swipedDecisions.keys);
    _isDeckExhausted = false;
    _deckGeneration++;
    _persistState();
    notifyListeners();
    return record;
  }

  SwipeRecord? rewindLastSwipe() {
    if (_history.isEmpty) return null;
    final record = _history.removeLast();
    _swipedDecisions.remove(record.profileId);
    if (record.wasMatch) {
      _matchedProfileIds.remove(record.profileId);
    }
    _isDeckExhausted = false;
    _persistState();
    notifyListeners();
    return record;
  }

  Future<void> reset() async {
    _activeAndVerifiedOnly = true;
    _maxDistanceKm = 20;
    _selectedSubTab = 0;
    _swipedDecisions.clear();
    _history.clear();
    _matchedProfileIds.clear();
    _excludedFromEpoch.clear();
    _isDeckExhausted = false;
    _deckGeneration++;
    notifyListeners();
    await _preferences?.clearMeetState();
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

  List<UserProfile> _eligibleRankedProfiles(Set<String> userInterests) {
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

    return filtered;
  }

  List<UserProfile> rankedProfiles(Set<String> userInterests) {
    final filtered = _eligibleRankedProfiles(userInterests);
    if (_selectedSubTab == 1 && filtered.length > 5) {
      return filtered.sublist(0, 5);
    }
    return filtered;
  }

  /// Stable queue for the current `CardSwiper` epoch so index/undo state stays in sync.
  List<UserProfile> deckQueue(Set<String> userInterests) {
    return _eligibleRankedProfiles(userInterests)
        .where((profile) => !_excludedFromEpoch.contains(profile.id))
        .toList(growable: false);
  }

  /// Remaining unswiped profiles in ranked order.
  List<UserProfile> deckProfiles(Set<String> userInterests) {
    return _eligibleRankedProfiles(userInterests)
        .where((profile) => !_swipedDecisions.containsKey(profile.id))
        .toList(growable: false);
  }

  /// Top 5 ranked profiles displayed in the `Daily Picks` grid.
  List<UserProfile> dailyPickProfiles(Set<String> userInterests) {
    final filtered = _eligibleRankedProfiles(userInterests);
    if (filtered.length > 5) {
      return filtered.sublist(0, 5);
    }
    return filtered;
  }

  int countActiveNearby() {
    return _allProfiles
        .where(
          (p) =>
              p.isActiveNow &&
              p.isFaceVerified &&
              p.distanceKm <= _maxDistanceKm,
        )
        .length;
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

  /// Top active nearby profiles for the live onboarding preview card.
  List<UserProfile> matchingActivePreview(
    Set<String> userInterests, {
    int limit = 4,
  }) {
    final activeNearby = _allProfiles
        .where(
          (p) =>
              p.isActiveNow &&
              p.isFaceVerified &&
              p.distanceKm <= _maxDistanceKm,
        )
        .toList();

    activeNearby.sort((a, b) {
      final sharedA = sharedInterestsFor(a, userInterests).length;
      final sharedB = sharedInterestsFor(b, userInterests).length;
      if (sharedB != sharedA) return sharedB.compareTo(sharedA);
      return a.distanceKm.compareTo(b.distanceKm);
    });

    if (activeNearby.length <= limit) return activeNearby;
    return activeNearby.sublist(0, limit);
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
