import 'package:namaz_vakti/data/ezanvakti_api.dart';

class ResolvedLocation {
  final String id;
  final String label;
  final String city;
  final String country;
  const ResolvedLocation({
    required this.id,
    required this.label,
    required this.city,
    required this.country,
  });
}

class LocationNotFound implements Exception {
  final String query;
  LocationNotFound(this.query);
  @override
  String toString() => 'Location not found: $query';
}

String normalizeName(String input) {
  const map = {
    'İ': 'I',
    'ı': 'I',
    'ğ': 'G',
    'Ğ': 'G',
    'ü': 'U',
    'Ü': 'U',
    'ş': 'S',
    'Ş': 'S',
    'ö': 'O',
    'Ö': 'O',
    'ç': 'C',
    'Ç': 'C',
    'â': 'A',
    'Â': 'A',
    'î': 'I',
    'Î': 'I',
    'û': 'U',
    'Û': 'U',
  };
  final buf = StringBuffer();
  for (final ch in input.trim().split('')) {
    buf.write(map[ch] ?? ch);
  }
  String s = buf.toString().toUpperCase().replaceAll(
    RegExp(r'[^A-Z0-9 ]'),
    ' ',
  );
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  for (final suffix in const [
    ' PROVINCE',
    ' DISTRICT',
    ' IL',
    ' ILCE',
    ' MERKEZ_ILCE',
  ]) {
    if (s.endsWith(suffix)) s = s.substring(0, s.length - suffix.length).trim();
  }
  const aliases = {
    'BRUSSELS': 'BRUXELLES',
    'ANTWERP': 'ANTWERPEN',
    'GHENT': 'GENT',
    'COLOGNE': 'KOLN',
    'MUNICH': 'MUNIH',
    'VIENNA': 'VIYANA',
    'ATHENS': 'ATINA',
    'MECCA': 'MEKKE',
    'MEDINA': 'MEDINE',
  };
  return aliases[s] ?? s;
}

const countryCodeToApiName = {
  'TR': 'TURKIYE',
  'BE': 'BELCIKA',
  'DE': 'ALMANYA',
  'NL': 'HOLLANDA',
  'FR': 'FRANSA',
  'GB': 'INGILTERE',
  'US': 'ABD',
  'AT': 'AVUSTURYA',
};

Place? matchPlace(String rawQuery, Iterable<Place> items) {
  final q = normalizeName(rawQuery);
  if (q.isEmpty) return null;
  final list = items.toList();
  for (final p in list) {
    if (normalizeName(p.name) == q || normalizeName(p.nameEn) == q) return p;
  }
  if (q.length >= 4) {
    final pre = list.where(
      (p) =>
          normalizeName(p.name).startsWith(q) ||
          (p.nameEn.isNotEmpty && normalizeName(p.nameEn).startsWith(q)),
    );
    if (pre.length == 1) return pre.first;
  }
  return null;
}

String titleCase(String s) => s
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) {
      final lower = w.replaceAll('İ', 'i').toLowerCase();
      final first = lower[0] == 'i'
          ? 'İ'
          : (lower[0] == 'ı' ? 'I' : lower[0].toUpperCase());
      return first + lower.substring(1);
    })
    .join(' ');

String placeDisplayName(Place p, String language) {
  final String raw = language == 'tr'
      ? p.name
      : (p.nameEn.isNotEmpty ? p.nameEn : p.name);
  return titleCase(raw);
}

class LocationResolver {
  final PlaceSource source;
  final String language;
  LocationResolver(this.source, {this.language = 'tr'});

  Future<ResolvedLocation> resolve({
    required String countryCode,
    required String? province,
    required List<String> districts,
  }) async {
    final apiCountryName = countryCodeToApiName[countryCode.toUpperCase()];
    final countries = await source.countries();
    final country = countries.firstWhere(
      (c) =>
          (apiCountryName != null && normalizeName(c.name) == apiCountryName) ||
          normalizeName(c.nameEn) == normalizeName(countryCode),
      orElse: () => throw LocationNotFound('country $countryCode'),
    );
    final cities = await source.cities(country.id);
    final cleanDistricts = districts.where((d) => d.trim().isNotEmpty).toList();

    Place? city = province == null ? null : matchPlace(province, cities);
    if (city == null) {
      for (final d in cleanDistricts) {
        city = matchPlace(d, cities);
        if (city != null) break;
      }
    }

    if (city != null) {
      final dists = await _safeDistricts(city.id);
      if (dists.isEmpty) {
        return _result(city, city, country);
      }
      for (final d in cleanDistricts) {
        final m = matchPlace(d, dists);
        if (m != null) return _result(m, city, country);
      }
      final merkez = merkezOf(dists, city.name);
      return _result(merkez, city, country);
    }

    if (cleanDistricts.isNotEmpty) {
      const batch = 5;
      for (int i = 0; i < cities.length; i += batch) {
        final chunk = cities.sublist(i, (i + batch).clamp(0, cities.length));
        final results = await Future.wait(
          chunk.map((c) async => (c, await _safeDistricts(c.id))),
        );
        for (final d in cleanDistricts) {
          for (final (c, dists) in results) {
            final m = matchPlace(d, dists);
            if (m != null) return _result(m, c, country);
          }
        }
      }
    }

    throw LocationNotFound(
      [province, ...districts].whereType<String>().join(', '),
    );
  }

  static Place merkezOf(List<Place> districts, String provinceName) {
    final p = normalizeName(provinceName);
    for (final d in districts) {
      if (normalizeName(d.name) == p) return d;
    }
    for (final d in districts) {
      if (normalizeName(d.name) == 'MERKEZ') return d;
    }
    return districts.first;
  }

  ResolvedLocation _result(Place district, Place city, Place country) {
    final String shown = placeDisplayName(district, language);
    final String prov = placeDisplayName(city, language);
    final String label = shown == prov ? shown : '$shown, $prov';
    return ResolvedLocation(
      id: district.id,
      label: label,
      city: prov,
      country: placeDisplayName(country, language),
    );
  }

  Future<List<Place>> _safeDistricts(String cityId) async {
    try {
      return await source.districts(cityId);
    } catch (_) {
      return const [];
    }
  }
}
