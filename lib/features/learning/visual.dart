part of 'library.dart';

const _webLinks = {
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
