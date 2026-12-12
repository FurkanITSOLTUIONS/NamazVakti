import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/data/ezanvakti_api.dart';
import 'package:namaz_vakti/data/location_resolver.dart';

/// Fake of the Ezan Vakti hierarchy (country -> il -> ilçe).
class FakeSource implements PlaceSource {
  final Map<String, List<Place>> cityMap = {
    'T1': [
      Place(id: '503', name: 'AFYONKARAHISAR', nameEn: 'AFYONKARAHISAR'),
      Place(id: '34', name: 'İSTANBUL', nameEn: 'ISTANBUL'),
      Place(id: '35', name: 'İZMİR', nameEn: 'IZMIR'),
    ],
  };
  final Map<String, List<Place>> distMap = {
    '503': [
      Place(id: '9001', name: 'MERKEZ', nameEn: 'MERKEZ'),
      Place(id: '9002', name: 'BOLVADIN', nameEn: 'BOLVADIN'),
      Place(id: '9003', name: 'DINAR', nameEn: 'DINAR'),
    ],
    '34': [Place(id: '7001', name: 'MERKEZ', nameEn: 'MERKEZ')],
    '35': [
      Place(id: '8001', name: 'MERKEZ', nameEn: 'MERKEZ'),
      Place(id: '8002', name: 'BERGAMA', nameEn: 'BERGAMA'),
    ],
  };

  @override
  Future<List<Place>> countries() async => [
    const Place(id: 'T1', name: 'TURKIYE', nameEn: 'TURKEY'),
  ];

  @override
  Future<List<Place>> cities(String countryId) async =>
      cityMap[countryId] ?? [];

  @override
  Future<List<Place>> districts(String cityId) async => distMap[cityId] ?? [];

  @override
  Future<List<DayTimes>> times(String placeId) async => [];
}

void main() {
  late LocationResolver r;
  setUp(() => r = LocationResolver(FakeSource()));

  test(
    'Bolvadin (ilçe) inside Afyonkarahisar is picked, not Afyon/merkez',
    () async {
      final loc = await r.resolve(
        countryCode: 'TR',
        province: 'Afyonkarahisar',
        districts: ['Bolvadin'],
      );
      expect(loc.id, '9002');
      expect(loc.label, 'Bolvadin, Afyonkarahisar');
    },
  );

  test(
    'Province name "Afyon" (short) still resolves to Afyonkarahisar',
    () async {
      final loc = await r.resolve(
        countryCode: 'TR',
        province: 'Afyon',
        districts: ['Bolvadin'],
      );
      expect(loc.id, '9002');
    },
  );

  test('Unknown ilçe falls back to Merkez of the province', () async {
    final loc = await r.resolve(
      countryCode: 'TR',
      province: 'Afyonkarahisar',
      districts: ['Some Village'],
    );
    expect(loc.id, '9001');
    expect(loc.label, 'Merkez, Afyonkarahisar');
  });

  test(
    'Province missing: ilçe name is searched across all provinces',
    () async {
      final loc = await r.resolve(
        countryCode: 'TR',
        province: null,
        districts: ['Bergama'],
      );
      expect(loc.id, '8002');
      expect(loc.label, 'Bergama, İzmir');
    },
  );

  test('Merkez named after the province (real Diyanet data) is used', () async {
    final src = FakeSource()
      ..distMap['503'] = [
        Place(id: '9167', name: 'AFYONKARAHİSAR', nameEn: 'AFYONKARAHİSAR'),
        Place(id: '9170', name: 'BOLVADİN', nameEn: 'BOLVADİN'),
      ];
    final loc = await LocationResolver(src).resolve(
      countryCode: 'TR',
      province: 'Afyonkarahisar',
      districts: ['Hocalar'],
    );
    expect(loc.id, '9167');
    expect(loc.label, 'Afyonkarahisar');
  });

  test('Turkish characters are normalised (İzmir / ISTANBUL)', () async {
    expect(normalizeName('İzmir'), 'IZMIR');
    expect(normalizeName('Şanlıurfa'), 'SANLIURFA');
    final loc = await r.resolve(
      countryCode: 'TR',
      province: 'İstanbul',
      districts: [],
    );
    expect(loc.id, '7001');
    expect(titleCase('İZMİR'), 'İzmir');
    expect(titleCase('AFYONKARAHISAR'), 'Afyonkarahisar');
  });

  test('Unknown country throws LocationNotFound', () async {
    expect(
      () => r.resolve(countryCode: 'XX', province: 'Nowhere', districts: []),
      throwsA(isA<LocationNotFound>()),
    );
  });
}
