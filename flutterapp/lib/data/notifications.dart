import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:namaz_vakti/data/ezanvakti_api.dart';
import 'package:namaz_vakti/core/strings.dart';

class PrayerNotifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _channelDefault = 'prayer_times';
  static const _maxDays = 7;
  static const _soundByPrayer = {
    'fajr': 'nasip_sabah',
    'dhuhr': 'nasip_ogle',
    'asr': 'nasip_ikindi',
    'maghrib': 'nasip_aksam',
    'isha': 'nasip_yatsi',
  };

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
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: false, sound: true);
  }

  static Future<void> cancelAll() => _plugin.cancelAll();

  static NotificationDetails _details({
    required bool vibration,
    String? prayerKey,
  }) {
    final soundName = prayerKey == null ? null : _soundByPrayer[prayerKey];
    return NotificationDetails(
      android: AndroidNotificationDetails(
        prayerKey == null ? _channelDefault : 'prayer_$prayerKey',
        prayerKey == null ? 'Prayer Times' : 'Prayer Adhan',
        channelDescription: 'Prayer time alerts',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: vibration,
        sound: soundName == null
            ? null
            : RawResourceAndroidNotificationSound(soundName),
      ),
      iOS: DarwinNotificationDetails(
        presentSound: true,
        presentAlert: true,
        sound: soundName == null ? null : '$soundName.caf',
      ),
    );
  }

  static Future<void> scheduleDays(
    List<DayTimes> days, {
    bool vibration = true,
    bool Function(String prayer)? useAdhan,
  }) async {
    await cancelAll();
    final now = tz.TZDateTime.now(tz.local);
    int id = 1000;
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
            prayerKey: (useAdhan?.call(key) ?? false) ? key : null,
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  static Future<void> showTest(
    String title,
    String body, {
    bool vibration = true,
    String? prayerKey,
  }) {
    return _plugin.show(
      id: 999,
      title: title,
      body: body,
      notificationDetails: _details(vibration: vibration, prayerKey: prayerKey),
    );
  }
}
