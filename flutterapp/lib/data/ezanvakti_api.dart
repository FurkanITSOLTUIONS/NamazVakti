import 'dart:convert';

import 'package:http/http.dart' as http;

class Place {
  final String id;
  final String name;
  final String nameEn;
  const Place({required this.id, required this.name, required this.nameEn});
}

class DayTimes {
  final String imsak, gunes, ogle, ikindi, aksam, yatsi;
  final String miladi;
  final String hicri;
  const DayTimes({
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
    required this.miladi,
    required this.hicri,
  });

  factory DayTimes.fromJson(Map<String, dynamic> j) => DayTimes(
    imsak: '${j['Imsak']}',
    gunes: '${j['Gunes']}',
    ogle: '${j['Ogle']}',
    ikindi: '${j['Ikindi']}',
    aksam: '${j['Aksam']}',
    yatsi: '${j['Yatsi']}',
    miladi: '${j['MiladiTarihKisa']}',
    hicri: '${j['HicriTarihKisa'] ?? ''}',
  );
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

abstract class PlaceSource {
  Future<List<Place>> countries();
  Future<List<Place>> cities(String countryId);
  Future<List<Place>> districts(String cityId);
  Future<List<DayTimes>> times(String placeId);
}

class EzanVaktiApi implements PlaceSource {
  static const _base = 'https://ezanvakti.emushaf.net';
  static const _headers = {
    'User-Agent': 'NamazVakti/1.0',
    'Accept': 'application/json',
  };
  final http.Client _client;
  EzanVaktiApi([http.Client? client]) : _client = client ?? http.Client();

  Future<List<Map<String, dynamic>>> _getList(String path) async {
    const maxAttempts = 4;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final res = await _client
          .get(Uri.parse('$_base/$path'), headers: _headers)
          .timeout(const Duration(seconds: 30));
      final retryable = res.statusCode == 429 || res.statusCode >= 500;
      if (retryable && attempt < maxAttempts - 1) {
        await Future.delayed(Duration(milliseconds: 600 * (attempt + 1)));
        continue;
      }
      if (res.statusCode != 200) {
        throw ApiException('HTTP ${res.statusCode} ($path)');
      }
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return (body as List).cast<Map<String, dynamic>>();
    }
    throw ApiException('Request failed ($path)');
  }

  @override
  Future<List<Place>> countries() async => (await _getList('ulkeler'))
      .map(
        (m) => Place(
          id: '${m['UlkeID']}',
          name: '${m['UlkeAdi']}',
          nameEn: '${m['UlkeAdiEn']}',
        ),
      )
      .toList();

  @override
  Future<List<Place>> cities(String countryId) async =>
      (await _getList('sehirler/$countryId'))
          .map(
            (m) => Place(
              id: '${m['SehirID']}',
              name: '${m['SehirAdi']}',
              nameEn: '${m['SehirAdiEn']}',
            ),
          )
          .toList();

  @override
  Future<List<Place>> districts(String cityId) async =>
      (await _getList('ilceler/$cityId'))
          .map(
            (m) => Place(
              id: '${m['IlceID']}',
              name: '${m['IlceAdi']}',
              nameEn: '${m['IlceAdiEn']}',
            ),
          )
          .toList();

  @override
  Future<List<DayTimes>> times(String placeId) async =>
      (await _getList('vakitler/$placeId')).map(DayTimes.fromJson).toList();
}
