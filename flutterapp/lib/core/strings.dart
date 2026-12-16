import 'package:namaz_vakti/core/localizations.dart';

String lang = 'tr';

const appLanguages = [
  ('tr', 'Türkçe'),
  ('en', 'English'),
  ('ar', 'العربية'),
  ('de', 'Deutsch'),
  ('fr', 'Français'),
  ('nl', 'Nederlands'),
];

const _s = <String, Map<String, String>>{
  'appName': {'tr': 'Namaz Vakitleri', 'en': 'Prayer Times'},
  'prayerTimesTitle': {'tr': 'Namaz Vakitleri', 'en': 'Prayer Times'},
  'tabPrayer': {'tr': 'Vakitler', 'en': 'Prayer Times'},
  'tabQibla': {'tr': 'Kıble', 'en': 'Qibla'},
  'tabTasbih': {'tr': 'Tesbih', 'en': 'Tasbih'},
  'tabSettings': {'tr': 'Ayarlar', 'en': 'Settings'},
  'loading': {'tr': 'Yükleniyor…', 'en': 'Loading…'},
  'loadingPrayerTimes': {
    'tr': 'Namaz vakitleri yükleniyor…',
    'en': 'Loading prayer times…',
  },
  'dailyWisdom': {'tr': 'Günün Özlü Sözü', 'en': 'Daily Wisdom'},
  'ramadanKareem': {'tr': 'Hayırlı Ramazanlar', 'en': 'Ramadan Kareem'},
  'nextPrayer': {'tr': 'Sonraki Namaz', 'en': 'Next Prayer'},
  'remaining': {'tr': 'Kalan Süre', 'en': 'Time Remaining'},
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
    'en': 'Location permission denied. You can pick a location in Settings.',
  },
  'locationNotFound': {
    'tr': 'Konum bulunamadı. Lütfen konumu elle seçin.',
    'en': 'Location not found. Please pick it manually.',
  },
  'error': {'tr': 'Vakitler alınamadı', 'en': 'Could not load prayer times'},
  'retry': {'tr': 'Tekrar Dene', 'en': 'Retry'},
  'refresh': {'tr': 'Konumu Yenile', 'en': 'Refresh Location'},
  'changeLocation': {'tr': 'Konumu Değiştir', 'en': 'Change Location'},
  'useGps': {'tr': 'Cihaz Konumunu Kullan', 'en': 'Use Device Location'},
  'pickCountry': {'tr': 'Ülke seçin', 'en': 'Select country'},
  'pickCity': {'tr': 'İl seçin', 'en': 'Select province'},
  'pickDistrict': {'tr': 'İlçe seçin', 'en': 'Select district'},
  'search': {'tr': 'Ara', 'en': 'Search'},
  'qiblaDirection': {'tr': 'Kıble Yönü', 'en': 'Qibla Direction'},
  'qibla': {'tr': 'Kıble Yönü', 'en': 'Qibla Direction'},
  'currentDirection': {'tr': 'Mevcut Yön', 'en': 'Current Direction'},
  'aligned': {'tr': '✓ Kıble ile Hizalı', 'en': '✓ Aligned with Qibla'},
  'perfectAlignment': {'tr': 'Mükemmel Hizalama', 'en': 'Perfect Alignment'},
  'rotate': {
    'tr': 'Gösterge Kuzey ile hizalanana kadar cihazınızı döndürün',
    'en': 'Rotate your device until the indicator aligns with North',
  },
  'calibrating': {
    'tr': 'Pusula kalibre ediliyor…',
    'en': 'Calibrating compass…',
  },
  'noCompass': {
    'tr': 'Cihazınızda pusula sensörü bulunamadı.',
    'en': 'No compass sensor found on your device.',
  },
  'enableLocation': {'tr': 'Konumu Etkinleştir', 'en': 'Enable Location'},
  'enableGps': {'tr': 'Lütfen GPS\'i etkinleştirin', 'en': 'Please enable GPS'},
  'refreshLocation': {'tr': 'Konumu Yenile', 'en': 'Refresh Location'},
  'tasbihTitle': {'tr': 'Dijital Tesbih', 'en': 'Digital Tasbih'},
  'currentCount': {'tr': 'Mevcut Sayı', 'en': 'Current Count'},
  'tapToCount': {'tr': 'Saymak İçin Dokun', 'en': 'Tap to Count'},
  'target': {'tr': 'Hedef', 'en': 'Target'},
  'cycles': {'tr': 'Tur', 'en': 'Cycles'},
  'reset': {'tr': 'Sıfırla', 'en': 'Reset'},
  'resetQ': {'tr': 'Sayacı Sıfırla?', 'en': 'Reset Count?'},
  'resetConfirm': {
    'tr': 'Sayacı sıfırlamak istediğinizden emin misiniz?',
    'en': 'Are you sure you want to reset the counter?',
  },
  'cancel': {'tr': 'İptal', 'en': 'Cancel'},
  'yes': {'tr': 'Evet', 'en': 'Yes'},
  'setTarget': {'tr': 'Hedef Belirle', 'en': 'Set Target'},
  'quickPresets': {'tr': 'Hızlı Ön Ayarlar', 'en': 'Quick Presets'},
  'customTarget': {'tr': 'Özel Hedef', 'en': 'Custom Target'},
  'enterTarget': {'tr': 'Hedef girin', 'en': 'Enter target'},
  'confirm': {'tr': 'Onayla', 'en': 'Confirm'},
  'save': {'tr': 'Kaydet', 'en': 'Save'},
  'close': {'tr': 'Kapat', 'en': 'Close'},
  'settings': {'tr': 'Ayarlar', 'en': 'Settings'},
  'notificationsTitle': {'tr': 'Bildirimler', 'en': 'Notifications'},
  'prayerNotifications': {
    'tr': 'Namaz Bildirimleri',
    'en': 'Prayer Notifications',
  },
  'prayerNotificationsDesc': {
    'tr': 'Namaz vakitlerinden önce bildirim al',
    'en': 'Receive notifications before prayer times',
  },
  'vibration': {'tr': 'Titreşim', 'en': 'Vibration'},
  'vibrationDesc': {
    'tr': 'Bildirim geldiğinde titret',
    'en': 'Vibrate when notification arrives',
  },
  'adhanSound': {'tr': 'Ezan Sesi', 'en': 'Adhan Sound'},
  'adhanSoundDesc': {
    'tr': 'Namaz bildirimleri için ezan sesi seç',
    'en': 'Choose adhan sound for prayer notifications',
  },
  'soundSelectionFajr': {'tr': 'Sabah Ezanı Sesi', 'en': 'Fajr Adhan Sound'},
  'soundSelectionDhuhr': {'tr': 'Öğle Ezanı Sesi', 'en': 'Dhuhr Adhan Sound'},
  'soundSelectionAsr': {'tr': 'İkindi Ezanı Sesi', 'en': 'Asr Adhan Sound'},
  'soundSelectionMaghrib': {
    'tr': 'Akşam Ezanı Sesi',
    'en': 'Maghrib Adhan Sound',
  },
  'soundSelectionIsha': {'tr': 'Yatsı Ezanı Sesi', 'en': 'Isha Adhan Sound'},
  'testNotification': {'tr': 'Test Bildirimi', 'en': 'Test Notification'},
  'testNotificationDesc': {
    'tr': 'Ezan sesini ve bildirimi test et',
    'en': 'Test adhan sound and notification',
  },
  'testDialogTitle': {
    'tr': 'Hangi Vakit İçin Test?',
    'en': 'Test Which Prayer?',
  },
  'soundDefault': {'tr': 'Varsayılan', 'en': 'Default'},
  'soundNasipFajr': {'tr': 'Nasip - Sabah Makamı', 'en': 'Nasip - Fajr'},
  'soundNasipDhuhr': {'tr': 'Nasip - Öğle Makamı', 'en': 'Nasip - Dhuhr'},
  'soundNasipAsr': {'tr': 'Nasip - İkindi Makamı', 'en': 'Nasip - Asr'},
  'soundNasipMaghrib': {'tr': 'Nasip - Akşam Makamı', 'en': 'Nasip - Maghrib'},
  'soundNasipIsha': {'tr': 'Nasip - Yatsı Makamı', 'en': 'Nasip - Isha'},
  'customSelected': {'tr': 'Özel ses seçildi', 'en': 'Custom sound selected'},
  'prayerSettings': {'tr': 'Namaz Ayarları', 'en': 'Prayer Settings'},
  'apiSource': {'tr': 'Namaz Vakti Kaynağı', 'en': 'Prayer Time Source'},
  'sourceDiyanet': {
    'tr': 'Diyanet İşleri Başkanlığı (Türkiye)',
    'en': 'Diyanet (Turkey)',
  },
  'sourceAladhan': {
    'tr': 'Aladhan API (Dünya Geneli)',
    'en': 'Aladhan API (Global)',
  },
  'calculationMethod': {'tr': 'Hesaplama Yöntemi', 'en': 'Calculation Method'},
  'methodDiyanet': {'tr': 'Diyanet (Türkiye)', 'en': 'Diyanet (Turkey)'},
  'methodMwl': {'tr': 'Dünya İslam Birliği', 'en': 'Muslim World League'},
  'methodEgypt': {'tr': 'Mısır', 'en': 'Egyptian General Authority'},
  'methodMakkah': {'tr': 'Mekke (Ümmül Kura)', 'en': 'Umm Al-Qura (Makkah)'},
  'methodKarachi': {'tr': 'Karachi', 'en': 'Karachi'},
  'methodTehran': {'tr': 'Tahran', 'en': 'Tehran'},
  'appearance': {'tr': 'Görünüm', 'en': 'Appearance'},
  'darkMode': {'tr': 'Karanlık Mod', 'en': 'Dark Mode'},
  'darkModeDesc': {'tr': 'Karanlık temayı kullan', 'en': 'Use dark theme'},
  'language': {'tr': 'Dil', 'en': 'Language'},
  'selectLanguage': {'tr': 'Dil Seç', 'en': 'Select Language'},
  'languageDesc': {
    'tr': 'Dil değişikliği sonrası yeniden başlatma gerekli',
    'en': 'Restart required after changing language',
  },
  'uiScale': {'tr': 'Yazı Boyutu', 'en': 'UI Scale'},
  'about': {'tr': 'Hakkında', 'en': 'About'},
  'rateApp': {'tr': 'Uygulamayı Oyla', 'en': 'Rate App'},
  'rateAppDesc': {'tr': 'Bizi değerlendirin', 'en': 'Rate us'},
  'shareApp': {'tr': 'Uygulamayı Paylaş', 'en': 'Share App'},
  'shareAppDesc': {'tr': 'Arkadaşlarınla paylaş', 'en': 'Share with friends'},
  'privacyPolicy': {'tr': 'Gizlilik Politikası', 'en': 'Privacy Policy'},
  'aboutApp': {'tr': 'Uygulama Hakkında', 'en': 'About App'},
  'aboutAppDesc': {'tr': 'Sürüm ve bilgiler', 'en': 'Version and information'},
  'version': {'tr': 'Sürüm', 'en': 'Version'},
  'islamicCalendar': {'tr': 'İslami Takvim', 'en': 'Islamic Calendar'},
  'importantDates': {'tr': 'Önemli Günler', 'en': 'Important Dates'},
  'today': {'tr': 'Bugün', 'en': 'Today'},
  'shareText': {
    'tr': 'Namaz Vakitleri uygulamasını dene.',
    'en': 'Check out the Prayer Times app.',
  },
  'notifOff': {'tr': 'Bildirimler kapalı', 'en': 'Notifications are off'},
  'notAvailable': {
    'tr': 'Bu sürümde kullanılamıyor',
    'en': 'Not available in this version',
  },
};

const _extra2 = <String, Map<String, String>>{
  'monthly': {
    'tr': 'Aylık',
    'en': 'Monthly',
    'ar': 'شهري',
    'de': 'Monatlich',
    'fr': 'Mensuel',
    'nl': 'Maandelijks',
  },
  'testNotificationFor': {
    'tr': '{prayer} Test Bildirimi',
    'en': '{prayer} Test Notification',
    'ar': 'اختبار إشعار {prayer}',
    'de': '{prayer}-Testbenachrichtigung',
    'fr': 'Notification de test : {prayer}',
    'nl': '{prayer}-testmelding',
  },
  'widgets': {
    'tr': 'Ana Ekran Araçları',
    'en': 'Widgets',
    'ar': 'الأدوات',
    'de': 'Widgets',
    'fr': 'Widgets',
    'nl': 'Widgets',
  },
  'addWidget': {
    'tr': 'Widget Ekle',
    'en': 'Add Widget',
    'ar': 'إضافة أداة',
    'de': 'Widget hinzufügen',
    'fr': 'Ajouter le widget',
    'nl': 'Widget toevoegen',
  },
  'widgetHelp': {
    'tr': 'Ana ekran widgetı eklemek için ana ekranı basılı tutun, + simgesine dokunun, Namaz Vakitleri uygulamasını arayın ve küçük veya orta boy widget ekleyin. Uygulamayı açtığınızda widget otomatik olarak güncellenir.',
    'en': 'To add the home screen widget, long-press the home screen, tap +, search for Namaz Vakitleri, then add the small or medium widget. It updates automatically after you open the app.',
    'ar': 'لإضافة أداة الشاشة الرئيسية، اضغط مطولاً على الشاشة الرئيسية، ثم اضغط +، وابحث عن Namaz Vakitleri، ثم أضف الأداة الصغيرة أو المتوسطة. تتحدث تلقائياً بعد فتح التطبيق.',
    'de': 'Halten Sie den Home-Bildschirm gedrückt, tippen Sie auf +, suchen Sie nach Namaz Vakitleri und fügen Sie das kleine oder mittlere Widget hinzu. Es aktualisiert sich automatisch, nachdem Sie die App geöffnet haben.',
    'fr': "Appuyez longuement sur l'écran d'accueil, touchez +, recherchez Namaz Vakitleri, puis ajoutez le widget petit ou moyen. Il se met à jour automatiquement après l'ouverture de l'application.",
    'nl': 'Houd het startscherm ingedrukt, tik op +, zoek naar Namaz Vakitleri en voeg de kleine of middelgrote widget toe. Deze wordt automatisch bijgewerkt nadat je de app hebt geopend.',
  },
  'timeFormat': {
    'tr': 'Saat Biçimi',
    'en': 'Time Format',
    'ar': 'تنسيق الوقت',
    'de': 'Zeitformat',
    'fr': 'Format de l\'heure',
    'nl': 'Tijdnotatie',
  },
  'time24h': {
    'tr': '24 Saat',
    'en': '24-hour',
    'ar': '24 ساعة',
    'de': '24 Stunden',
    'fr': '24 heures',
    'nl': '24 uur',
  },
  'time12h': {
    'tr': '12 Saat',
    'en': '12-hour',
    'ar': '12 ساعة',
    'de': '12 Stunden',
    'fr': '12 heures',
    'nl': '12 uur',
  },
  'selectSound': {
    'tr': 'Ses Seç',
    'en': 'Select Sound',
    'ar': 'اختر الصوت',
    'de': 'Ton wählen',
    'fr': 'Choisir le son',
    'nl': 'Kies geluid',
  },
  'playSound': {
    'tr': 'Sesi Çal',
    'en': 'Play Sound',
    'ar': 'تشغيل الصوت',
    'de': 'Ton abspielen',
    'fr': 'Lire le son',
    'nl': 'Geluid afspelen',
  },
  'stop': {
    'tr': 'Durdur',
    'en': 'Stop',
    'ar': 'إيقاف',
    'de': 'Stopp',
    'fr': 'Arrêter',
    'nl': 'Stop',
  },
  'yes': {
    'tr': 'Evet',
    'en': 'Yes',
    'ar': 'نعم',
    'de': 'Ja',
    'fr': 'Oui',
    'nl': 'Ja',
  },
  'notifOff': {
    'tr': 'Bildirimler kapalı',
    'en': 'Notifications are off',
    'ar': 'الإشعارات متوقفة',
    'de': 'Benachrichtigungen aus',
    'fr': 'Notifications désactivées',
    'nl': 'Meldingen uit',
  },
  'notAvailable': {
    'tr': 'Bu sürümde kullanılamıyor',
    'en': 'Not available in this version',
    'ar': 'غير متاح في هذا الإصدار',
    'de': 'In dieser Version nicht verfügbar',
    'fr': 'Non disponible dans cette version',
    'nl': 'Niet beschikbaar in deze versie',
  },
  'locationNotFound': {
    'tr': 'Konum bulunamadı. Lütfen konumu elle seçin.',
    'en': 'Location not found. Please pick it manually.',
    'ar': 'لم يتم العثور على الموقع. يرجى اختياره يدويًا.',
    'de': 'Standort nicht gefunden. Bitte manuell wählen.',
    'fr': 'Lieu introuvable. Veuillez le choisir manuellement.',
    'nl': 'Locatie niet gevonden. Kies handmatig.',
  },
  'pickDistrict': {
    'tr': 'İlçe seçin',
    'en': 'Select district',
    'ar': 'اختر المنطقة',
    'de': 'Bezirk wählen',
    'fr': 'Choisir le district',
    'nl': 'Kies district',
  },
  'search': {
    'tr': 'Ara',
    'en': 'Search',
    'ar': 'بحث',
    'de': 'Suchen',
    'fr': 'Rechercher',
    'nl': 'Zoeken',
  },
  'erase': {
    'tr': 'Temizle',
    'en': 'Clear',
    'ar': 'مسح',
    'de': 'Löschen',
    'fr': 'Effacer',
    'nl': 'Wissen',
  },
};

String t(String key) {
  final ex2 = _extra2[key]?[lang];
  if (ex2 != null && ex2.isNotEmpty) return ex2;
  final ex = extraTranslations[lang]?[key];
  if (ex != null && ex.isNotEmpty) return ex;
  final m = _s[key];
  if (m == null) return key;
  return m[lang] ?? m['en'] ?? key;
}

const prayerKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

const hijriMonthsTr = [
  'Muharrem',
  'Safer',
  'Rebiülevvel',
  'Rebiülahir',
  'Cemaziyelevvel',
  'Cemaziyelahir',
  'Recep',
  'Şaban',
  'Ramazan',
  'Şevval',
  'Zilkade',
  'Zilhicce',
];
const hijriMonthsEn = [
  'Muharram',
  'Safar',
  "Rabi' al-awwal",
  "Rabi' al-thani",
  'Jumada al-awwal',
  'Jumada al-thani',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhu al-Qi'dah",
  'Dhu al-Hijjah',
];

String hijriMonthName(int m) {
  if (m < 1 || m > 12) return '';
  final byLang = hijriMonthsByLang[lang];
  if (byLang != null && byLang.length >= 12) return byLang[m - 1];
  return lang == 'tr' ? hijriMonthsTr[m - 1] : hijriMonthsEn[m - 1];
}

const dailyWisdomTr = [
  'Şükret; nimetler artar.',
  'Kalpler Allah\'ı anmakla huzur bulur.',
  'Sabır nurdur; zorlukları aydınlatır.',
  'Namaz ruhu kaygıların üstüne yükseltir.',
  'Allah\'a güven; O\'nun planı mükemmeldir.',
  'Gizlice ver; O görür ve mükâfatlandırır.',
  'Amelsiz ilim, yağsız kandil gibidir.',
  'Besmele ile başla; Elhamdülillah ile bitir.',
  'Yumuşak sözler şifa verir; sert olanlar yaralar.',
  'Dua, elinizin uzanamadığını değiştirir.',
  'Karakter, hareket halindeki imandır.',
  'Affet ve affedil.',
  'İhlas azı çok eder.',
  'Tevazu ile yürü; yeryüzü Allah\'ındır.',
  'Dilini koru; kaderini şekillendirir.',
  'Şükür, daha fazlasının anahtarıdır.',
  'Kuran, kalpler için ilkbahardır.',
  'Gece namazları imanın köklerini sular.',
  'Kendinize karşı bile olsa gerçeği söyleyin.',
  'Gülümsemek sadakadır.',
  'Allah katında olan sonsuza dek kalır.',
  'Haya, müminin güzelliğidir.',
  'Helalı ara, bereket gelir.',
  'Allah\'a ümit hiç kırılmaz.',
  'İçini düzelt, dışın düzelir.',
  'Sözünü tut; mizanda ağırlık yapar.',
  'İmtihanlar kalbi ayna gibi cilar.',
  'Ölümü hatırla, hayat değerli olur.',
  'Başkalarına yardım et; melekler sana yardım eder.',
  'Her şafak yeni bir rahmet taşır.',
  'Günü tevbe ve şükürle bitir.',
];

const dailyWisdomEn = [
  'Be grateful; blessings will increase.',
  'Hearts find rest in the remembrance of Allah.',
  'Patience is light; it brightens hardship.',
  'Prayer lifts the soul above worries.',
  'Trust Allah; His plan is perfect.',
  'Give in secret; He sees and rewards.',
  'Knowledge without action is a lamp without oil.',
  'Begin with Bismillah; end with Alhamdulillah.',
  'Soft words heal; harsh ones wound.',
  'Dua changes what you cannot reach.',
  'Character is faith in motion.',
  'Forgive, and be forgiven.',
  'Sincerity turns little into much.',
  'Walk humbly; the earth is Allah\'s.',
  'Guard your tongue; it shapes your destiny.',
  'Gratitude is the key to more.',
  'The Quran is spring for the hearts.',
  'Night prayers water the roots of iman.',
  'Speak truth even against yourself.',
  'A smile is charity.',
  'What\'s with Allah remains forever.',
  'Modesty is beauty of the believer.',
  'Seek halal, barakah follows.',
  'Hope in Allah never breaks.',
  'Rectify the inner, the outer will follow.',
  'Keep promises; they weigh on the Scale.',
  'Trials polish the heart like mirrors.',
  'Remember death, life becomes precious.',
  'Help others; angels help you.',
  'Every dawn holds a new mercy.',
  'End your day with repentance and thanks.',
];

String dailyWisdomFor(int dayOfMonth) {
  final list =
      wisdomByLang[lang] ?? (lang == 'tr' ? dailyWisdomTr : dailyWisdomEn);
  final i = (dayOfMonth - 1).clamp(0, list.length - 1);
  return list[i];
}

List<IslamicEvent> islamicEventsFor(String language) {
  final generated = islamicEventsByLang[language];
  if (generated != null && generated.isNotEmpty) return generated;
  return [
    for (final e in islamicEvents)
      (month: e.$1, day: e.$2, name: e.$3[language] ?? e.$3['en'] ?? ''),
  ];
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
