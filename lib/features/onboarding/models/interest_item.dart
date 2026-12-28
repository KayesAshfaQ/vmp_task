import 'package:material_ui/material_ui.dart';

/// Immutable model representing an onboarding interest chip.
class InterestItem {
  const InterestItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.icebreakerTemplate,
  });

  final String id;
  final String label;
  final IconData icon;

  /// Template supporting `{area}` placeholder for tailored 1-tap icebreakers.
  final String icebreakerTemplate;
}

/// Curated 12-item interest catalog tailored for local Bangladesh users.
abstract final class InterestCatalog {
  static const List<InterestItem> items = [
    InterestItem(
      id: 'travel',
      label: 'Travel',
      icon: Icons.flight_takeoff_rounded,
      icebreakerTemplate:
          'Fellow travel fan! Sylhet, Sajek, or Cox\'s Bazar for a weekend trip?',
    ),
    InterestItem(
      id: 'coffee',
      label: 'Coffee',
      icon: Icons.coffee_rounded,
      icebreakerTemplate:
          'Always hunting good coffee around {area} — what\'s your go-to spot?',
    ),
    InterestItem(
      id: 'tech',
      label: 'Tech',
      icon: Icons.memory_rounded,
      icebreakerTemplate:
          'Hey! Nice to see another tech enthusiast nearby — what are you building or geeked out on lately?',
    ),
    InterestItem(
      id: 'cricket',
      label: 'Cricket',
      icon: Icons.sports_cricket_rounded,
      icebreakerTemplate:
          'Serious question: Test cricket or T20 thrillers? Fellow fan here!',
    ),
    InterestItem(
      id: 'music',
      label: 'Music',
      icon: Icons.headphones_rounded,
      icebreakerTemplate:
          'What song has been on repeat for you this week?',
    ),
    InterestItem(
      id: 'photography',
      label: 'Photography',
      icon: Icons.camera_alt_rounded,
      icebreakerTemplate:
          'Love that you\'re into photography! Any favorite golden-hour spot near {area}?',
    ),
    InterestItem(
      id: 'gaming',
      label: 'Gaming',
      icon: Icons.sports_esports_rounded,
      icebreakerTemplate:
          'What game are you grinding right now — mobile, PC, or console?',
    ),
    InterestItem(
      id: 'movies',
      label: 'Movies',
      icon: Icons.movie_rounded,
      icebreakerTemplate:
          'Watched anything genuinely great recently? Need a weekend watchlist!',
    ),
    InterestItem(
      id: 'fitness',
      label: 'Fitness',
      icon: Icons.fitness_center_rounded,
      icebreakerTemplate:
          'Respect the fitness vibe! Morning workout or evening session person?',
    ),
    InterestItem(
      id: 'foodie',
      label: 'Foodie',
      icon: Icons.restaurant_rounded,
      icebreakerTemplate:
          'Foodie alert! Best underrated place to eat around {area}?',
    ),
    InterestItem(
      id: 'reading',
      label: 'Reading',
      icon: Icons.menu_book_rounded,
      icebreakerTemplate:
          'Always looking for my next read — any book you couldn\'t put down recently?',
    ),
    InterestItem(
      id: 'adda',
      label: 'Tea & Adda',
      icon: Icons.local_cafe_rounded,
      icebreakerTemplate:
          'Evening tong cha and good adda around {area} — yes or definitely yes?',
    ),
  ];

  static InterestItem? findById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static String labelFor(String id) => findById(id)?.label ?? id;
}
