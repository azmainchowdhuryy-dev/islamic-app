typedef GuideSource = (String label, String url);
typedef GuideEntry =
    (
      String titleBn,
      String titleEn,
      String textBn,
      String textEn,
      List<GuideSource> sources,
    );

enum WorshipGuide {
  prayer('নামাজের গাইড', 'Prayer guide'),
  wudu('সঠিকভাবে ওজু', 'How to make wudu'),
  fastingVirtues('রোজার ফজিলত', 'Virtues of fasting'),
  fastingBreakers('রোজা ভঙ্গের কারণ', 'What breaks the fast');

  const WorshipGuide(this.bn, this.en);
  final String bn, en;
  String title(bool bangla) => bangla ? bn : en;
  List<GuideEntry> get entries => switch (this) {
    prayer => _prayer,
    wudu => _wudu,
    fastingVirtues => _fastingVirtues,
    fastingBreakers => _fastingBreakers,
  };
}

const _prayer = <GuideEntry>[
  (
    'নামাজ কেন গুরুত্বপূর্ণ?',
    'Why does prayer matter?',
    'নামাজ আল্লাহর স্মরণ ও ইবাদত। মুমিনদের ওপর তা নির্ধারিত সময়ে ফরজ করা হয়েছে। কুরআনে বলা হয়েছে, নামাজ অশ্লীল ও মন্দ কাজ থেকে বিরত রাখে।',
    'Prayer is worship and remembrance of Allah. It is prescribed for believers at set times. The Quran also teaches that prayer restrains indecency and wrongdoing.',
    [
      ('কুরআন ৪:১০৩ / Quran 4:103', 'https://quran.com/4/103'),
      ('কুরআন ২৯:৪৫ / Quran 29:45', 'https://quran.com/29/45'),
    ],
  ),
  (
    'নামাজ না পড়লে কী হয়?',
    'What if I miss a prayer?',
    'ইচ্ছা করে ফরজ নামাজ ছেড়ে দেওয়া গুরুতর গুনাহ। কুরআনে নামাজ না পড়ার ব্যাপারে কঠোর সতর্কতা এসেছে। বাদ পড়ে থাকলে হতাশ হয়ো না: আল্লাহর কাছে তওবা করো এবং এখন থেকেই নিয়মিত নামাজে ফিরো। ঘুম বা ভুলে নামাজ ছুটলে মনে পড়ার পর পড়ে নাও। হায়েজ চলাকালে নামাজ পড়তে হয় না, পরেও সেসব নামাজের কাজা নেই। ইচ্ছাকৃতভাবে বাদ পড়া নামাজের কাজা নিয়ে আলেমদের মতভেদ আছে; নিজের পরিস্থিতি নিয়ে বিশ্বস্ত আলেমকে জিজ্ঞেস করো।',
    'Deliberately neglecting an obligatory prayer is a serious sin, and the Quran warns against it. Do not despair: repent and resume your regular prayers now. If you slept through or forgot a prayer, pray when you remember. During menstruation, prayers are not required or made up later. Scholars differ on making up deliberately missed prayers; ask a trusted scholar about your situation.',
    [
      ('কুরআন ৭৪:৪২–৪৩ / Quran 74:42–43', 'https://quran.com/74/42-43'),
      ('কুরআন ৩৯:৫৩ / Quran 39:53', 'https://quran.com/39/53'),
      ('বুখারি ৫৯৭ / Bukhari 597', 'https://sunnah.com/bukhari:597'),
      ('মুসলিম ৩৩৫সি / Muslim 335c', 'https://sunnah.com/muslim:335c'),
    ],
  ),
  (
    'প্রস্তুতি ও ফরজ রাকাত',
    'Preparation and obligatory units',
    'ওয়াক্ত হলে ওজু করো, শরীর-কাপড় ও নামাজের জায়গা পবিত্র রাখো, সতর ঢেকে কিবলামুখী হও এবং মনে নিয়ত করো। সাধারণ অবস্থায় ফরজ রাকাত: ফজর ২, যোহর ৪, আসর ৪, মাগরিব ৩, ইশা ৪। সফর, জুমা বা অসুস্থতার বিধান আলাদা হতে পারে।',
    'When the time begins, make wudu, ensure ritual cleanliness of body, clothes and prayer place, cover the required parts of the body, face the qiblah and form the intention. In the usual situation: Fajr 2, Dhuhr 4, Asr 4, Maghrib 3, Isha 4 obligatory units. Travel, Friday prayer and illness can have different rulings.',
    [
      ('কুরআন ৫:৬ / Quran 5:6', 'https://quran.com/5/6'),
      ('কুরআন ২:১৪৪ / Quran 2:144', 'https://quran.com/2/144'),
      ('বুখারি ১ / Bukhari 1', 'https://sunnah.com/bukhari:1'),
    ],
  ),
  (
    'ধাপে ধাপে নামাজ',
    'The basic prayer sequence',
    '১. দাঁড়িয়ে তাকবির বলে শুরু করো। সূরা আল-ফাতিহা পড়ো। প্রথম দুই রাকাতে ফাতিহার পর কুরআন থেকে আরও কিছু পড়া হয়।\n২. ধীরস্থিরভাবে রুকু করো, তারপর সোজা হয়ে দাঁড়াও।\n৩. সিজদা করো, উঠে শান্তভাবে বসো, এরপর দ্বিতীয় সিজদা করো। এভাবে এক রাকাত পূর্ণ।\n৪. পরের রাকাতও একইভাবে পড়ো। দুই রাকাতের পর বসে তাশাহহুদ পড়ো। নামাজে আরও রাকাত থাকলে উঠে বাকি রাকাত পড়ো। শেষ বৈঠকে তাশাহহুদ ও দরুদ পড়ে সালাম দিয়ে শেষ করো। এটি একা পড়ার সাধারণ ধাপ। ইমামের পেছনে কী পড়তে হবে এবং হাত বাঁধা বা বসার কিছু ভঙ্গিতে মাজহাবভেদে পার্থক্য আছে।',
    '1. Stand and begin with the takbir. Recite Al-Fatihah. In the first two units, additional Quran is recited after Al-Fatihah.\n2. Bow calmly, then stand upright again.\n3. Prostrate, sit calmly, then prostrate again. This completes one unit.\n4. Repeat for the next unit. After two units sit for the tashahhud. If more units remain, stand to complete them. In the final sitting recite the tashahhud and blessings upon the Prophet, then end with salam. This outlines praying alone. What to recite behind an imam and some hand and sitting positions differ among schools of law.',
    [
      ('বুখারি ৭৫৭ / Bukhari 757', 'https://sunnah.com/bukhari:757'),
      ('বুখারি ৭৫৬ / Bukhari 756', 'https://sunnah.com/bukhari:756'),
      ('বুখারি ৭৫৯ / Bukhari 759', 'https://sunnah.com/bukhari:759'),
      ('বুখারি ৮৩১ / Bukhari 831', 'https://sunnah.com/bukhari:831'),
      ('বুখারি ৬৩৫৭ / Bukhari 6357', 'https://sunnah.com/bukhari:6357'),
    ],
  ),
  (
    'কী কারণে নামাজ ভেঙে যায়?',
    'What invalidates prayer?',
    'নামাজ চলাকালে নিশ্চিতভাবে ওজু ভেঙে গেলে আবার ওজু করে নামাজ শুরু করো। নামাজের বাইরের সাধারণ কথা জেনে-শুনে বলাও নামাজ ভঙ্গ করে। তবে শুধু সন্দেহ হলে নামাজ ছেড়ো না। ভুলে কোনো অংশ বাদ গেলে বা রাকাতের সংখ্যা নিয়ে ভুল হলে সব সময় নামাজ নতুন করে শুরু করতে হয় না; সিজদায়ে সাহু ও সংশোধনের বিধান পরিস্থিতিভেদে আলাদা।',
    'If you are sure your wudu broke, renew it and restart the prayer. Deliberately speaking ordinary words unrelated to prayer also invalidates it. Mere doubt does not mean you should stop. Forgetting a part or losing count does not always require a restart; correction and prostration for forgetfulness depend on the situation.',
    [
      ('মুসলিম ২২৪আ / Muslim 224a', 'https://sunnah.com/muslim:224a'),
      ('মুসলিম ৫৩৭আ / Muslim 537a', 'https://sunnah.com/muslim:537a'),
      ('বুখারি ১৩৭ / Bukhari 137', 'https://sunnah.com/bukhari:137'),
      ('মুসলিম ৫৭১আ / Muslim 571a', 'https://sunnah.com/muslim:571a'),
    ],
  ),
];

const _wudu = <GuideEntry>[
  (
    'ওজুর মূল ধাপ',
    'Essentials of wudu',
    'মনে পবিত্রতা অর্জনের নিয়ত করো। মুখমণ্ডল ও দুই হাত কনুইসহ ধোও, ভেজা হাতে মাথা মাসেহ করো, তারপর দুই পা টাখনুসহ ধোও। ধোয়ার অংশে পানি যেন সব জায়গায় পৌঁছায়। নিয়ত, ধাপের ক্রম ও মাথার কতটুকু মাসেহ করতে হয়, এসবের আবশ্যকতা বা পরিমাণে মাজহাবভেদে পার্থক্য আছে।',
    'Intend purification. Wash the face and both arms including elbows, wipe the head with wet hands, then wash both feet including ankles. Make sure water reaches all areas that must be washed. The schools differ on which details are obligatory, including intention, sequence and how much of the head to wipe.',
    [('কুরআন ৫:৬ / Quran 5:6', 'https://quran.com/5/6')],
  ),
  (
    'সুন্নাহ অনুযায়ী ধাপে ধাপে',
    'Step by step from the Sunnah',
    '১. দুই হাত কবজি পর্যন্ত ধোও।\n২. মুখে পানি নিয়ে কুলি করো এবং নাকে পানি নিয়ে বের করো।\n৩. পুরো মুখমণ্ডল ধোও।\n৪. দুই হাত কনুইসহ ধোও।\n৫. ভেজা হাতে মাথা মাসেহ করো।\n৬. দুই পা টাখনুসহ ধোও।\nউসমান (রা.)-এর বর্ণনায় তিনি হাত, মুখমণ্ডল, বাহু ও পা তিনবার ধুয়েছেন। তিনবার ধোয়াকে ওজু শুদ্ধ হওয়ার শর্ত ভেবো না: একবার ধোয়ার বর্ণনাও আছে।',
    '1. Wash both hands up to the wrists.\n2. Rinse the mouth and rinse the nose.\n3. Wash the whole face.\n4. Wash both arms including the elbows.\n5. Wipe the head with wet hands.\n6. Wash both feet including the ankles.\nIn Uthman’s report, the hands, face, arms and feet were washed three times. Washing three times is not a condition: washing once is also narrated.',
    [
      ('বুখারি ১৫৯ / Bukhari 159', 'https://sunnah.com/bukhari:159'),
      ('বুখারি ১৫৭ / Bukhari 157', 'https://sunnah.com/bukhari:157'),
    ],
  ),
];

const _fastingVirtues = <GuideEntry>[
  (
    'রোজার উদ্দেশ্য',
    'The purpose of fasting',
    'রোজা ফরজ করা হয়েছে যাতে আমরা তাকওয়া অর্জন করি। রোজা শুধু খাবার-পানি থেকে বিরত থাকা নয়; মিথ্যা কথা ও মন্দ কাজ থেকেও নিজেকে বাঁচাতে হবে।',
    'Fasting is prescribed to cultivate awareness of Allah. It is not just abstaining from food and drink: guard yourself against false speech and wrongdoing as well.',
    [
      ('কুরআন ২:১৮৩ / Quran 2:183', 'https://quran.com/2/183'),
      ('বুখারি ১৯০৩ / Bukhari 1903', 'https://sunnah.com/bukhari:1903'),
    ],
  ),
  (
    'ঈমান ও সওয়াবের আশা',
    'Faith and hope for reward',
    'ঈমানের সঙ্গে ও আল্লাহর কাছে সওয়াবের আশায় রমজানের রোজা রাখলে আগের গুনাহ মাফের সুসংবাদ এসেছে। অন্য হাদিসে রোজাকে ঢাল বলা হয়েছে।',
    'The Sunnah promises forgiveness for past sins to those who fast Ramadan with faith and hope for Allah’s reward. Another hadith describes fasting as a shield.',
    [
      ('বুখারি ১৯০১ / Bukhari 1901', 'https://sunnah.com/bukhari:1901'),
      ('বুখারি ১৮৯৪ / Bukhari 1894', 'https://sunnah.com/bukhari:1894'),
    ],
  ),
  (
    'সেহরি ও ইফতার',
    'Suhoor and iftar',
    'সেহরি খাওয়া বরকতের কাজ। ফজর শুরু হলে খাওয়া-পান করা বন্ধ করতে হয়। সূর্য ডুবে মাগরিবের ওয়াক্ত হলে ইফতার করো। নির্ভরযোগ্য স্থানীয় সময়সূচির সঙ্গে অ্যাপের সময় মিলিয়ে নিতে পারো।',
    'Suhoor is a blessed meal. Stop eating and drinking when Fajr begins. Break the fast when the sun sets and Maghrib begins. You can cross-check the app’s times with a reliable local timetable.',
    [
      ('কুরআন ২:১৮৭ / Quran 2:187', 'https://quran.com/2/187'),
      ('বুখারি ১৯২৩ / Bukhari 1923', 'https://sunnah.com/bukhari:1923'),
      ('বুখারি ১৯৫৪ / Bukhari 1954', 'https://sunnah.com/bukhari:1954'),
    ],
  ),
];

const _fastingBreakers = <GuideEntry>[
  (
    'জেনে-শুনে খাওয়া, পান করা বা সহবাস',
    'Deliberate eating, drinking or intercourse',
    'রোজার সময় ফজর থেকে রাত শুরু হওয়া পর্যন্ত জেনে-শুনে খাবার বা পানীয় গ্রহণে রোজা ভেঙে যায়। দিনের রোজা চলাকালে সহবাসেও রোজা ভাঙে। কাজা বা কাফফারার বিধান কারণ, পরিস্থিতি ও মাজহাবভেদে আলাদা; ব্যক্তিগত ক্ষেত্রে বিশ্বস্ত আলেমের পরামর্শ নাও।',
    'Deliberately eating or drinking during the fast, from dawn until nightfall, invalidates it. Sexual intercourse during the daytime fast also invalidates it. Making up the fast and expiation depend on the cause, circumstances and school of law; ask a trusted scholar about individual cases.',
    [
      ('কুরআন ২:১৮৭ / Quran 2:187', 'https://quran.com/2/187'),
      ('বুখারি ১৯৩৬ / Bukhari 1936', 'https://sunnah.com/bukhari:1936'),
    ],
  ),
  (
    'ভুলে খেলে বা অনিচ্ছায় বমি হলে',
    'Forgetful eating or involuntary vomiting',
    'ভুলে খেলে বা পান করলে রোজা ভাঙে না; মনে পড়া মাত্র থেমে রোজা চালিয়ে যাও। অনিচ্ছায় বমি হলেও রোজা ভাঙে না। ইচ্ছা করে বমি করার ক্ষেত্রে হাদিসে কাজার কথা আছে; প্রয়োগের বিস্তারিত ফিকহে ভিন্ন হতে পারে।',
    'Eating or drinking forgetfully does not break the fast; stop when you remember and continue fasting. Involuntary vomiting does not break it. The hadith calls for making up the fast after deliberately inducing vomiting; details of application can differ.',
    [
      ('বুখারি ১৯৩৩ / Bukhari 1933', 'https://sunnah.com/bukhari:1933'),
      ('আবু দাউদ ২৩৮০ / Abu Dawud 2380', 'https://sunnah.com/abudawud:2380'),
    ],
  ),
  (
    'হায়েজ বা অসুস্থতার মতো অবস্থা',
    'Menstruation and exemptions such as illness',
    'রোজার মধ্যে হায়েজ শুরু হলে সে দিনের রোজা পরে কাজা করতে হয়। অসুস্থতা বা সফরের জন্য কুরআনে ছাড় ও পরে দিনের সংখ্যা পূরণের কথা এসেছে। জরুরি চিকিৎসা পিছিয়ে দিয়ো না; চিকিৎসার প্রয়োজনে চিকিৎসকের পরামর্শ এবং রোজার বিধানের জন্য আলেমের পরামর্শ নাও।',
    'If menstruation starts during a fast, make up that day later. The Quran provides concessions for illness and travel and directs making up the missed days. Do not delay urgent care; ask a clinician about treatment and a scholar about the fasting ruling.',
    [
      ('মুসলিম ৩৩৫সি / Muslim 335c', 'https://sunnah.com/muslim:335c'),
      ('কুরআন ২:১৮৫ / Quran 2:185', 'https://quran.com/2/185'),
    ],
  ),
];
