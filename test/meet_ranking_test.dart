import 'package:flutter_test/flutter_test.dart';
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
  });
}
