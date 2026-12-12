import 'package:shared_preferences/shared_preferences.dart';

class SavedLocation {
  final bool useGps;
  final String? locationId;
  final String? label;
  final String? city;
  final String? country;
  const SavedLocation({
    this.useGps = true,
    this.locationId,
    this.label,
    this.city,
    this.country,
  });
}

/// Single place for all persisted settings. Stored on the device only.
class AppStore {
  AppStore._(this._p);
  final SharedPreferences _p;

  static Future<AppStore> open() async => AppStore._(await SharedPreferences.getInstance());

  String get lang => _p.getString('lang') ?? 'tr';
  Future<void> setLang(String v) => _p.setString('lang', v);

  bool get darkMode => _p.getBool('dark') ?? false;
  Future<void> setDarkMode(bool v) => _p.setBool('dark', v);

  bool get notifications => _p.getBool('notif') ?? true;
  Future<void> setNotifications(bool v) => _p.setBool('notif', v);

  int get tasbihCount => _p.getInt('tasbih_count') ?? 0;
  int get tasbihTarget => _p.getInt('tasbih_target') ?? 33;
  Future<void> setTasbih(int count, int target) async {
    await _p.setInt('tasbih_count', count);
    await _p.setInt('tasbih_target', target);
  }

  SavedLocation get location => SavedLocation(
        useGps: _p.getBool('use_gps') ?? true,
        locationId: _p.getString('loc_id'),
        label: _p.getString('loc_label'),
        city: _p.getString('loc_city'),
        country: _p.getString('loc_country'),
      );

  Future<void> saveLocation(SavedLocation l) async {
    await _p.setBool('use_gps', l.useGps);
    await _setOrRemove('loc_id', l.locationId);
    await _setOrRemove('loc_label', l.label);
    await _setOrRemove('loc_city', l.city);
    await _setOrRemove('loc_country', l.country);
  }

  Future<void> _setOrRemove(String key, String? v) async {
    if (v == null || v.isEmpty) {
      await _p.remove(key);
    } else {
      await _p.setString(key, v);
    }
  }
}
