import 'ezanvakti_api.dart';

/// Result of resolving a device location to an Ezan Vakti place id.
class ResolvedLocation {
  final String id;
  final String label; // e.g. "Bolvadin, Afyonkarahisar"
  final String city; // province name as returned by the API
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

/// Turkish / ASCII normalisation used for every name comparison.
String normalizeName(String input) {
  const map = {
    'İ': 'I', 'ı': 'I', 'ğ': 'G', 'Ğ': 'G', 'ü': 'U', 'Ü': 'U',
    'ş': 'S', 'Ş': 'S', 'ö': 'O', 'Ö': 'O', 'ç': 'C', 'Ç': 'C',
    'â': 'A', 'Â': 'A', 'î': 'I', 'Î': 'I', 'û': 'U', 'Û': 'U',
  };
  final buf = StringBuffer();
  for (final ch in input.trim().split('')) {
    buf.write(map[ch] ?? ch);
  }
  var s = buf.toString().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), ' ');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  // Drop administrative words that geocoders append ("Afyonkarahisar Province").
  for (final suffix in const [' PROVINCE', ' DISTRICT', ' IL', ' ILCE', ' MERKEZ_ILCE']) {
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

/// Country code (ISO-3166 alpha-2) -> name used by the Ezan Vakti API.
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

/// Finds the best name match. Exact match wins; otherwise a single unambiguous
/// prefix match is accepted ("AFYON" -> "AFYONKARAHISAR").
Place? matchPlace(String rawQuery, Iterable<Place> items) {
  final q = normalizeName(rawQuery);
  if (q.isEmpty) return null;
  final list = items.toList();
  for (final p in list) {
    if (normalizeName(p.name) == q || normalizeName(p.nameEn) == q) return p;
  }
  if (q.length >= 4) {
    final pre = list.where((p) =>
        normalizeName(p.name).startsWith(q) ||
        (p.nameEn.isNotEmpty && normalizeName(p.nameEn).startsWith(q)));
    if (pre.length == 1) return pre.first;
  }
  return null;
}

/// Turkish-aware title case: "İZMİR" -> "İzmir", "AFYONKARAHISAR" -> "Afyonkarahisar".
String titleCase(String s) => s
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) {
      final lower = w.replaceAll('İ', 'i').toLowerCase();
      final first = lower[0] == 'i' ? 'İ' : (lower[0] == 'ı' ? 'I' : lower[0].toUpperCase());
      return first + lower.substring(1);
    })
    .join(' ');

/// Resolves a device location to an Ezan Vakti place id.
///
/// [province]  - geocoder administrativeArea (il), e.g. "Afyonkarahisar"
/// [districts] - geocoder subAdministrativeArea / locality (ilçe), e.g. "Bolvadin"
///
/// Turkey: il is matched first, then the ilçe inside it; if the ilçe is not
/// found the Merkez is used. If the il itself is not found, every province's
/// ilçe list is searched for the ilçe name.
class LocationResolver {
  final PlaceSource source;
  LocationResolver(this.source);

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
    final cleanDistricts = districts
        .where((d) => d.trim().isNotEmpty)
        .toList();

    // 1) Province (il) match
    Place? city = province == null ? null : matchPlace(province, cities);
    // 2) Maybe the "province" is really a district name, try the others
    if (city == null) {
      for (final d in cleanDistricts) {
        city = matchPlace(d, cities);
        if (city != null) break;
      }
    }

    if (city != null) {
      final dists = await _safeDistricts(city.id);
      if (dists.isEmpty) {
        // Province without ilçe list: the province id itself is the place id.
        return _result(city.id, city.name, city.name, country.name);
      }
      for (final d in cleanDistricts) {
        final m = matchPlace(d, dists);
        if (m != null) return _result(m.id, m.name, city.name, country.name);
      }
      final merkez = merkezOf(dists, city.name);
      return _result(merkez.id, merkez.name, city.name, country.name);
    }

    // 3) Province unknown: scan all provinces for the ilçe name (batched)
    if (cleanDistricts.isNotEmpty) {
      const batch = 5;
      for (var i = 0; i < cities.length; i += batch) {
        final chunk = cities.sublist(i, (i + batch).clamp(0, cities.length));
        final results = await Future.wait(chunk.map((c) async => (c, await _safeDistricts(c.id))));
        for (final d in cleanDistricts) {
          for (final (c, dists) in results) {
            final m = matchPlace(d, dists);
            if (m != null) return _result(m.id, m.name, c.name, country.name);
          }
        }
      }
    }

    throw LocationNotFound([province, ...districts].whereType<String>().join(', '));
  }

  /// The Merkez ilçe of a province. Diyanet names it either "MERKEZ" or after
  /// the province itself (e.g. AFYONKARAHISAR inside AFYONKARAHISAR). The times
  /// endpoint only accepts district ids, never province ids.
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

  ResolvedLocation _result(String id, String name, String province, String country) {
    final shown = titleCase(name);
    final prov = titleCase(province);
    final label = shown == prov ? shown : '$shown, $prov';
    return ResolvedLocation(id: id, label: label, city: prov, country: country);
  }

  Future<List<Place>> _safeDistricts(String cityId) async {
    try {
      return await source.districts(cityId);
    } catch (_) {
      return const [];
    }
  }
}
