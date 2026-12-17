import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../config/app_config.dart';
import '../core/dates.dart' show timeLabel;
import '../data/models.dart';

/// Morning and night "nudges": two daily local notifications.
class Nudges {
  Nudges._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _morningId = 1, _nightId = 2;

  static Future<void> init() async {
    if (_ready || kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      try {
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Never ask at launch; we ask when the person turns nudges on.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('notifications init failed: $e');
    }
  }

  /// Shows the system permission prompt. Returns true when allowed.
  static Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      if (Platform.isIOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, sound: true, badge: false) ??
            false;
      }
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    } catch (e) {
      debugPrint('notification permission failed: $e');
      return false;
    }
  }

  /// Re-schedules both nudges from [s]. Safe to call often.
  static Future<void> schedule(Settings s) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _morningId);
      await _plugin.cancel(id: _nightId);
      if (s.morning) {
        await _daily(
          _morningId,
          s.morningMinutes,
          'Good morning ☀️',
          'What will you get done today? Open $appName to plan it.',
        );
      }
      if (s.night) {
        await _daily(
          _nightId,
          s.nightMinutes,
          'Evening check-in 🌙',
          'Tick off what you finished and park the rest for tomorrow.',
        );
      }
    } catch (e) {
      debugPrint('notification schedule failed: $e');
    }
  }

  static Future<void> _daily(
    int id,
    int minutes,
    String title,
    String body,
  ) async {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: at,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'nudges',
          'Nudges',
          channelDescription: 'Morning and night reminders',
          importance: Importance.defaultImportance,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static const _taskBase = 1000;
  static const _taskMax = 60; // iOS keeps at most 64 pending notifications.

  /// One reminder per dated to-do with a bell, on its due day at the
  /// morning nudge time. Safe to call often; replaces earlier ones.
  static Future<void> syncTasks(List<Task> tasks, Settings s) async {
    await init();
    if (!_ready) return;
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final p in pending) {
        if (p.id >= _taskBase) await _plugin.cancel(id: p.id);
      }
      final now = tz.TZDateTime.now(tz.local);
      // A task with a time is reminded at that time; others at the
      // morning nudge time on their day.
      tz.TZDateTime when(Task t) {
        final d = t.due!;
        final m = t.minutes ?? s.morningMinutes;
        return tz.TZDateTime(tz.local, d.year, d.month, d.day, m ~/ 60, m % 60);
      }

      final due =
          tasks.where((t) => t.bell && t.due != null && !t.isDone).toList()
            ..sort((a, b) => when(a).compareTo(when(b)));
      var n = 0;
      for (final t in due) {
        final at = when(t);
        if (!at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: _taskBase + n,
          title: t.minutes == null ? 'Today' : timeLabel(t.minutes!),
          body: t.title,
          scheduledDate: at,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'todos',
              'To-do reminders',
              channelDescription: 'Reminders for dated to-dos',
              importance: Importance.defaultImportance,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        if (++n >= _taskMax) break;
      }
    } catch (e) {
      debugPrint('task reminders failed: $e');
    }
  }

  static Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
