import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'ezanvakti_api.dart';
import 'strings.dart';

/// Schedules one notification per prayer for the next days in the times list.
/// iOS allows max 64 pending local notifications, so we keep it bounded.
class PrayerNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _channelDefault = 'prayer_times';
  static const _channelAdhan = 'prayer_times_adhan';
  static const _maxDays = 7;

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('timezone init failed: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  static Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: false, sound: true);
  }

  static Future<void> cancelAll() => _plugin.cancelAll();

  static NotificationDetails _details({
    required bool vibration,
    bool adhan = false,
  }) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          adhan ? _channelAdhan : _channelDefault,
          adhan ? 'Prayer Adhan' : 'Prayer Times',
          channelDescription: 'Prayer time alerts',
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: vibration,
          sound: adhan ? const RawResourceAndroidNotificationSound('adhan') : null,
        ),
        iOS: const DarwinNotificationDetails(presentSound: true, presentAlert: true),
      );

  static Future<void> scheduleDays(
    List<DayTimes> days, {
    bool vibration = true,
    bool Function(String prayer)? useAdhan,
  }) async {
    await cancelAll();
    final now = tz.TZDateTime.now(tz.local);
    var id = 1000;
    for (final d in days.take(_maxDays)) {
      final parts = d.miladi.split('.');
      if (parts.length != 3) continue;
      final day = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final year = int.parse(parts[2]);
      final prayers = [
        ('fajr', d.imsak),
        ('dhuhr', d.ogle),
        ('asr', d.ikindi),
        ('maghrib', d.aksam),
        ('isha', d.yatsi),
      ];
      for (final (key, time) in prayers) {
        final hm = time.split(':');
        if (hm.length < 2) continue;
        final at = tz.TZDateTime(
          tz.local,
          year,
          month,
          day,
          int.parse(hm[0]),
          int.parse(hm[1]),
        );
        id++;
        if (!at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: id,
          title: t(key),
          body: '${t(key)} · $time',
          scheduledDate: at,
          notificationDetails: _details(
            vibration: vibration,
            adhan: useAdhan?.call(key) ?? false,
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  /// Fires an immediate notification (used by the "Test Notification" row).
  static Future<void> showTest(
    String title,
    String body, {
    bool vibration = true,
    bool adhan = false,
  }) {
    return _plugin.show(
      id: 999,
      title: title,
      body: body,
      notificationDetails: _details(vibration: vibration, adhan: adhan),
    );
  }
}
