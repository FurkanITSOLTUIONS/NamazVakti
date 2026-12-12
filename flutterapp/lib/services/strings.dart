/// Small TR/EN string table. Turkish is the default language.
String lang = 'tr';

const _s = <String, Map<String, String>>{
  'appName': {'tr': 'Namaz Vakti', 'en': 'Prayer Times'},
  'tabPrayer': {'tr': 'Vakitler', 'en': 'Prayer Times'},
  'tabQibla': {'tr': 'Kıble', 'en': 'Qibla'},
  'tabTasbih': {'tr': 'Tesbih', 'en': 'Tasbih'},
  'tabSettings': {'tr': 'Ayarlar', 'en': 'Settings'},
  'loading': {'tr': 'Vakitler yükleniyor…', 'en': 'Loading prayer times…'},
  'nextPrayer': {'tr': 'Sonraki Vakit', 'en': 'Next Prayer'},
  'remaining': {'tr': 'Kalan Süre', 'en': 'Time Remaining'},
  'daily': {'tr': 'Günlük', 'en': 'Daily'},
  'monthly': {'tr': 'Aylık', 'en': 'Monthly'},
  'date': {'tr': 'Tarih', 'en': 'Date'},
  'fajr': {'tr': 'İmsak', 'en': 'Fajr'},
  'sunrise': {'tr': 'Güneş', 'en': 'Sunrise'},
  'dhuhr': {'tr': 'Öğle', 'en': 'Dhuhr'},
  'asr': {'tr': 'İkindi', 'en': 'Asr'},
  'maghrib': {'tr': 'Akşam', 'en': 'Maghrib'},
  'isha': {'tr': 'Yatsı', 'en': 'Isha'},
  'gettingLocation': {'tr': 'Konum alınıyor…', 'en': 'Getting location…'},
  'locationDenied': {
    'tr': 'Konum izni verilmedi. Ayarlardan konumu elle seçebilirsiniz.',
    'en': 'Location permission denied. You can pick a location in Settings.'
  },
  'locationNotFound': {
    'tr': 'Konum bulunamadı. Lütfen konumu elle seçin.',
    'en': 'Location not found. Please pick it manually.'
  },
  'error': {'tr': 'Vakitler alınamadı', 'en': 'Could not load prayer times'},
  'retry': {'tr': 'Tekrar dene', 'en': 'Retry'},
  'refresh': {'tr': 'Konumu yenile', 'en': 'Refresh location'},
  'changeLocation': {'tr': 'Konumu değiştir', 'en': 'Change location'},
  'useGps': {'tr': 'Cihaz konumunu kullan', 'en': 'Use device location'},
  'pickCountry': {'tr': 'Ülke seçin', 'en': 'Select country'},
  'pickCity': {'tr': 'İl seçin', 'en': 'Select province'},
  'pickDistrict': {'tr': 'İlçe seçin', 'en': 'Select district'},
  'search': {'tr': 'Ara', 'en': 'Search'},
  'qibla': {'tr': 'Kıble Yönü', 'en': 'Qibla Direction'},
  'aligned': {'tr': '✓ Kıble ile hizalı', 'en': '✓ Aligned with Qibla'},
  'rotate': {
    'tr': 'Cihazı kıble göstergesi kuzeyle hizalanana kadar çevirin',
    'en': 'Rotate until the indicator aligns with north'
  },
  'calibrating': {'tr': 'Pusula kalibre ediliyor…', 'en': 'Calibrating compass…'},
  'noCompass': {'tr': 'Bu cihazda pusula sensörü yok.', 'en': 'No compass sensor on this device.'},
  'tasbihTitle': {'tr': 'Dijital Tesbih', 'en': 'Digital Tasbih'},
  'tapToCount': {'tr': 'Saymak için dokunun', 'en': 'Tap to count'},
  'target': {'tr': 'Hedef', 'en': 'Target'},
  'cycles': {'tr': 'Tur', 'en': 'Cycles'},
  'reset': {'tr': 'Sıfırla', 'en': 'Reset'},
  'resetQ': {'tr': 'Sayaç sıfırlansın mı?', 'en': 'Reset the counter?'},
  'cancel': {'tr': 'Vazgeç', 'en': 'Cancel'},
  'yes': {'tr': 'Evet', 'en': 'Yes'},
  'setTarget': {'tr': 'Hedef belirle', 'en': 'Set target'},
  'settings': {'tr': 'Ayarlar', 'en': 'Settings'},
  'language': {'tr': 'Dil', 'en': 'Language'},
  'darkMode': {'tr': 'Karanlık tema', 'en': 'Dark mode'},
  'notifications': {'tr': 'Vakit bildirimleri', 'en': 'Prayer notifications'},
  'notificationsDesc': {
    'tr': 'Her vakitte bildirim al',
    'en': 'Get a notification at each prayer time'
  },
  'location': {'tr': 'Konum', 'en': 'Location'},
  'islamicCalendar': {'tr': 'Hicri Takvim', 'en': 'Islamic Calendar'},
  'importantDates': {'tr': 'Önemli Günler', 'en': 'Important Dates'},
  'today': {'tr': 'Bugün', 'en': 'Today'},
  'about': {'tr': 'Hakkında', 'en': 'About'},
  'shareApp': {'tr': 'Uygulamayı paylaş', 'en': 'Share app'},
  'shareText': {
    'tr': 'Namaz Vakti uygulaması: Android APK dosyasını buradan indirebilirsiniz.',
    'en': 'Namaz Vakti (Prayer Times) app. Download the Android APK here.'
  },
  'notifOff': {'tr': 'Bildirimler kapalı', 'en': 'Notifications are off'},
  'bildirimSes': {'tr': 'Ezan sesi yalnızca Android\'de çalışır', 'en': 'Adhan sound: Android only'},
};

String t(String key) {
  final m = _s[key];
  if (m == null) return key;
  return m[lang] ?? m['en'] ?? key;
}

const prayerKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

const hijriMonthsTr = [
  'Muharrem', 'Safer', 'Rebiü\'l-evvel', 'Rebiü\'l-ahir', 'Cemaziyelevvel', 'Cemaziyelahir',
  'Recep', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce',
];
const hijriMonthsEn = [
  'Muharram', 'Safar', 'Rabi al-awwal', 'Rabi al-thani', 'Jumada al-awwal', 'Jumada al-thani',
  'Rajab', 'Sha\'ban', 'Ramadan', 'Shawwal', 'Dhu al-Qi\'dah', 'Dhu al-Hijjah',
];

String hijriMonthName(int m) {
  if (m < 1 || m > 12) return '';
  return lang == 'tr' ? hijriMonthsTr[m - 1] : hijriMonthsEn[m - 1];
}

const islamicEvents = [
  (1, 1, {'tr': 'Hicri Yılbaşı', 'en': 'Islamic New Year'}),
  (1, 10, {'tr': 'Aşure Günü', 'en': 'Ashura'}),
  (3, 12, {'tr': 'Mevlid Kandili', 'en': 'Mawlid al-Nabi'}),
  (7, 27, {'tr': 'Miraç Kandili', 'en': 'Isra and Mi\'raj'}),
  (8, 15, {'tr': 'Berat Kandili', 'en': 'Laylat al-Bara\'at'}),
  (9, 1, {'tr': 'Ramazan Başlangıcı', 'en': 'Ramadan Start'}),
  (9, 27, {'tr': 'Kadir Gecesi', 'en': 'Laylat al-Qadr'}),
  (10, 1, {'tr': 'Ramazan Bayramı', 'en': 'Eid al-Fitr'}),
  (12, 9, {'tr': 'Arefe Günü', 'en': 'Day of Arafah'}),
  (12, 10, {'tr': 'Kurban Bayramı', 'en': 'Eid al-Adha'}),
];
