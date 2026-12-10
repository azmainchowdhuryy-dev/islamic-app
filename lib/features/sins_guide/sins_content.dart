import '../worship_guide/guide_content.dart' show GuideEntry;

typedef SinFolder =
    ({
      String id,
      String bn,
      String en,
      String summaryBn,
      String summaryEn,
      List<GuideEntry> topics,
    });

const sinFolders = <SinFolder>[
  (
    id: "shirk",
    bn: "শিরক ও তাওহিদ",
    en: "Shirk and tawhid",
    summaryBn: "বড় শিরক, রিয়া ও তওবা",
    summaryEn: "Major shirk, showing off and repentance",
    topics: [
      (
        "বড় শিরক কী?",
        "What is major shirk?",
        "ইবাদতে আল্লাহর সঙ্গে অন্য কাউকে শরিক করাকে বড় শিরক বলা হয়। লুকমান শিরককে বড় জুলুম বলেছেন। ইবাদত শুধু আল্লাহর জন্য রাখুন; এই গাইড কোনো ব্যক্তির ঈমানের বিচার করে না।",
        "Directing worship to another alongside Allah is major shirk. Luqman describes shirk as a grave wrong. Keep worship for Allah alone; this guide does not judge anyone’s faith.",
        [
          ("কুরআন ৩১:১৩ / Quran 31:13", "https://quran.com/31/13"),
          ("কুরআন ৪:৪৮ / Quran 4:48", "https://quran.com/4/48"),
        ],
      ),
      (
        "ছোট শিরক ও রিয়া",
        "Lesser shirk and showing off",
        "মানুষের প্রশংসা পাওয়ার উদ্দেশ্যে ইবাদত করাকে রিয়া বলে। এটি ছোট শিরকের উদাহরণ হিসেবে আলোচিত। অন্যের নিয়ত বিচার না করে নিজের নিয়ত আল্লাহর সন্তুষ্টির জন্য ঠিক করুন।",
        "Doing worship to earn people’s praise is called riya, discussed as an example of lesser shirk. Correct your own intention rather than judging someone else’s.",
        [
          ("কুরআন ২:২৬৪ / Quran 2:264", "https://quran.com/2/264"),
          (
            "সহিহ মুসলিম ১৯০৫ক / Sahih Muslim 1905a",
            "https://sunnah.com/muslim:1905a",
          ),
        ],
      ),
      (
        "শিরক থেকেও তওবা",
        "Repenting from shirk",
        "শিরক সম্পর্কে কুরআনে কঠোর সতর্কতা আছে। একই সঙ্গে তওবা, ঈমান ও সৎকাজের মাধ্যমে ফিরে আসার কথা আছে। জীবিত অবস্থায় ভুল ত্যাগ করে আল্লাহর দিকে ফিরুন।",
        "The Quran gives a grave warning about shirk, yet holds out hope for those who repent, believe and do good. Leave wrongdoing and turn back to Allah while you are alive.",
        [
          ("কুরআন ৪:৪৮ / Quran 4:48", "https://quran.com/4/48"),
          ("কুরআন ২৫:৬৮–৭০ / Quran 25:68–70", "https://quran.com/25/68-70"),
        ],
      ),
    ],
  ),
  (
    id: "major",
    bn: "কবিরা বা বড় গুনাহ",
    en: "Major sins",
    summaryBn: "গুরুতর সতর্কতা ও নির্বাচিত উদাহরণ",
    summaryEn: "Grave warnings and selected examples",
    topics: [
      (
        "সাতটি ধ্বংসাত্মক গুনাহ",
        "Seven destructive sins",
        "সহিহ বুখারিতে এসেছে: শিরক, জাদু, অন্যায়ভাবে প্রাণ নেওয়া, সুদ ভোগ, এতিমের সম্পদ গ্রাস, যুদ্ধের ময়দান থেকে পালানো ও সতী মুমিন নারীর বিরুদ্ধে ব্যভিচারের মিথ্যা অপবাদ থেকে বাঁচতে হবে। এটি বড় গুনাহের পূর্ণ তালিকা নয়।",
        "Sahih al-Bukhari warns against shirk, sorcery, unlawful killing, consuming riba, consuming an orphan’s property, fleeing the battlefield, and falsely accusing chaste believing women of adultery. This is not an exhaustive list of major sins.",
        [
          (
            "সহিহ বুখারি ২৭৬৬ / Sahih al-Bukhari 2766",
            "https://sunnah.com/bukhari:2766",
          ),
          ("কুরআন ৪:৩১ / Quran 4:31", "https://quran.com/4/31"),
        ],
      ),
      (
        "বাবা-মায়ের সঙ্গে দুর্ব্যবহার",
        "Mistreating parents",
        "কুরআন বাবা-মায়ের সঙ্গে সদাচার ও সম্মানজনক কথা বলার নির্দেশ দেয়। হাদিসে তাঁদের সঙ্গে গুরুতর অসদাচারকে বড় গুনাহের মধ্যে গণ্য করা হয়েছে।",
        "The Quran commands kindness and respectful speech toward parents. A hadith counts serious mistreatment of parents among the major sins.",
        [
          ("কুরআন ১৭:২৩ / Quran 17:23", "https://quran.com/17/23"),
          (
            "সহিহ বুখারি ২৬৫৪ / Sahih al-Bukhari 2654",
            "https://sunnah.com/bukhari:2654",
          ),
        ],
      ),
      (
        "যিনা থেকে দূরে থাকা",
        "Staying away from zina",
        "কুরআন যিনার কাছেও যেতে নিষেধ করে। যে পরিস্থিতি ভুলের দিকে টানে তা এড়িয়ে চলুন। ভুল হয়ে গেলে থামুন ও আন্তরিক তওবা করুন।",
        "The Quran warns against approaching unlawful sexual relations. Avoid situations that lead to wrongdoing. If you have sinned, stop and sincerely repent.",
        [
          ("কুরআন ১৭:৩২ / Quran 17:32", "https://quran.com/17/32"),
          ("কুরআন ২৫:৬৮–৭০ / Quran 25:68–70", "https://quran.com/25/68-70"),
        ],
      ),
      (
        "মদ ও জুয়া",
        "Intoxicants and gambling",
        "কুরআনে নেশাদ্রব্য ও জুয়া থেকে দূরে থাকার নির্দেশ আছে। অভ্যাস ছাড়তে কষ্ট হলে বিশ্বস্ত ব্যক্তি এবং প্রয়োজনমতো পেশাদার সহায়তা নিন।",
        "The Quran directs believers to avoid intoxicants and gambling. If stopping is difficult, seek support from someone you trust and professional help if needed.",
        [("কুরআন ৫:৯০–৯১ / Quran 5:90–91", "https://quran.com/5/90-91")],
      ),
    ],
  ),
  (
    id: "minor",
    bn: "সগিরা বা ছোট গুনাহ",
    en: "Minor sins",
    summaryBn: "পার্থক্য বুঝুন, ভুলকে তুচ্ছ ভাববেন না",
    summaryEn: "Understand the difference without dismissing wrongdoing",
    topics: [
      (
        "ছোট-বড় পার্থক্য",
        "Understanding the distinction",
        "কুরআনে বড় গুনাহ থেকে দূরে থাকলে অন্য মন্দ কাজ মোচনের কথা আছে। কোনো নির্দিষ্ট কাজকে কীভাবে শ্রেণিবদ্ধ করা হবে, তাতে আলেমদের মতভেদ থাকতে পারে। ‘ছোট’ বলেই ভুলকে বৈধ বা গুরুত্বহীন ভাববেন না।",
        "The Quran links avoiding major sins to wiping away lesser misdeeds. Scholars may differ on classification in a particular case. A lesser wrong is not thereby permissible or unimportant.",
        [("কুরআন ৪:৩১ / Quran 4:31", "https://quran.com/4/31")],
      ),
      (
        "একই ভুল বারবার হলে",
        "When the same wrong recurs",
        "কুরআন ভুলের পর আল্লাহকে স্মরণ করা, ক্ষমা চাওয়া ও জেনে-শুনে ভুলে অটল না থাকার শিক্ষা দেয়। ভুলটি কোন পরিস্থিতিতে হয় দেখে তা বদলানোর একটি পদক্ষেপ নিন।",
        "The Quran praises remembering Allah, seeking forgiveness and not knowingly persisting. Notice what triggers the repeated wrong and make one concrete change.",
        [("কুরআন ৩:১৩৫ / Quran 3:135", "https://quran.com/3/135")],
      ),
      (
        "নামাজ ও ভালো কাজ",
        "Prayer and good deeds",
        "হাদিসে পাঁচ ওয়াক্ত নামাজ ও এক জুমা থেকে পরের জুমার মধ্যবর্তী গুনাহ মোচনের কথা আছে, যদি কবিরা গুনাহ এড়িয়ে চলা হয়। এ সুসংবাদকে ভুল চালিয়ে যাওয়ার অজুহাত বানাবেন না।",
        "A hadith says the five prayers and one Friday prayer to the next expiate intervening sins when major sins are avoided. This is encouragement, not permission to persist in wrongdoing.",
        [
          (
            "সহিহ মুসলিম ২৩৩ক / Sahih Muslim 233a",
            "https://sunnah.com/muslim:233a",
          ),
          ("কুরআন ১১:১১৪ / Quran 11:114", "https://quran.com/11/114"),
        ],
      ),
    ],
  ),
  (
    id: "speech",
    bn: "কথাবার্তা ও অনলাইন আচরণ",
    en: "Speech and online conduct",
    summaryBn: "গিবত, বিদ্রূপ, মিথ্যা সাক্ষ্য ও গুজব",
    summaryEn: "Backbiting, ridicule, false testimony and rumors",
    topics: [
      (
        "গিবত ও গোপনীয়তা",
        "Backbiting and privacy",
        "কুরআনে গিবত, অমূলক সন্দেহ ও অন্যের গোপন বিষয় খোঁজা থেকে বাঁচতে বলা হয়েছে। গ্রুপ চ্যাটেও কারও অনুপস্থিতিতে তার দোষ ছড়াবেন না।",
        "The Quran warns against backbiting, unwarranted suspicion and spying. Do not circulate someone’s faults behind their back in a group chat either.",
        [("কুরআন ৪৯:১২ / Quran 49:12", "https://quran.com/49/12")],
      ),
      (
        "বিদ্রূপ ও অপমান",
        "Ridicule and insults",
        "কুরআন অন্যকে উপহাস, অপমান ও মন্দ নামে ডাকা নিষেধ করে। মজা করেও কারও মর্যাদা ক্ষুণ্ন করে এমন মন্তব্য এড়িয়ে চলুন।",
        "The Quran forbids ridicule, insults and offensive nicknames. Avoid jokes that demean someone.",
        [("কুরআন ৪৯:১১ / Quran 49:11", "https://quran.com/49/11")],
      ),
      (
        "মিথ্যা সাক্ষ্য ও গুজব",
        "False testimony and rumors",
        "হাদিসে মিথ্যা সাক্ষ্য বড় গুনাহ বলে এসেছে। কারও ক্ষতি এড়াতে কুরআন খবর যাচাই করতে শেখায়। অভিযোগ শেয়ার করার আগে প্রমাণ দেখুন। ভুল খবর ছড়ালে সংশোধন করুন।",
        "A hadith counts false testimony as a major sin. The Quran teaches checking reports to avoid harming others. Verify before sharing an allegation, and correct a false claim you have spread.",
        [
          (
            "সহিহ বুখারি ২৬৫৪ / Sahih al-Bukhari 2654",
            "https://sunnah.com/bukhari:2654",
          ),
          ("কুরআন ৪৯:৬ / Quran 49:6", "https://quran.com/49/6"),
        ],
      ),
    ],
  ),
  (
    id: "rights",
    bn: "মানুষের হক ও লেনদেন",
    en: "People’s rights and dealings",
    summaryBn: "সুদ, এতিমের সম্পদ, ওজন ও আমানত",
    summaryEn: "Riba, orphans’ wealth, measures and trusts",
    topics: [
      (
        "সুদ ও এতিমের সম্পদ",
        "Riba and orphans’ property",
        "কুরআন ব্যবসা ও রিবার পার্থক্য করেছে এবং এতিমের সম্পদ অন্যায়ভাবে নেওয়ার বিরুদ্ধে সতর্ক করেছে। কোনো চুক্তি নিয়ে সন্দেহ হলে তার শর্ত দেখিয়ে যোগ্য আলেমকে জিজ্ঞেস করুন।",
        "The Quran distinguishes lawful trade from riba and warns against taking an orphan’s property. If unsure about a contract, show its terms to a qualified scholar.",
        [
          ("কুরআন ২:২৭৫ / Quran 2:275", "https://quran.com/2/275"),
          ("কুরআন ৪:১০ / Quran 4:10", "https://quran.com/4/10"),
        ],
      ),
      (
        "ওজনে কম দেওয়া ও আমানত",
        "Short measure and entrusted property",
        "নিজের জন্য পুরো মাপ নিয়ে অন্যকে কম দেওয়ার নিন্দা ও আমানত প্রাপকের কাছে ফেরানোর নির্দেশ কুরআনে আছে। হিসাবে বা মাপে কম দিলে ঠিক করুন।",
        "The Quran condemns taking full measure for oneself while giving less to others, and orders trusts to be returned. Correct any shortfall in measure or accounting.",
        [
          ("কুরআন ৮৩:১–৩ / Quran 83:1–3", "https://quran.com/83/1-3"),
          ("কুরআন ৪:৫৮ / Quran 4:58", "https://quran.com/4/58"),
        ],
      ),
      (
        "কারও হক নষ্ট হলে",
        "When someone’s rights were harmed",
        "কারও মর্যাদা বা সম্পদের হক নষ্ট করলে তা সংশোধন করুন। প্রাপ্য ফিরিয়ে দিন ও যথাসম্ভব ক্ষতি পূরণ করুন। পরিস্থিতি জটিল হলে কীভাবে ক্ষমা চাইবেন, সে বিষয়ে যোগ্য আলেমের পরামর্শ নিন।",
        "When someone’s dignity or property was wronged, make amends. Restore what is owed and repair harm where possible. Ask a qualified scholar how best to seek pardon in a difficult case.",
        [
          (
            "সহিহ বুখারি ২৪৪৯ / Sahih al-Bukhari 2449",
            "https://sunnah.com/bukhari:2449",
          ),
          (
            "সহিহ মুসলিম ২৫৮১ / Sahih Muslim 2581",
            "https://sunnah.com/muslim:2581",
          ),
        ],
      ),
    ],
  ),
  (
    id: "repent",
    bn: "তওবা ও সংশোধন",
    en: "Repentance and making amends",
    summaryBn: "আশা রাখুন, ভুল ছাড়ুন, হক ফিরিয়ে দিন",
    summaryEn: "Keep hope, stop wrongdoing and restore rights",
    topics: [
      (
        "ক্ষমার আশা রাখুন",
        "Keep hope in forgiveness",
        "নিজের ওপর জুলুম করলেও আল্লাহর রহমত থেকে নিরাশ হতে কুরআন নিষেধ করেছে। বড় ভুলের পরও তওবা করে আচরণ বদলান ও ভালো কাজ শুরু করুন।",
        "The Quran tells people who have wronged themselves not to despair of Allah’s mercy. Even after grave wrongdoing, repent, change your conduct and begin doing good.",
        [
          ("কুরআন ৩৯:৫৩ / Quran 39:53", "https://quran.com/39/53"),
          ("কুরআন ২৫:৬৮–৭০ / Quran 25:68–70", "https://quran.com/25/68-70"),
        ],
      ),
      (
        "আন্তরিক তওবার ধাপ",
        "Sincere repentance in practice",
        "ভুলটি থামান, অনুতপ্ত হয়ে ক্ষমা চান এবং ফিরে না যাওয়ার সিদ্ধান্ত নিন। অন্যের হক নষ্ট হলে তা ফেরত দিন বা যথাসম্ভব ক্ষতি ঠিক করুন।",
        "Stop the wrong, regret it, ask Allah for forgiveness, and resolve not to return to it. Restore anyone’s rights that you harmed or repair the damage as far as possible.",
        [
          ("কুরআন ৬৬:৮ / Quran 66:8", "https://quran.com/66/8"),
          ("কুরআন ৩:১৩৫ / Quran 3:135", "https://quran.com/3/135"),
          (
            "সহিহ বুখারি ২৪৪৯ / Sahih al-Bukhari 2449",
            "https://sunnah.com/bukhari:2449",
          ),
        ],
      ),
    ],
  ),
];
