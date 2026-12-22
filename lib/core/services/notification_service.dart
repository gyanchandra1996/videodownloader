import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static const String channelId = 'mediaflow_downloads';
  static const String channelName = 'Downloads';
  static const String channelDescription =
      'Download progress and completion notifications for MediaFlow';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    try {
      await _plugin.initialize(settings);
      if (Platform.isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.low,
            showBadge: false,
          ),
        );
      }
      _initialized = true;
    } catch (_) {
      // Gracefully ignore in non-Android test environments.
    }
  }

  Future<void> requestPermission() async {
    if (!Platform.isAndroid) return;
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  int _idFromTask(String taskId) => taskId.hashCode & 0x7FFFFFFF;

  Future<void> showProgress({
    required String taskId,
    required String title,
    required int progressPercent,
    String? body,
    bool enabled = true,
  }) async {
    if (!enabled || !_initialized) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        onlyAlertOnce: true,
        showProgress: true,
        maxProgress: 100,
        progress: progressPercent.clamp(0, 100),
      ),
    );
    try {
      await _plugin.show(
        _idFromTask(taskId),
        title,
        body ?? 'Downloading $progressPercent%',
        details,
      );
    } catch (_) {}
  }

  Future<void> showCompleted({
    required String taskId,
    required String title,
    bool enabled = true,
  }) async {
    if (!enabled || !_initialized) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        ongoing: false,
      ),
    );
    try {
      await _plugin.show(
        _idFromTask(taskId),
        'Download complete',
        title,
        details,
      );
    } catch (_) {}
  }

  Future<void> showFailed({
    required String taskId,
    required String title,
    String? reason,
    bool enabled = true,
  }) async {
    if (!enabled || !_initialized) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        ongoing: false,
      ),
    );
    try {
      await _plugin.show(
        _idFromTask(taskId),
        'Download failed: $title',
        reason ?? 'Tap to retry inside MediaFlow',
        details,
      );
    } catch (_) {}
  }

  Future<void> cancel(String taskId) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(_idFromTask(taskId));
    } catch (_) {}
  }
}
