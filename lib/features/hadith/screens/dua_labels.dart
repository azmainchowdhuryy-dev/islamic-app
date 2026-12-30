import '../../../core/localization/noori_labels.dart';
import 'related_reading.dart' show duaVerses;

// Editorial navigation labels only. Preserve the original evidence and text.
const _labels = <String, List<String>>{
  'deenone-89': [
    'Zikir harian',
    'Zikir harian',
    'Günlük zikir',
    'Dhikr quotidien',
  ],
  'deenone-91': [
    'Empat kalimat',
    'Empat kalimah',
    'Dört söz',
    'Quatre paroles',
  ],
  'deenone-93': ['Istigfar', 'Istighfar', 'İstiğfar', 'Demande de pardon'],
  'deenone-239': [
    'Dua kalimat ringan',
    'Dua kalimah ringan',
    'İki kolay söz',
    'Deux paroles faciles à prononcer',
  ],
  'deenone-240': [
    'Zikir yang dicintai Allah',
    'Zikir yang disukai Allah',
    'Allah’ın sevdiği zikir',
    'Dhikr aimé d’Allah',
  ],
  'deenone-241': ['Tasbih', 'Tasbih', 'Tesbih', 'Glorification'],
  'deenone-243': [
    'Harta surga',
    'Khazanah syurga',
    'Cennet hazinesi',
    'Un trésor du Paradis',
  ],
  'morning-abu-dawud-5068': [
    'Zikir pagi dan petang',
    'Zikir pagi dan petang',
    'Sabah ve akşam zikri',
    'Dhikr du matin et du soir',
  ],
  'morning-muslim-2723b': [
    'Memohon kebaikan',
    'Memohon kebaikan',
    'Hayır duası',
    'Demander le bien',
  ],
  'morning-abu-dawud-5074': [
    'Ampunan dan keselamatan',
    'Keampunan dan kesejahteraan',
    'Af ve afiyet duası',
    'Pardon et protection',
  ],
  'morning-abu-dawud-5088': [
    'Perlindungan dari bahaya',
    'Perlindungan daripada bahaya',
    'Zarardan korunma',
    'Protection contre le mal',
  ],
  'morning-ibnmajah-3870': [
    'Rida kepada Allah',
    'Reda kepada Allah',
    'Allah’tan razı olmak',
    'Allah pour Seigneur',
  ],
  'morning-bukhari-3293': [
    'Zikir tauhid',
    'Zikir tauhid',
    'Tevhid zikri',
    'Dhikr de l’unicité divine',
  ],
  'morning-bukhari-6369': [
    'Kecemasan dan utang',
    'Kebimbangan dan hutang',
    'Kaygı ve borç',
    'Soucis et dettes',
  ],
  'morning-muslim-2721a': [
    'Petunjuk dan takwa',
    'Hidayah dan takwa',
    'Hidayet ve takva',
    'Guidée et piété',
  ],
  'morning-bukhari-6325': [
    'Doa saat bangun tidur',
    'Doa bangun tidur',
    'Uyanınca okunacak dua',
    'Invocation au réveil',
  ],
  'morning-muslim-2692': [
    'Tasbih pagi dan petang',
    'Tasbih pagi dan petang',
    'Sabah ve akşam tesbihi',
    'Glorification du matin et du soir',
  ],
};
const _dhikr = {
  'after-salah-subhanallah-33': 'Subhanallah',
  'after-salah-alhamdulillah-33': 'Alhamdulillah',
  'after-salah-allahu-akbar-33': 'Allahu Akbar',
  'after-salah-tahlil-1': 'Tahlil',
};
String duaLabel(Map<String, dynamic> item, String lang) {
  final id = item['id'] as String;
  final i = extensionLocales.indexOf(lang);
  if (i < 0) {
    return (lang == 'bn' ? item['title_bn'] : item['title_en']) as String? ??
        item[lang == 'bn' ? 'category_bn' : 'category_en'] as String;
  }
  final verse = duaVerses[id];
  if (verse != null) {
    final (s, a, b) = verse;
    final ref = a == b ? '$s:$a' : '$s:$a–$b';
    return '${uiLabel(lang, "Al Quran")} $ref';
  }
  if (id.startsWith('bukhari-dua-')) {
    return '${["Al-Bukhari", "Al-Bukhari", "Buhârî", "Al-Bukhari"][i]} ${id.split("-").last}';
  }
  return _labels[id]?[i] ??
      _dhikr[id] ??
      uiLabel(lang, item['category_en'] as String);
}
