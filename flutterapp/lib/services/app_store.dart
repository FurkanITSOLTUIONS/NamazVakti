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

  static Future<AppStore> open() async =>
      AppStore._(await SharedPreferences.getInstance());

  String get lang => _p.getString('lang') ?? 'tr';
  Future<void> setLang(String v) => _p.setString('lang', v);

  bool get darkMode => _p.getBool('dark') ?? false;
  Future<void> setDarkMode(bool v) => _p.setBool('dark', v);

  bool get notifications => _p.getBool('notif') ?? true;
  Future<void> setNotifications(bool v) => _p.setBool('notif', v);

  bool get vibration => _p.getBool('vibration') ?? true;
  Future<void> setVibration(bool v) => _p.setBool('vibration', v);

  bool get use24h => _p.getBool('use_24h') ?? true;
  Future<void> setUse24h(bool v) => _p.setBool('use_24h', v);

  /// Formats an "HH:mm" string according to the 12/24h preference.
  String formatHm(String hhmm, {bool? force24}) {
    final p = hhmm.split(':');
    if (p.length < 2) return hhmm;
    final h = int.tryParse(p[0]);
    final m = p[1];
    if (h == null) return hhmm;
    final is24 = force24 ?? use24h;
    if (is24) return '${h.toString().padLeft(2, '0')}:$m';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:$m ${h < 12 ? 'AM' : 'PM'}';
  }

  double get uiScale => _p.getDouble('ui_scale') ?? 1.0;
  Future<void> setUiScale(double v) =>
      _p.setDouble('ui_scale', v.clamp(0.8, 1.3));

  String get apiSource => _p.getString('api_source') ?? 'diyanet';
  Future<void> setApiSource(String v) => _p.setString('api_source', v);

  int get calculationMethod => _p.getInt('calc_method') ?? 13;
  Future<void> setCalculationMethod(int v) => _p.setInt('calc_method', v);

  String adhanFor(String prayer) =>
      _p.getString('adhan_$prayer') ?? 'default';
  Future<void> setAdhanFor(String prayer, String value) =>
      _p.setString('adhan_$prayer', value);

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
