import '../../../core/localization/app_strings.dart';
import '../services/prayer_calculator.dart';
import 'prayer_location_preferences.dart';

extension PrayerLabels on AppStrings {
  String _pick(String labels) =>
      labels.split('|')[const [
        'en',
        'bn',
        'hi',
        'ur',
        'ar',
        'id',
        'ms',
        'tr',
        'fr',
      ].indexOf(lang).clamp(0, 8)];
  String get schoolTitle => _pick(
    'Madhhab for Asr|আসরের মাযহাব|असर का मज़हब|عصر کا مسلک|مذهب صلاة العصر|Mazhab Asar|Mazhab Asar|İkindi mezhebi|École pour l’Asr',
  );
  String get laterHint => _pick(
    'You can change both later in your profile.|পরে প্রোফাইল থেকে দুটোই বদলাতে পারবেন।|दोनों को बाद में प्रोफ़ाइल में बदल सकते हैं।|دونوں کو بعد میں پروفائل میں بدل سکتے ہیں۔|يمكنك تعديل الخيارين لاحقًا في ملفك الشخصي.|Keduanya bisa diubah nanti di profil.|Kedua-duanya boleh diubah dalam profil.|İkisini de profilinizden değiştirebilirsiniz.|Vous pouvez modifier ces choix dans votre profil.',
  );
  String get localDefault => _pick(
    'Local default|স্থানীয় ডিফল্ট|स्थानीय डिफ़ॉल्ट|مقامی طے شدہ|الإعداد المحلي|Default setempat|Tetapan tempatan|Yerel varsayılan|Par défaut localement',
  );
  String school(NoorMadhhab item) => switch (item) {
    NoorMadhhab.hanafi => t('hanafi'),
    NoorMadhhab.shafii => _pick(
      'Shafi’i|শাফিঈ|शाफ़िई|شافعی|شافعي|Syafi’i|Syafii|Şâfiî|Chaféite',
    ),
    NoorMadhhab.maliki => _pick(
      'Maliki|মালিকি|मालिकी|مالکی|مالكي|Maliki|Maliki|Mâlikî|Malékite',
    ),
    NoorMadhhab.hanbali => _pick(
      'Hanbali|হাম্বলি|हंबली|حنبلی|حنبلي|Hanbali|Hanbali|Hanbelî|Hanbalite',
    ),
  };
  String methodName(PrayerCalculation method) => switch (method) {
    PrayerCalculation.karachi => t('karachi'),
    PrayerCalculation.muslimWorldLeague => t('mwl'),
    PrayerCalculation.egyptian => t('egypt'),
    PrayerCalculation.dubai => t('dubai'),
    PrayerCalculation.ummAlQura => _pick(
      'Umm al-Qura|উম্মুল কুরা|उम्म अल-क़ुरा|ام القریٰ|أم القرى|Umm al-Qura|Umm al-Qura|Ümmü’l-Kurâ|Umm al-Qura',
    ),
    PrayerCalculation.northAmerica =>
      '${_pick('North America|উত্তর আমেরিকা|उत्तरी अमेरिका|شمالی امریکہ|أمريكا الشمالية|Amerika Utara|Amerika Utara|Kuzey Amerika|Amérique du Nord')} (ISNA)',
    PrayerCalculation.singapore => _pick(
      'Singapore|সিঙ্গাপুর|सिंगापुर|سنگاپور|سنغافورة|Singapura|Singapura|Singapur|Singapour',
    ),
    PrayerCalculation.qatar => _pick(
      'Qatar|কাতার|क़तर|قطر|قطر|Qatar|Qatar|Katar|Qatar',
    ),
  };
}
