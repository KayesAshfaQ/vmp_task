import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/chat/screens/unified_chat_screen.dart';
import '../features/chat/screens/unified_inbox_screen.dart';
import '../features/meet/screens/meet_feed_screen.dart';
import '../features/onboarding/providers/onboarding_provider.dart';
import '../features/onboarding/screens/interest_onboarding_screen.dart';
import 'main_shell_screen.dart';

/// Centralized `go_router` configuration supporting shell tabs,
/// pushable `/edit-interests`, and direct deep-linking from notifications.
class AppRouter {
  AppRouter({required OnboardingProvider onboardingProvider}) {
    router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation:
          onboardingProvider.isCompleted ? '/meet' : '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          name: 'onboarding',
          builder: (context, state) => const InterestOnboardingScreen(),
        ),
        GoRoute(
          path: '/edit-interests',
          name: 'edit_interests',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) =>
              const InterestOnboardingScreen(isEditMode: true),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainShellScreen(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/meet',
                  name: 'meet',
                  builder: (context, state) => const MeetFeedScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/chats',
                  name: 'chats',
                  builder: (context, state) => const UnifiedInboxScreen(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/chat/:threadId',
          name: 'chat_thread',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) {
            final threadId = state.pathParameters['threadId'] ?? 'vmp_support';
            final initialDraft =
                state.extra is String ? state.extra as String : null;
            return UnifiedChatScreen(
              threadId: threadId,
              initialDraft: initialDraft,
            );
          },
        ),
      ],
    );
  }

  final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');
  late final GoRouter router;

  /// Deep-link straight into a conversation when a real Android notification
  /// is tapped, ensuring Back always returns cleanly to the Chats inbox.
  void openChatDeepLink(String threadId) {
    router.go('/chats');
    router.push('/chat/$threadId');
  }
}
