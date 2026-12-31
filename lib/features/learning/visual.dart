part of 'library.dart';

const _studyLinks = {
  'fiqh:units': (
    'SeekersGuidance · Hanafi · 17 + Witr',
    'https://seekersguidance.org/answers/hanafi-fiqh/number-cycle-obligatory-prayers/',
  ),
  'fiqh:sunnah': (
    'SeekersGuidance · Hanafi · Sunnah & Witr',
    'https://seekersguidance.org/answers/hanafi-fiqh/details-regarding-witr-confirmed-sunna-and-non-confirmed-sunna-prayers/',
  ),
  'names:lexicon': (
    'Takiuddin Ahmed · Muslim Names Dataset · CC0 1.0 · MuslimNames.com',
    'https://huggingface.co/datasets/takiuddinahmed/muslim-names-dataset',
  ),
};
const _photos = {
  'wsujud': ("IM_4356_(48_of_57).jpg", "Bakurakurama", "by-sa/4.0"),
  'wstand': (
    "Eid_al-Fitr_prayer,_Sanandaj_(1396040513401974411250054).jpg",
    "Keyvan Firouzei",
    "by/4.0",
  ),
  'wruku': (
    "Zabol_University_Women's_Dormitory_-_14_May_2006_(13_8502240416_L600).jpg",
    "Mansoreh Motamedi",
    "by/4.0",
  ),
  'left': ("Намоз._8.jpg", "Нурмуҳаммад Шамс", "by-sa/4.0"),
  'right': ("Намоз._7.jpg", "Нурмуҳаммад Шамс", "by-sa/4.0"),
  'iftirash': (
    "Duduk_Iftirasy_Adalah_Salah_Satu_Gerakan_Salat.jpg",
    "Muhamad Izzul Fiqih",
    "by-sa/4.0",
  ),
  'upright': ("Намоз._1.jpg", "Нурмуҳаммад Шамс", "by-sa/4.0"),
  'prayer': ('Muslims_praying_at_Fatih_Mosque.jpg', 'Mors et Vita', 'by/4.0'),
  'wudu': ('New_Mosque_wudu.jpg', 'Brian Jeffery Beggerly', 'by/2.0'),
  'w1': ('নামাজরত_মহিলা.jpg', 'Tanti Ruwani', 'by/2.0'),
  'w2': ('Woman_Praying.jpg', 'Michael Coghlan', 'by-sa/4.0'),
  'w5': ('In_Prostration.jpg', 'Jilanphoto', 'by-sa/4.0'),
  'ruku': (
    'Muslim_Performing_Rukūʿ_in_Prayer_During_Ramadan.jpg',
    'Pharouqenr',
    'by-sa/4.0',
  ),
  'sajda': (
    'Muslim_Performing_Sujūd_(Prostration)_in_Prayer_During_Ramadan.jpg',
    'Pharouqenr',
    'by-sa/4.0',
  ),
  'qiyam': (
    'Muslim_Standing_in_Prayer_with_Hands_Placed_on_the_Chest.jpg',
    'Pharouqenr',
    'by-sa/4.0',
  ),
  'sit': (
    'Final_Sitting_(Tashahhud)_in_Prayer_with_Finger_Raised.jpg',
    'Pharouqenr',
    'by-sa/4.0',
  ),
  'takbir': (
    'Takbiratul_Ihram_–_The_Beginning_of_Prayer_in_Islam.jpg',
    'Pharouqenr',
    'by-sa/4.0',
  ),
};

final _webLinks = {
  ..._studyLinks,
  for (final e in _photos.entries)
    'photo:${e.key}': (
      '${e.value.$1.replaceAll("_", " ")} · © ${e.value.$2} · CC ${e.value.$3.toUpperCase().replaceAll("/", " ")}',
      'https://commons.wikimedia.org/wiki/File:${e.value.$1}',
    ),
  for (final l in _photos.values.map((e) => e.$3).toSet())
    'license:$l': (
      'Creative Commons · ${l.toUpperCase()}',
      'https://creativecommons.org/licenses/$l/',
    ),
};
Iterable<String> _credits(String key) => [
  'photo:$key',
  'license:${_photos[key]!.$3}',
];
final _prayerCredits =
    _photos.keys.where((k) => k != 'wudu').expand(_credits).toSet();

class _Photo extends StatelessWidget {
  const _Photo(this.name);
  final String name;
  @override
  Widget build(BuildContext c) {
    final p = _photos[name]!;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/images/learn_$name.jpg',
            height: 240,
            width: double.infinity,
            fit: BoxFit.contain,
            semanticLabel: p.$1.replaceAll('_', ' '),
          ),
        ),
        TextButton(
          onPressed: () => _push(c, _References(_credits(name).toList())),
          child: NooriText(
            '© ${p.$2} · CC ${p.$3.toUpperCase().replaceAll("/", " ")} ↗',
          ),
        ),
      ],
    );
  }
}

const _unitKinds = [
  'ফরজ|Fard|फ़र्ज़|فرض|فرض|Fardu|Fardu|Farz|Fard',
  'সুন্নতে মুয়াক্কাদা|Confirmed Sunnah|सुन्नत मुअक्कदा|سنت مؤکدہ|سنة مؤكدة|Sunah muakad|Sunat muakkad|Müekked sünnet|Sunna confirmée',
  'সুন্নতে গায়রে মুয়াক্কাদা|Non-confirmed Sunnah|ग़ैर मुअक्कदा|غیر مؤکدہ|سنة غير مؤكدة|Sunah tambahan|Sunat tambahan|Gayrimüekked sünnet|Sunna non confirmée',
  'নফল|Nafl|नफ़्ल|نفل|نفل|Nafl|Nafl|Nafile|Facultatif',
  'বিতর · ওয়াজিব|Witr · Wajib|वित्र · वाजिब|وتر · واجب|الوتر · واجب|Witir · wajib|Witir · wajib|Vitir · vacip|Witr · wajib',
];
const _schedule = [
  [(1, 2), (0, 2)],
  [(1, 4), (0, 4), (1, 2), (3, 2)],
  [(2, 4), (0, 4)],
  [(0, 3), (1, 2)],
  [(2, 4), (0, 4), (1, 2), (4, 3)],
];
const _colors = [0xffa43625, 0xff10634d, 0xff24548b, 0xff654393, 0xff874908];
Widget _chart(BuildContext c, int i) => Card(
  child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _link(
          _t(c, _prayers[i]),
          Icons.menu_book_outlined,
          () => _push(c, _Steps(units: dailyUnits[i])),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (type, count) in _schedule[i])
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(_colors[type]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: NooriText(
                    '$count · ${_t(c, _unitKinds[type])}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  ),
);
