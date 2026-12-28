import 'package:material_ui/material_ui.dart';

/// Local mock user profile displayed in the personalized Meet feed.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.area,
    required this.distanceKm,
    required this.isActiveNow,
    required this.lastActiveLabel,
    required this.isFaceVerified,
    required this.bio,
    required this.promptQuestion,
    required this.promptAnswer,
    required this.interests,
    required this.simulatedReplies,
    required this.fallbackReply,
    required this.accentColors,
    this.avatarAsset,
  });

  final String id;
  final String name;
  final int age;
  final String area;
  final int distanceKm;
  final String? avatarAsset;
  final List<Color> accentColors;
  final bool isActiveNow;
  final String lastActiveLabel;
  final bool isFaceVerified;
  final String bio;
  final String promptQuestion;
  final String promptAnswer;
  final List<String> interests;

  /// Contextual simulated reply keyed by interest ID.
  final Map<String, String> simulatedReplies;
  final String fallbackReply;

  String get firstName => name.split(' ').first;
}
