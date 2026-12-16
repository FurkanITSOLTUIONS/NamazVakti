import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'package:namaz_vakti/core/app_store.dart';
import 'package:namaz_vakti/data/ezanvakti_api.dart';
import 'package:namaz_vakti/data/location_resolver.dart';
import 'package:namaz_vakti/data/notifications.dart';

class LoadedPrayers {
  final ResolvedLocation location;
  final List<DayTimes> days;
  final DayTimes? today;
  final bool fromGps;
  const LoadedPrayers({
    required this.location,
    required this.days,
    required this.today,
    required this.fromGps,
  });
}

class PrayerService {
  PrayerService(this.store);
  final AppStore store;
  final EzanVaktiApi api = EzanVaktiApi();
  late final LocationResolver resolver = LocationResolver(
    api,
    language: store.lang,
  );

  Future<LoadedPrayers> load() async {
    final saved = store.location;
    ResolvedLocation? loc;
    bool fromGps = false;

    if (saved.useGps) {
      try {
        loc = await _resolveFromGps();
        fromGps = true;
        await store.saveLocation(
          SavedLocation(
            useGps: true,
            locationId: loc.id,
            label: loc.label,
            city: loc.city,
            country: loc.country,
          ),
        );
      } catch (e) {
        debugPrint('GPS location failed: $e');
      }
    }

    loc ??= (saved.locationId != null && saved.locationId!.isNotEmpty)
        ? ResolvedLocation(
            id: saved.locationId!,
            label: saved.label ?? 'Istanbul',
            city: saved.city ?? '',
            country: saved.country ?? '',
          )
        : await _fallbackIstanbul();

    final days = await api.times(loc.id);
    final today = _pickToday(days);
    return LoadedPrayers(
      location: loc,
      days: days,
      today: today,
      fromGps: fromGps,
    );
  }

  Future<void> useManual(ResolvedLocation loc) => store.saveLocation(
    SavedLocation(
      useGps: false,
      locationId: loc.id,
      label: loc.label,
      city: loc.city,
      country: loc.country,
    ),
  );

  Future<void> rescheduleNotifications() async {
    if (!store.notifications) {
      await PrayerNotifier.cancelAll();
      return;
    }
    final data = await load();
    await PrayerNotifier.scheduleDays(
      data.days,
      vibration: store.vibration,
      useAdhan: (k) => store.adhanFor(k) != 'default',
    );
  }

  Future<ResolvedLocation> _fallbackIstanbul() async {
    final cities = await api.countries();
    final tr = cities.firstWhere((c) => normalizeName(c.name) == 'TURKIYE');
    final list = await api.cities(tr.id);
    final ist = list.firstWhere((c) => normalizeName(c.name) == 'ISTANBUL');
    final d = await api.districts(ist.id);
    final Place merkez = LocationResolver.merkezOf(d, ist.name);
    final String istName = placeDisplayName(ist, store.lang);
    final String merkezName = placeDisplayName(merkez, store.lang);
    final String label = merkezName == istName
        ? istName
        : '$merkezName, $istName';
    return ResolvedLocation(
      id: merkez.id,
      label: label,
      city: istName,
      country: placeDisplayName(tr, store.lang),
    );
  }

  Future<ResolvedLocation> _resolveFromGps() async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      throw LocationNotFound('permission');
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationNotFound('service disabled');
    }

    Position pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) rethrow;
      pos = last;
    }

    final marks = await Geocoding(locale: const Locale('tr', 'TR'))
        .placemarkFromCoordinates(pos.latitude, pos.longitude);
    if (marks.isEmpty) throw LocationNotFound('no placemark');
    final m = marks.first;
    final country = (m.isoCountryCode ?? '').isNotEmpty
        ? m.isoCountryCode!
        : 'TR';

    final districts = <String>[
      if ((m.subAdministrativeArea ?? '').isNotEmpty) m.subAdministrativeArea!,
      if ((m.locality ?? '').isNotEmpty) m.locality!,
    ];
    debugPrint(
      'Geocoded: admin=${m.administrativeArea} sub=${m.subAdministrativeArea} '
      'locality=${m.locality} cc=$country',
    );

    return resolver.resolve(
      countryCode: country,
      province: m.administrativeArea,
      districts: districts,
    );
  }

  DayTimes? _pickToday(List<DayTimes> days) {
    if (days.isEmpty) return null;
    final now = DateTime.now();
    final key = _ddmmyyyy(now);
    for (final d in days) {
      if (d.miladi == key) return d;
    }
    return days.first;
  }

  static String _ddmmyyyy(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
