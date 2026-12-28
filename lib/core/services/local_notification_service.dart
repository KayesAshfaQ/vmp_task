import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

import '../theme/app_colors.dart';

/// Result returned when requesting Android notification permission.
enum NotificationPermissionResult {
  granted,
  denied,
  permanentlyDenied,
}

/// Real Android local notification + Just-in-Time permission service.
///
/// Uses `flutter_local_notifications` v23 (named-parameter API) and
/// `permission_handler` v13. All platform calls are guarded so widget tests
/// and non-Android targets stay completely safe.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  static const String channelId = 'vmp_reply_alerts';
  static const String channelName = 'Match Replies & Daily Picks';
  static const String channelDescription =
      'Only real replies from matches and your Daily Picks — zero promo spam';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  void Function(String threadId)? _onNotificationTap;
  String? _initialThreadId;

  String? consumeInitialThreadId() {
    final value = _initialThreadId;
    _initialThreadId = null;
    return value;
  }

  Future<void> initialize({
    required void Function(String threadId) onNotificationTap,
  }) async {
    _onNotificationTap = onNotificationTap;
    if (_initialized || kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const settings = InitializationSettings(android: androidSettings);

      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            _onNotificationTap?.call(payload);
          }
        },
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        final payload = launchDetails?.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          _initialThreadId = payload;
        }
      }

      const androidChannel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(androidChannel);

      _initialized = true;
    } on PlatformException {
      // Safe no-op in headless/test environments.
    } on MissingPluginException {
      // Safe no-op when plugin channels aren't registered.
    } on Error {
      // Safe no-op when platform interface is uninitialized in widget tests.
    }
  }

  Future<NotificationPermissionResult> checkPermissionStatus() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return NotificationPermissionResult.granted;
    }
    try {
      final status = await Permission.notification.status;
      if (status.isGranted || status.isProvisional) {
        return NotificationPermissionResult.granted;
      }
      if (status.isPermanentlyDenied) {
        return NotificationPermissionResult.permanentlyDenied;
      }
      return NotificationPermissionResult.denied;
    } on PlatformException {
      return NotificationPermissionResult.denied;
    } on MissingPluginException {
      return NotificationPermissionResult.denied;
    } on Error {
      return NotificationPermissionResult.denied;
    }
  }

  Future<NotificationPermissionResult> requestPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return NotificationPermissionResult.granted;
    }
    try {
      final status = await Permission.notification.request();
      if (status.isGranted || status.isProvisional) {
        return NotificationPermissionResult.granted;
      }
      if (status.isPermanentlyDenied) {
        return NotificationPermissionResult.permanentlyDenied;
      }
      return NotificationPermissionResult.denied;
    } on PlatformException {
      return NotificationPermissionResult.denied;
    } on MissingPluginException {
      return NotificationPermissionResult.denied;
    } on Error {
      return NotificationPermissionResult.denied;
    }
  }

  Future<bool> openSystemSettings() async {
    try {
      return await openAppSettings();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> showMatchReplyNotification({
    required int id,
    required String threadId,
    required String senderName,
    required List<String> sharedInterests,
    required String messageBody,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    final sharedLabel = sharedInterests.isEmpty
        ? ''
        : ' (${sharedInterests.take(2).join(' & ')})';

    final notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        ticker: 'VMP Reply',
        styleInformation: BigTextStyleInformation(messageBody),
        color: AppColors.brandPink,
      ),
    );

    try {
      await _plugin.show(
        id: id,
        title: '$senderName$sharedLabel replied',
        body: messageBody,
        notificationDetails: notificationDetails,
        payload: threadId,
      );
    } on PlatformException {
      // Safe no-op if notification channel is blocked or unavailable.
    } on MissingPluginException {
      // Safe no-op in tests.
    } on Error {
      // Safe no-op when platform interface is uninitialized in widget tests.
    }
  }
}
