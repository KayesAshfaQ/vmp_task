import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vmp_retention_demo/core/services/preferences_service.dart';
import 'package:vmp_retention_demo/features/meet/providers/meet_provider.dart';

void main() {
  group('MeetProvider ranking & filtering', () {
    test('ranks profiles by shared interest count descending', () {
      final meet = MeetProvider();
      final results = meet.rankedProfiles({'tech', 'cricket', 'gaming'});

      expect(results, isNotEmpty);
      expect(results.first.id, 'farhan'); // shares tech, cricket, gaming (3)
      final sharedWithTop = meet.sharedInterestsFor(
        results.first,
        {'tech', 'cricket', 'gaming'},
      );
      expect(sharedWithTop.length, 3);
    });

    test('filters out inactive users when activeAndVerifiedOnly is true', () {
      final meet = MeetProvider();
      final activeOnly = meet.rankedProfiles({'photography'});
      expect(activeOnly.every((p) => p.isActiveNow && p.isFaceVerified), isTrue);
      expect(activeOnly.any((p) => p.id == 'samira'), isFalse);

      meet.toggleActiveAndVerifiedOnly();
      final allNearby = meet.rankedProfiles({'photography'});
      expect(allNearby.any((p) => p.id == 'samira'), isTrue);
    });

    test('enforces local distance cap (<= 20 km)', () {
      final meet = MeetProvider();
      final results = meet.rankedProfiles({'travel', 'coffee'});
      expect(results.every((p) => p.distanceKm <= 20), isTrue);
    });

    test('generates tailored shared-interest icebreaker instead of generic hey', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final icebreaker = meet.primaryIcebreakerFor(nadia, {'coffee'});
      expect(icebreaker.toLowerCase(), isNot('hey'));
      expect(icebreaker, contains('Uttara'));
      expect(icebreaker.toLowerCase(), contains('coffee'));
    });

    test('Daily Picks sub-tab caps results at 5 profiles', () {
      final meet = MeetProvider();
      meet.toggleActiveAndVerifiedOnly(); // 6 total profiles
      meet.setSelectedSubTab(1);
      final picks = meet.rankedProfiles({'travel'});
      expect(picks.length, lessThanOrEqualTo(5));
    });

    test('deckProfiles excludes passed and liked profiles', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final tasfia = meet.findById('tasfia')!;

      final initial = meet.deckProfiles({'coffee', 'travel'});
      expect(initial.any((p) => p.id == 'nadia'), isTrue);
      expect(initial.any((p) => p.id == 'tasfia'), isTrue);

      meet.recordSwipe(nadia, SwipeDecision.pass);
      meet.recordSwipe(tasfia, SwipeDecision.like);

      final remaining = meet.deckProfiles({'coffee', 'travel'});
      expect(remaining.any((p) => p.id == 'nadia'), isFalse);
      expect(remaining.any((p) => p.id == 'tasfia'), isFalse);
      expect(meet.passedCount, 1);
      expect(meet.likedCount, 1);
    });

    test('recordSwipe matches active profiles on like and icebreaker only', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!; // active
      final samira = meet.findById('samira')!; // inactive

      final activeLike = meet.recordSwipe(nadia, SwipeDecision.like);
      expect(activeLike.wasMatch, isTrue);
      expect(meet.isMatched('nadia'), isTrue);

      final inactiveLike = meet.recordSwipe(samira, SwipeDecision.like);
      expect(inactiveLike.wasMatch, isFalse);
      expect(meet.isMatched('samira'), isFalse);

      final inactiveIcebreaker = meet.recordSwipe(
        samira,
        SwipeDecision.icebreaker,
      );
      expect(inactiveIcebreaker.wasMatch, isTrue);
      expect(meet.isMatched('samira'), isTrue);
    });

    test('rewindLastSwipe restores the previous profile and clears match flag', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      meet.recordSwipe(nadia, SwipeDecision.like);
      expect(meet.isMatched('nadia'), isTrue);
      expect(meet.canRewind, isTrue);

      final undone = meet.rewindLastSwipe();
      expect(undone, isNotNull);
      expect(undone!.profileId, 'nadia');
      expect(undone.wasMatch, isTrue);
      expect(meet.isMatched('nadia'), isFalse);
      expect(meet.canRewind, isFalse);
      expect(meet.deckProfiles({'coffee', 'travel'}).first.id, 'nadia');
    });

    test('reviewPassedProfiles restores only passed cards while keeping matches out', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final tasfia = meet.findById('tasfia')!;
      meet.recordSwipe(nadia, SwipeDecision.like);
      meet.recordSwipe(tasfia, SwipeDecision.pass);

      final prevGen = meet.deckGeneration;
      meet.reviewPassedProfiles();

      expect(meet.deckGeneration, prevGen + 1);
      expect(meet.isMatched('nadia'), isTrue);
      expect(meet.passedCount, 0);
      final queueIds = meet.deckQueue({'coffee', 'travel'}).map((p) => p.id);
      expect(queueIds.contains('nadia'), isFalse);
      expect(queueIds.contains('tasfia'), isTrue);
    });

    test('resetDeck clears all swipe state and bumps deck generation', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      meet.recordSwipe(nadia, SwipeDecision.like);
      meet.markDeckExhausted();
      final prevGen = meet.deckGeneration;

      meet.resetDeck();

      expect(meet.deckGeneration, prevGen + 1);
      expect(meet.isDeckExhausted, isFalse);
      expect(meet.canRewind, isFalse);
      expect(meet.matchedCount, 0);
      expect(meet.passedCount, 0);
      expect(meet.deckProfiles({'coffee', 'travel'}).any((p) => p.id == 'nadia'), isTrue);
    });

    test('recordExternalIcebreaker excludes profile from deck epoch and matches', () {
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final prevGen = meet.deckGeneration;

      final record = meet.recordExternalIcebreaker(nadia);
      expect(record.wasMatch, isTrue);
      expect(meet.isMatched('nadia'), isTrue);
      expect(meet.deckGeneration, prevGen + 1);
      expect(meet.deckQueue({'coffee'}).any((p) => p.id == 'nadia'), isFalse);
    });

    test('cycleMaxDistanceKm rotates through 10 -> 20 -> 50 -> 10 km', () {
      final meet = MeetProvider();
      expect(meet.maxDistanceKm, 20);

      meet.cycleMaxDistanceKm();
      expect(meet.maxDistanceKm, 50);

      meet.cycleMaxDistanceKm();
      expect(meet.maxDistanceKm, 10);

      meet.cycleMaxDistanceKm();
      expect(meet.maxDistanceKm, 20);
    });

    test('persists swipes, matches, and filters in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.create();

      final first = MeetProvider(preferences: prefs);
      final nadia = first.findById('nadia')!;
      final farhan = first.findById('farhan')!;
      first.recordSwipe(nadia, SwipeDecision.like);
      first.recordSwipe(farhan, SwipeDecision.pass);
      first.cycleMaxDistanceKm(); // 20 -> 50
      first.toggleActiveAndVerifiedOnly(); // true -> false
      await Future<void>.delayed(Duration.zero);

      final restored = MeetProvider(preferences: prefs);
      expect(restored.maxDistanceKm, 50);
      expect(restored.activeAndVerifiedOnly, isFalse);
      expect(restored.isMatched('nadia'), isTrue);
      expect(restored.passedCount, 1);
      expect(restored.deckQueue({'coffee'}).any((p) => p.id == 'nadia'), isFalse);
      expect(restored.deckQueue({'coffee'}).any((p) => p.id == 'farhan'), isFalse);

      await restored.reset();
      final afterReset = MeetProvider(preferences: prefs);
      expect(afterReset.matchedCount, 0);
      expect(afterReset.passedCount, 0);
      expect(afterReset.maxDistanceKm, 20);
      expect(afterReset.activeAndVerifiedOnly, isTrue);

      first.dispose();
      restored.dispose();
      afterReset.dispose();
    });
  });
}
