import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vmp_retention_demo/app/app.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Full 4-screen swipe -> match -> chat -> inbox smoke test', (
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

    // Screen 1: What are you into?
    expect(find.textContaining('What are you into?'), findsOneWidget);
    expect(find.text('Skip for now'), findsOneWidget);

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
    await tester.tap(find.byKey(const ValueKey('match_send_icebreaker_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Screen 4: Unified Chat + Just-in-Time Alert Card
    expect(find.text('Nadia Rahman'), findsOneWidget);
    expect(find.byKey(const ValueKey('jit_enable_alerts_btn')), findsOneWidget);

    // Wait out the simulated 1.4s reply timer cleanly
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    // Return to Meet, Like next card (Tasfia), tap Keep Swiping
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('swipe_like_btn')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text("It's a Match!"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('match_keep_swiping_btn')));
    await tester.pumpAndSettle();

    // Switch to Screen 3: Chats (verify New Matches rail + Messages list)
    await tester.tap(find.byKey(const ValueKey('nav_chats')));
    await tester.pumpAndSettle();

    expect(find.text('New Matches'), findsOneWidget);
    expect(find.byKey(const ValueKey('new_match_tasfia')), findsOneWidget);
    expect(find.byKey(const ValueKey('thread_nadia')), findsOneWidget);
    expect(find.byKey(const ValueKey('thread_vmp_support')), findsOneWidget);

    // Open VMP Support in the exact same unified chat UI
    await tester.tap(find.byKey(const ValueKey('thread_vmp_support')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('VMP Support & Match chats share one component'),
      findsOneWidget,
    );

    // Return to Meet, check Daily Picks 2-column grid, then Reset Demo
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav_meet')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daily Picks'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('daily_pick_nadia')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('reset_demo_btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('What are you into?'), findsOneWidget);
  });
}
