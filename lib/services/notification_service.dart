import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/action_item.dart';

abstract class NotificationService {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> scheduleForTask(ActionItem item);
  Future<void> cancelForTask(String id);
  Future<void> syncAll(List<ActionItem> items, {required bool enabled});
  Future<void> sendImmediateTest({
    String title = 'VoiceDrop Reminder Active',
    String body = 'Your voice-captured reminders will alert right on time.',
  });
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'voicedrop_reminders';
  static const _channelName = 'VoiceDrop Reminders';
  static const _channelDescription =
      'Scheduled alerts for tasks captured via VoiceDrop.';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('launch_logo');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open VoiceDrop',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidPlugin?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? true;
    }
    return true;
  }

  NotificationDetails _details() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
      ),
    );
  }

  int _notificationIdFor(String taskId) => taskId.hashCode & 0x7fffffff;

  @override
  Future<void> scheduleForTask(ActionItem item) async {
    await initialize();
    final id = _notificationIdFor(item.id);
    if (item.isDone || item.scheduledAt == null) {
      await _plugin.cancel(id);
      return;
    }

    final target = item.scheduledAt!;
    if (!target.isAfter(DateTime.now())) {
      await _plugin.cancel(id);
      return;
    }

    final tzTime = tz.TZDateTime.from(target, tz.local);
    await _plugin.zonedSchedule(
      id,
      item.title,
      item.dueLabel != null ? 'Due ${item.dueLabel}' : 'VoiceDrop reminder',
      tzTime,
      _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  @override
  Future<void> cancelForTask(String id) async {
    await initialize();
    await _plugin.cancel(_notificationIdFor(id));
  }

  @override
  Future<void> syncAll(List<ActionItem> items, {required bool enabled}) async {
    await initialize();
    if (!enabled) {
      await _plugin.cancelAll();
      return;
    }
    for (final item in items) {
      await scheduleForTask(item);
    }
  }

  @override
  Future<void> sendImmediateTest({
    String title = 'VoiceDrop Reminder Active',
    String body = 'Your voice-captured reminders will alert right on time.',
  }) async {
    await requestPermission();
    await _plugin.show(
      999001,
      title,
      body,
      _details(),
    );
  }
}
