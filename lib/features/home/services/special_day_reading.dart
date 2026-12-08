import 'package:hijri_date_time/hijri_date_time.dart';

import '../../../core/time/prayer_clock.dart';
import '../../hadith/models/hadith.dart';

typedef SpecialAyah =
    ({
      int surah,
      int verse,
      String nameBn,
      String arabic,
      String summaryBn,
      String summaryEn,
      String meaningBn,
      String meaningEn,
    });

enum SpecialDayReading {
  friday('জুমা', 'Friday', ayah: _friday),
  ramadan('রমজান', 'Ramadan', ayah: _ramadan),
  qadr(
    'কদরের রাতের খোঁজে',
    'Seeking Laylat al-Qadr',
    ayah: _qadr,
    hadith: _qadrHadith,
  ),
  dhulHijjah(
    'যিলহজের প্রথম দশ দিন',
    'First ten days of Dhul Hijjah',
    hadith: _firstTen,
  ),
  arafah('আরাফার দিন', 'Day of Arafah', hadith: _arafah),
  ashura('আশুরা', 'Ashura', hadith: _ashura),
  eidAlFitr('ঈদুল ফিতর', 'Eid al-Fitr', hadith: _eid),
  eidAlAdha('ঈদুল আজহা', 'Eid al-Adha', hadith: _eid);

  const SpecialDayReading(this.nameBn, this.nameEn, {this.ayah, this.hadith});
  final String nameBn, nameEn;
  final SpecialAyah? ayah;
  final Hadith? hadith;
  String label(String language) => language == 'bn' ? nameBn : nameEn;
}

/// Uses the selected location's local date and prayer times. Calendar days
/// match Home's date; the last-ten-nights reminder follows Maghrib–Fajr.
SpecialDayReading? specialDayReading({
  required DateTime now,
  required DateTime maghrib,
  required DateTime fajr,
  required int hijriOffset,
}) {
  final offset = Duration(days: hijriOffset.clamp(-1, 1));
  final today = HijriDateTime.fromGregorian(prayerDate(now)).add(offset);
  final afterMaghrib = !now.isBefore(maghrib);
  final beforeFajr = now.isBefore(fajr);
  final night =
      afterMaghrib
          ? HijriDateTime.fromGregorian(prayerDate(now, 1)).add(offset)
          : today;
  if ((afterMaghrib || beforeFajr) && night.month == 9 && night.day >= 21) {
    return SpecialDayReading.qadr;
  }
  if (today.month == 10 && today.day == 1) return SpecialDayReading.eidAlFitr;
  if (today.month == 12 && today.day == 10) return SpecialDayReading.eidAlAdha;
  if (today.month == 12 && today.day == 9) return SpecialDayReading.arafah;
  if (today.month == 1 && today.day == 10) return SpecialDayReading.ashura;
  if (today.month == 12 && today.day <= 10) return SpecialDayReading.dhulHijjah;
  if (now.weekday == DateTime.friday) return SpecialDayReading.friday;
  if (today.month == 9) return SpecialDayReading.ramadan;
  return null;
}

const _friday = (
  surah: 62,
  verse: 9,
  nameBn: 'আল-জুমুআ',
  arabic:
      'يَا أَيُّهَا الَّذِينَ آمَنُوا إِذَا نُودِيَ لِلصَّلَاةِ مِنْ يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَىٰ ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ ۚ ذَٰلِكُمْ خَيْرٌ لَكُمْ إِنْ كُنْتُمْ تَعْلَمُونَ',
  summaryBn:
      'জুমার সালাতের জন্য আহ্বান করা হলে বেচাকেনা ছেড়ে আল্লাহর স্মরণের দিকে এগিয়ে যাও।',
  summaryEn:
      'When the call to Friday prayer is made, leave trade and proceed to remember Allah.',
  meaningBn:
      'হে মুমিনরা, জুমার দিনে সালাতের জন্য আহ্বান করা হলে আল্লাহর স্মরণের দিকে এগিয়ে যাও এবং বেচাকেনা ছেড়ে দাও। এটাই তোমাদের জন্য উত্তম, যদি তোমরা জানতে।',
  meaningEn:
      'O believers, when the call to prayer is made on Friday, proceed to the remembrance of Allah and leave off trade. That is better for you, if only you knew.',
);

const _ramadan = (
  surah: 2,
  verse: 185,
  nameBn: 'আল-বাকারা',
  arabic:
      'شَهْرُ رَمَضَانَ الَّذِي أُنْزِلَ فِيهِ الْقُرْآنُ هُدًى لِلنَّاسِ وَبَيِّنَاتٍ مِنَ الْهُدَىٰ وَالْفُرْقَانِ ۚ فَمَنْ شَهِدَ مِنْكُمُ الشَّهْرَ فَلْيَصُمْهُ ۖ وَمَنْ كَانَ مَرِيضًا أَوْ عَلَىٰ سَفَرٍ فَعِدَّةٌ مِنْ أَيَّامٍ أُخَرَ ۗ يُرِيدُ اللَّهُ بِكُمُ الْيُسْرَ وَلَا يُرِيدُ بِكُمُ الْعُسْرَ وَلِتُكْمِلُوا الْعِدَّةَ وَلِتُكَبِّرُوا اللَّهَ عَلَىٰ مَا هَدَاكُمْ وَلَعَلَّكُمْ تَشْكُرُونَ',
  summaryBn: 'রমজানেই কুরআন নাজিল হয়েছে, মানুষের পথনির্দেশ হিসেবে।',
  summaryEn: 'The Quran was revealed in Ramadan as guidance for humanity.',
  meaningBn:
      'রমজান সেই মাস, যাতে কুরআন নাজিল হয়েছে মানুষের পথনির্দেশ হিসেবে, পথনির্দেশের সুস্পষ্ট প্রমাণ ও সত্য-মিথ্যা পৃথক করার মানদণ্ড হিসেবে। তোমাদের মধ্যে যে এ মাস পাবে, সে যেন রোজা রাখে। আর যে অসুস্থ বা সফরে থাকে, সে অন্য দিনে সেই সংখ্যা পূরণ করবে। আল্লাহ তোমাদের জন্য সহজতা চান, কষ্ট চান না; যাতে তোমরা গণনা পূর্ণ করো, তাঁর দেওয়া হিদায়াতের জন্য তাঁর মহিমা ঘোষণা করো এবং কৃতজ্ঞ হও।',
  meaningEn:
      'The Quran was revealed in Ramadan as guidance for people, with clear proofs of guidance and the criterion between right and wrong. Whoever witnesses the month should fast it, and whoever is ill or travelling should make up the same number of days later. Allah intends ease for you, not hardship, so that you complete the number, magnify Allah for guiding you, and may be grateful.',
);

const _qadr = (
  surah: 97,
  verse: 3,
  nameBn: 'আল-কদর',
  arabic: 'لَيْلَةُ الْقَدْرِ خَيْرٌ مِنْ أَلْفِ شَهْرٍ',
  summaryBn: 'কদরের রাত হাজার মাসের চেয়ে উত্তম।',
  summaryEn: 'The Night of Decree is better than a thousand months.',
  meaningBn: 'কদরের রাত হাজার মাসের চেয়ে উত্তম।',
  meaningEn: 'The Night of Decree is better than a thousand months.',
);

const _qadrHadith = Hadith(
  id: 'noor-special-bukhari-2017',
  order: 0,
  category: 'কদরের রাতের খোঁজে',
  categoryEn: 'Seeking Laylat al-Qadr',
  arabicText:
      'تَحَرَّوْا لَيْلَةَ الْقَدْرِ فِي الْوِتْرِ مِنَ الْعَشْرِ الأَوَاخِرِ مِنْ رَمَضَانَ',
  banglaTranslation: 'রমজানের শেষ দশকের বেজোড় রাতগুলোতে কদরের রাত খোঁজো।',
  englishTranslation:
      'Seek Laylat al-Qadr in the odd nights of the last ten nights of Ramadan.',
  narrator: '',
  reference: '2017',
  source: 'Sahih al-Bukhari',
  grade: 'Sahih',
  translationSource: 'সংক্ষিপ্ত ভাবার্থ',
  licenseNote: 'Original paraphrase; Arabic excerpt.',
  dailyEligible: false,
  verified: true,
  verifiedBy: 'Source checked: Sahih al-Bukhari 2017',
  verifiedDate: '2026-12-08',
);

const _firstTen = Hadith(
  id: 'noor-special-bukhari-969',
  order: 0,
  category: 'যিলহজের প্রথম দশ দিন',
  categoryEn: 'First ten days of Dhul Hijjah',
  arabicText:
      'مَا الْعَمَلُ فِي أَيَّامِ الْعَشْرِ أَفْضَلَ مِنَ الْعَمَلِ فِي هَذِهِ',
  banglaTranslation: 'যিলহজের প্রথম দশ দিনের নেক আমলের বিশেষ মর্যাদা আছে।',
  englishTranslation:
      'Good deeds in the first ten days of Dhul Hijjah have special merit.',
  narrator: '',
  reference: '969',
  source: 'Sahih al-Bukhari',
  grade: 'Sahih',
  translationSource: 'সংক্ষিপ্ত ভাবার্থ',
  licenseNote: 'Original paraphrase; Arabic excerpt.',
  dailyEligible: false,
  verified: true,
  verifiedBy: 'Source checked: Sahih al-Bukhari 969',
  verifiedDate: '2026-12-08',
);

const _arafah = Hadith(
  id: 'noor-special-muslim-1162b-arafah',
  order: 0,
  category: 'আরাফার দিন',
  categoryEn: 'Day of Arafah',
  arabicText:
      'وَسُئِلَ عَنْ صَوْمِ يَوْمِ عَرَفَةَ فَقَالَ يُكَفِّرُ السَّنَةَ الْمَاضِيَةَ وَالْبَاقِيَةَ',
  banglaTranslation: 'আরাফার দিনের রোজা আগের ও পরের বছরের গুনাহের কাফফারা হয়।',
  englishTranslation:
      'Fasting on the Day of Arafah expiates the sins of the preceding and following years.',
  narrator: '',
  reference: '1162b',
  source: 'Sahih Muslim',
  grade: 'Sahih',
  translationSource: 'সংক্ষিপ্ত ভাবার্থ',
  licenseNote: 'Original paraphrase; Arabic excerpt.',
  dailyEligible: false,
  verified: true,
  verifiedBy: 'Source checked: Sahih Muslim 1162b',
  verifiedDate: '2026-12-08',
);

const _ashura = Hadith(
  id: 'noor-special-muslim-1162b-ashura',
  order: 0,
  category: 'আশুরা',
  categoryEn: 'Ashura',
  arabicText:
      'وَسُئِلَ عَنْ صَوْمِ يَوْمِ عَاشُورَاءَ فَقَالَ يُكَفِّرُ السَّنَةَ الْمَاضِيَةَ',
  banglaTranslation: 'আশুরার রোজা আগের বছরের গুনাহের কাফফারা হয়।',
  englishTranslation:
      'Fasting on Ashura expiates the sins of the preceding year.',
  narrator: '',
  reference: '1162b',
  source: 'Sahih Muslim',
  grade: 'Sahih',
  translationSource: 'সংক্ষিপ্ত ভাবার্থ',
  licenseNote: 'Original paraphrase; Arabic excerpt.',
  dailyEligible: false,
  verified: true,
  verifiedBy: 'Source checked: Sahih Muslim 1162b',
  verifiedDate: '2026-12-08',
);

const _eid = Hadith(
  id: 'noor-special-bukhari-1991-1992',
  order: 0,
  category: 'দুই ঈদ',
  categoryEn: 'The two Eids',
  arabicText:
      'نَهَى النَّبِيُّ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ عَنْ صَوْمِ يَوْمِ الْفِطْرِ وَالنَّحْرِ',
  banglaTranslation:
      'নবী ﷺ ঈদুল ফিতর ও ঈদুল আজহার দিন রোজা রাখতে নিষেধ করেছেন।',
  englishTranslation:
      'The Prophet ﷺ prohibited fasting on Eid al-Fitr and Eid al-Adha.',
  narrator: '',
  reference: '1991–1992',
  source: 'Sahih al-Bukhari',
  grade: 'Sahih',
  translationSource: 'সংক্ষিপ্ত ভাবার্থ',
  licenseNote: 'Original paraphrase; Arabic excerpt.',
  dailyEligible: false,
  verified: true,
  verifiedBy: 'Source checked: Sahih al-Bukhari 1991–1992',
  verifiedDate: '2026-12-08',
);
