import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/services/local_notification_service.dart';
import '../core/services/preferences_service.dart';
import '../core/theme/app_theme.dart';
import '../features/chat/providers/chat_provider.dart';
import '../features/meet/providers/meet_provider.dart';
import '../features/onboarding/providers/onboarding_provider.dart';
import 'app_router.dart';

/// Root widget wiring MultiProvider (Feature-First) + GoRouter + AppTheme.
class VmpRetentionApp extends StatefulWidget {
  const VmpRetentionApp({
    this.preferences,
    this.notificationService,
    super.key,
  });

  final PreferencesService? preferences;
  final LocalNotificationService? notificationService;

  @override
  State<VmpRetentionApp> createState() => _VmpRetentionAppState();
}

class _VmpRetentionAppState extends State<VmpRetentionApp> {
  late final OnboardingProvider _onboardingProvider;
  late final MeetProvider _meetProvider;
  late final ChatProvider _chatProvider;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _onboardingProvider = OnboardingProvider(preferences: widget.preferences);
    _meetProvider = MeetProvider(preferences: widget.preferences);
    _chatProvider = ChatProvider(
      preferences: widget.preferences,
      notificationService: widget.notificationService,
    );
    _appRouter = AppRouter(onboardingProvider: _onboardingProvider);

    _initNotifications();
  }

  Future<void> _initNotifications() async {
    final notifications =
        widget.notificationService ?? LocalNotificationService.instance;
    await notifications.initialize(onNotificationTap: _handleNotificationTap);

    if (!mounted) return;
    final launchThreadId = notifications.consumeInitialThreadId();
    if (launchThreadId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _handleNotificationTap(launchThreadId);
      });
    }
  }

  void _handleNotificationTap(String threadId) {
    if (_chatProvider.threadById(threadId) == null) {
      final profile = _meetProvider.findById(threadId);
      if (profile != null) {
        _chatProvider.openOrCreateThreadForProfile(
          profile,
          _onboardingProvider.selectedInterestIds,
        );
      }
    }
    _appRouter.openChatDeepLink(threadId);
  }

  @override
  void dispose() {
    _onboardingProvider.dispose();
    _meetProvider.dispose();
    _chatProvider.dispose();
    _appRouter.router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<OnboardingProvider>.value(
          value: _onboardingProvider,
        ),
        ChangeNotifierProvider<MeetProvider>.value(value: _meetProvider),
        ChangeNotifierProvider<ChatProvider>.value(value: _chatProvider),
      ],
      child: MaterialApp.router(
        title: 'VMP Demo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        routerConfig: _appRouter.router,
      ),
    );
  }
}
