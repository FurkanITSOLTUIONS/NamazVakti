import 'dart:convert';

import 'package:home_widget/home_widget.dart';

/// Bridges prayer data to the iOS WidgetKit extension through the shared
/// App Group container. Failures are swallowed (e.g. unsigned sideloads where
/// the App Group entitlement is unavailable).
class WidgetBridge {
  static const _appGroupId = 'group.com.furkan.namazVakti';
  static const _kind = 'NamazVaktiWidget';

  static Future<void> update({
    required String location,
    required String hijri,
    required List<Map<String, dynamic>> times,
  }) async {
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
      await HomeWidget.saveWidgetData<String>('loc', location);
      await HomeWidget.saveWidgetData<String>('hijri', hijri);
      await HomeWidget.saveWidgetData<String>('times', jsonEncode(times));
      await HomeWidget.saveWidgetData<int>(
        'updated',
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      await HomeWidget.updateWidget(iOSName: _kind);
    } catch (_) {
      // Widget data is best-effort only.
    }
  }
}
