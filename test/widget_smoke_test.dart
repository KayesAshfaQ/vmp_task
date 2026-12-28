import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vmp_retention_demo/app/app.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Full 4-screen onboarding -> meet -> chat -> inbox smoke test', (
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

    // Screen 2: Meet · For you
    expect(find.text('Meet'), findsWidgets);
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Daily Picks'), findsOneWidget);

    // Send 1-tap icebreaker on Nadia Rahman (shares travel & coffee)
    await tester.tap(find.byKey(const ValueKey('icebreaker_nadia')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Screen 4: Unified Chat + Just-in-Time Alert Card
    expect(find.text('Nadia Rahman'), findsOneWidget);
    expect(find.byKey(const ValueKey('jit_enable_alerts_btn')), findsOneWidget);

    // Wait out the simulated 1.4s reply timer cleanly
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    // Navigate back to Meet via AppBar back, then switch to Screen 3: Chats
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav_chats')));
    await tester.pumpAndSettle();

    // Screen 3: Clean Unified Chats Inbox
    expect(find.text('VMP Support'), findsOneWidget);
    expect(find.text('Nadia Rahman'), findsOneWidget);

    // Open VMP Support in the exact same unified chat UI
    await tester.tap(find.byKey(const ValueKey('thread_vmp_support')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('VMP Support & Match chats share one component'),
      findsOneWidget,
    );

    // Return to Meet and test Reset Demo back to Screen 1
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav_meet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reset_demo_btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('What are you into?'), findsOneWidget);
  });
}
