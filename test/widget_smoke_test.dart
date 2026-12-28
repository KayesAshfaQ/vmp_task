import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vmp_retention_demo/app/app.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Full 4-screen swipe -> match -> chat -> inbox -> empty deck smoke test', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const VmpRetentionApp());
    await tester.pumpAndSettle();

    // Screen 1: What are you into? (Live Match Preview + 12 chips)
    expect(find.textContaining('What are you into?'), findsOneWidget);
    expect(find.text('Skip for now'), findsOneWidget);
    expect(find.text('LIVE NEARBY PREVIEW'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('travel')));
    await tester.tap(find.byKey(const ValueKey('coffee')));
    await tester.tap(find.byKey(const ValueKey('tech')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Active People Nearby'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding_continue_btn')));
    await tester.pumpAndSettle();

    // Screen 2: Meet · For you (Tinder-style Swipe Deck)
    expect(find.text('Meet'), findsWidgets);
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Daily Picks'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile_nadia')), findsOneWidget);

    // Edit (3) pushes /edit-interests and Back returns cleanly to Meet
    final editChip = find.text('Edit (3)');
    await tester.drag(
      find.byKey(const ValueKey('distance_filter_chip')),
      const Offset(-220, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(editChip);
    await tester.pumpAndSettle();
    expect(find.text('Edit your vibe'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile_nadia')), findsOneWidget);

    // Pass top card (Nadia), then Rewind to restore Nadia
    await tester.tap(find.byKey(const ValueKey('swipe_pass_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile_tasfia')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('swipe_rewind_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile_nadia')), findsOneWidget);

    // Like Nadia -> "It's a Match!" overlay -> Send Icebreaker & Chat
    await tester.tap(find.byKey(const ValueKey('swipe_like_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text("It's a Match!"), findsOneWidget);
    expect(
      find.byKey(const ValueKey('match_shuffle_icebreaker_btn')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('match_send_icebreaker_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Screen 4: Unified Chat + Just-in-Time Alert Card + timestamp
    expect(find.text('Nadia Rahman'), findsOneWidget);
    expect(find.byKey(const ValueKey('jit_enable_alerts_btn')), findsOneWidget);
    expect(find.textContaining(RegExp(r'\b(AM|PM)\b')), findsWidgets);

    // Wait out the simulated 1.4s reply timer cleanly
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    // After receiving reply, copy switches to "next reply"
    expect(find.textContaining("next reply"), findsOneWidget);

    // Return to Meet, Like next card (Tasfia), tap Keep Swiping
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('swipe_like_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text("It's a Match!"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('match_keep_swiping_btn')));
    await tester.pumpAndSettle();

    // Switch to Screen 3: Chats (verify New Matches rail + Messages list + timestamps)
    await tester.tap(find.byKey(const ValueKey('nav_chats')));
    await tester.pumpAndSettle();

    expect(find.text('New Matches'), findsOneWidget);
    expect(find.byKey(const ValueKey('new_match_tasfia')), findsOneWidget);
    expect(find.byKey(const ValueKey('thread_nadia')), findsOneWidget);
    expect(find.byKey(const ValueKey('thread_vmp_support')), findsOneWidget);
    expect(find.text('Just now'), findsWidgets);

    // Open unmessaged match (Tasfia): shows intro card & hides premature JIT prompt
    await tester.tap(find.byKey(const ValueKey('new_match_tasfia')));
    await tester.pumpAndSettle();
    expect(find.text('You matched with Tasfia'), findsOneWidget);
    expect(find.byKey(const ValueKey('jit_enable_alerts_btn')), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open VMP Support in the exact same unified chat UI
    await tester.tap(find.byKey(const ValueKey('thread_vmp_support')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('VMP Support & Match chats share one component'),
      findsOneWidget,
    );

    // Return to Meet, exhaust remaining cards -> EmptyDeckView must render visibly
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav_meet')));
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('swipe_pass_btn')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
    }

    final emptyDeckText = find.text("You've seen everyone nearby");
    expect(emptyDeckText, findsOneWidget);
    expect(find.text('Daily 5 Vibe Picks'), findsOneWidget);
    expect(tester.getSize(emptyDeckText).height, greaterThan(10));
    expect(
      tester.getSize(find.byKey(const ValueKey('empty_deck_primary_btn'))).height,
      greaterThan(40),
    );

    // Check Daily Picks featured hero + 2x2 grid
    await tester.tap(find.text('Daily Picks'));
    await tester.pumpAndSettle();
    expect(find.text('Top Vibe Pick Today'), findsOneWidget);
    expect(find.byKey(const ValueKey('daily_pick_nadia')), findsOneWidget);

    // Reset Demo confirmation dialog
    await tester.tap(find.byKey(const ValueKey('reset_demo_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Reset Demo?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('confirm_reset_demo_btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('What are you into?'), findsOneWidget);
  });
}
