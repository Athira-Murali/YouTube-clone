import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _pluginAvailable = true;

  Future<void> initialize() async {
    if (_initialized || !_pluginAvailable) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );
    try {
      await _plugin.initialize(settings: settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      _initialized = true;
    } on MissingPluginException catch (error) {
      _pluginAvailable = false;
      debugPrint(
        'Local notifications plugin unavailable in this runtime: $error',
      );
    }
  }

  Future<void> showDownloadCompleted({
    required String title,
    required String body,
  }) async {
    await initialize();
    if (!_initialized) return;

    const android = AndroidNotificationDetails(
      'downloads_completed_channel',
      'Download Completed',
      channelDescription: 'Notifications for completed downloads',
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwin = DarwinNotificationDetails();
    const details = NotificationDetails(android: android, iOS: darwin);

    try {
      await _plugin.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } on MissingPluginException catch (error) {
      _pluginAvailable = false;
      debugPrint(
        'Local notifications plugin became unavailable at show-time: $error',
      );
    }
  }
}
