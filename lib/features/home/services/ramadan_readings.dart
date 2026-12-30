import 'special_day_reading.dart';

// Full texts copied verbatim from the bundled QuranEnc mushaf.
// Bengali: Dr Abu Bakr Muhammad Zakaria 1.1.1. English: Saheeh International 1.1.2.
// Summaries are separate editorial context, not translations.
SpecialAyah? ramadanAyah(int day) =>
    day >= 1 && day <= ramadanReadings.length ? ramadanReadings[day - 1] : null;
const ramadanReadings = <SpecialAyah>[
  (
    surah: 2,
    verse: 183,
    nameBn: "আল বাকারা",
    arabic:
        "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ كُتِبَ عَلَيۡكُمُ ٱلصِّيَامُ كَمَا كُتِبَ عَلَى ٱلَّذِينَ مِن قَبۡلِكُمۡ لَعَلَّكُمۡ تَتَّقُونَ",
    meaningBn:
        "হে মুমিনগণ ! তোমাদের জন্য সিয়ামের [১] বিধান দেয়া হল, যেমন বিধান তোমাদের পূর্ববর্তীদেরকে দেয়া হয়েছিল [২] , যাতে তোমরা তাকওয়ার অধিকারী হতে পার [৩]।",
    meaningEn:
        "O you who have believed, decreed upon you is fasting as it was decreed upon those before you that you may become righteous -",
    summaryBn:
        "রোজার বিধান জানিয়ে এখানে তার উদ্দেশ্য হিসেবে তাকওয়ার কথা বলা হয়েছে।",
    summaryEn:
        "The command to fast is linked to its purpose, growing in mindfulness of Allah.",
  ),
  (
    surah: 2,
    verse: 185,
    nameBn: "আল বাকারা",
    arabic:
        "شَهۡرُ رَمَضَانَ ٱلَّذِيٓ أُنزِلَ فِيهِ ٱلۡقُرۡءَانُ هُدٗى لِّلنَّاسِ وَبَيِّنَٰتٖ مِّنَ ٱلۡهُدَىٰ وَٱلۡفُرۡقَانِۚ فَمَن شَهِدَ مِنكُمُ ٱلشَّهۡرَ فَلۡيَصُمۡهُۖ وَمَن كَانَ مَرِيضًا أَوۡ عَلَىٰ سَفَرٖ فَعِدَّةٞ مِّنۡ أَيَّامٍ أُخَرَۗ يُرِيدُ ٱللَّهُ بِكُمُ ٱلۡيُسۡرَ وَلَا يُرِيدُ بِكُمُ ٱلۡعُسۡرَ وَلِتُكۡمِلُواْ ٱلۡعِدَّةَ وَلِتُكَبِّرُواْ ٱللَّهَ عَلَىٰ مَا هَدَىٰكُمۡ وَلَعَلَّكُمۡ تَشۡكُرُونَ",
    meaningBn:
        "রমাদান মাস, এতে কুরআন নাযিল করা হয়েছে মানুষের হেদায়াতের জন্য এবং হিদায়াতের স্পষ্ট নিদর্শন ও সত্যাসত্যের পার্থক্যকারীরূপে। কাজেই তোমাদের মধ্যে যে এ মাস পাবে সে যেন এ মাসে সিয়াম পালন করে [১]। তবে তোমাদের কেউ অসুস্থ থাকলে বা সফরে থাকলে অন্য দিনগুলোতে এ সংখ্যা পূরণ করবে [২]। আল্লাহ্‌ তোমাদের জন্য সহজ চান এবং তোমাদের জন্য কষ্ট চান না। আর যাতে তোমরা সংখ্যা পূর্ণ কর এবং তিনি তোমাদেরকে যে হিদায়াত দিয়েছেন সে জন্য তোমরা আল্লাহ্‌র মহিমা ঘোষণা কর এবং যাতে তোমরা কৃতজ্ঞতা প্রকাশ কর।",
    meaningEn:
        "The month of Ramaḍān [is that] in which was revealed the Qur’ān, a guidance for the people and clear proofs of guidance and criterion. So whoever sights [the crescent of] the month,[66] let him fast it; and whoever is ill or on a journey - then an equal number of other days. Allāh intends for you ease and does not intend for you hardship and [wants] for you to complete the period and to glorify Allāh for that [to] which He has guided you; and perhaps you will be grateful.",
    summaryBn:
        "রমজানে কুরআন নাজিলের কথা বলার পর অসুস্থ ও মুসাফিরের জন্য সহজতার বিধান এসেছে।",
    summaryEn:
        "The verse connects Ramadan with the revelation of the Quran and explains the concession for illness and travel.",
  ),
  (
    surah: 2,
    verse: 186,
    nameBn: "আল বাকারা",
    arabic:
        "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌۖ أُجِيبُ دَعۡوَةَ ٱلدَّاعِ إِذَا دَعَانِۖ فَلۡيَسۡتَجِيبُواْ لِي وَلۡيُؤۡمِنُواْ بِي لَعَلَّهُمۡ يَرۡشُدُونَ",
    meaningBn:
        "আর আমার বান্দা যখন আমার সম্পর্কে আপনাকে জিজ্ঞেস করে, (তখন বলে দিন যে) নিশ্চয় আমি অতি নিকটে। আহবানকারী যখন আমাকে আহবান করে আমি তার আহবানে সাড়া দেই। কাজেই তারাও আমার ডাকে সাড়া দিক এবং আমার প্রতি ঈমান আনুক, যাতে তারা সঠিক পথে চলতে পারে [১]।",
    meaningEn:
        "And when My servants ask you, [O Muḥammad], concerning Me - indeed I am near. I respond to the invocation of the supplicant when he calls upon Me. So let them respond to Me [by obedience] and believe in Me that they may be [rightly] guided.",
    summaryBn: "রোজার বিধানের মাঝখানে আল্লাহর নৈকট্য ও দোয়ার জবাবের কথা এসেছে।",
    summaryEn:
        "Between verses about fasting, Allah speaks of His nearness and His response to prayer.",
  ),
  (
    surah: 2,
    verse: 187,
    nameBn: "আল বাকারা",
    arabic:
        "أُحِلَّ لَكُمۡ لَيۡلَةَ ٱلصِّيَامِ ٱلرَّفَثُ إِلَىٰ نِسَآئِكُمۡۚ هُنَّ لِبَاسٞ لَّكُمۡ وَأَنتُمۡ لِبَاسٞ لَّهُنَّۗ عَلِمَ ٱللَّهُ أَنَّكُمۡ كُنتُمۡ تَخۡتَانُونَ أَنفُسَكُمۡ فَتَابَ عَلَيۡكُمۡ وَعَفَا عَنكُمۡۖ فَٱلۡـَٰٔنَ بَٰشِرُوهُنَّ وَٱبۡتَغُواْ مَا كَتَبَ ٱللَّهُ لَكُمۡۚ وَكُلُواْ وَٱشۡرَبُواْ حَتَّىٰ يَتَبَيَّنَ لَكُمُ ٱلۡخَيۡطُ ٱلۡأَبۡيَضُ مِنَ ٱلۡخَيۡطِ ٱلۡأَسۡوَدِ مِنَ ٱلۡفَجۡرِۖ ثُمَّ أَتِمُّواْ ٱلصِّيَامَ إِلَى ٱلَّيۡلِۚ وَلَا تُبَٰشِرُوهُنَّ وَأَنتُمۡ عَٰكِفُونَ فِي ٱلۡمَسَٰجِدِۗ تِلۡكَ حُدُودُ ٱللَّهِ فَلَا تَقۡرَبُوهَاۗ كَذَٰلِكَ يُبَيِّنُ ٱللَّهُ ءَايَٰتِهِۦ لِلنَّاسِ لَعَلَّهُمۡ يَتَّقُونَ",
    meaningBn:
        "সিয়ামের রাতে তোমাদের জন্য স্ত্রী-সম্ভোগ বৈধ করা হয়েছে [১]। তারা তোমাদের পোষাকস্বরূপ এবং তোমরাও তাদের পোষাকস্বরূপ। আল্লাহ্‌ জানেন যে, তোমরা নিজদের সাথে খিয়ানত করছিলে। সুতরাং তিনি তোমাদের তওবা কবুল করেছেন এবং তোমাদেরকে মার্জনা করেছেন। কাজেই এখন তোমরা তাদের সাথে সংগত হও এবং আল্লাহ্‌ যা তোমাদের জন্য বিধিবদ্ধ করেছেন তা কামনা কর। আর তোমরা পানাহার কর যতক্ষণ রাতের কালোরেখা থেকে উষার সাদা রেখা স্পষ্টরূপে তোমাদের নিকট প্রকাশ না হয় [২]। তারপর রাতের আগমন পর্যন্ত সিয়াম পূর্ণ কর। আর তোমরা মসজিদে ইতিকাফরত [৩] অবস্থায় তাদের সাথে সংগত হয়ো না। এগুলো আল্লাহ্‌র সীমারেখা। কাজেই এগুলোর নিকটবতী হয়ো না [৪]। এভাবে আল্লাহ্‌ তাঁর আয়াতসমূহ মানুষদের জন্য সুস্পষ্টভাবে ব্যক্ত করেন, যাতে তারা তাকওয়ার অধিকারী হতে পারে।",
    meaningEn:
        "It has been made permissible for you the night preceding fasting to go to your wives [for sexual relations]. They are a clothing for you and you are a clothing[67] for them. Allāh knows that you used to deceive yourselves,[68] so He accepted your repentance and forgave you. So now, have relations with them and seek that which Allāh has decreed for you [i.e., offspring]. And eat and drink until the white thread of dawn becomes distinct to you from the black thread [of night]. Then complete the fast until the night [i.e., sunset]. And do not have relations with them as long as you are staying for worship in the mosques. These are the limits [set by] Allāh, so do not approach them. Thus does Allāh make clear His verses [i.e., ordinances] to the people that they may become righteous.",
    summaryBn:
        "এখানে রোজার রাতের বিধান, ভোর থেকে রাত পর্যন্ত রোজা এবং ইতিকাফের সীমারেখা এসেছে।",
    summaryEn:
        "This verse sets out the limits of fasting, what is permitted at night and the rule for retreat in a mosque.",
  ),
  (
    surah: 1,
    verse: 5,
    nameBn: "আল ফাতিহা",
    arabic: "إِيَّاكَ نَعۡبُدُ وَإِيَّاكَ نَسۡتَعِينُ",
    meaningBn:
        "আমরা শুধু আপনারই ‘ইবাদাত [১] করি [২], এবং শুধু আপনারই সাহায্য প্রার্থনা করি [৩],",
    meaningEn: "It is You we worship and You we ask for help.",
    summaryBn: "আল্লাহর প্রশংসার পর বান্দা সরাসরি তাঁর কাছে সাহায্য চান।",
    summaryEn:
        "After praising Allah, the worshipper addresses Him directly and asks for help.",
  ),
  (
    surah: 1,
    verse: 6,
    nameBn: "আল ফাতিহা",
    arabic: "ٱهۡدِنَا ٱلصِّرَٰطَ ٱلۡمُسۡتَقِيمَ",
    meaningBn: "আমাদেরকে সরল পথের হিদায়াত দিন [১]",
    meaningEn: "Guide us to the straight path -",
    summaryBn: "সাহায্য চাওয়ার পর এখানে সরল পথের দিশা চাওয়া হয়েছে।",
    summaryEn: "The request for help is followed by a prayer for guidance.",
  ),
  (
    surah: 2,
    verse: 152,
    nameBn: "আল বাকারা",
    arabic: "فَٱذۡكُرُونِيٓ أَذۡكُرۡكُمۡ وَٱشۡكُرُواْ لِي وَلَا تَكۡفُرُونِ",
    meaningBn:
        "কাজেই তোমরা আমাকে স্মরণ করো [১], আমিও তোমাদেরকে স্মরণ করব। আর তোমরা আমার প্রতি কৃতজ্ঞ হও এবং অকৃতজ্ঞ হয়ে না।",
    meaningEn:
        "So remember Me; I will remember you. And be grateful to Me and do not deny Me.",
    summaryBn:
        "নিয়ামতের কথা স্মরণ করিয়ে দেওয়ার পর আল্লাহর স্মরণ ও কৃতজ্ঞতার আহ্বান এসেছে।",
    summaryEn:
        "The reminder of Allah’s gifts leads into a call to remember Him and give thanks.",
  ),
  (
    surah: 2,
    verse: 153,
    nameBn: "আল বাকারা",
    arabic:
        "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱسۡتَعِينُواْ بِٱلصَّبۡرِ وَٱلصَّلَوٰةِۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّٰبِرِينَ",
    meaningBn:
        "হে ঈমানদারগণ ! তোমরা সাহায্য চাও সবর [১] ও সালাতের মাধ্যমে। নিশ্চয় আল্লাহ্‌ সবরকারীদের সাথে আছেন [২]।",
    meaningEn:
        "O you who have believed, seek help through patience and prayer. Indeed, Allāh is with the patient.",
    summaryBn:
        "পরের আয়াতগুলোতে পরীক্ষার কথা আসার আগে ধৈর্য ও সালাতের মাধ্যমে সাহায্য চাইতে বলা হয়েছে।",
    summaryEn:
        "Before describing trials, the passage tells believers to seek help through patience and prayer.",
  ),
  (
    surah: 2,
    verse: 201,
    nameBn: "আল বাকারা",
    arabic:
        "وَمِنۡهُم مَّن يَقُولُ رَبَّنَآ ءَاتِنَا فِي ٱلدُّنۡيَا حَسَنَةٗ وَفِي ٱلۡأٓخِرَةِ حَسَنَةٗ وَقِنَا عَذَابَ ٱلنَّارِ",
    meaningBn:
        "আর তাদের মধ্যে যারা বলে, ‘হে আমাদের রব! আমাদেরকে দুনিয়াতে কল্যাণ দিন এবং আখেরাতেও কল্যাণ দিন এবং আমাদেরকে আগুনের শাস্তি থেকে রক্ষা করুন [১]।’",
    meaningEn:
        "But among them is he who says, \"Our Lord, give us in this world [that which is] good and in the Hereafter [that which is] good and protect us from the punishment of the Fire.\"",
    summaryBn:
        "হজের আলোচনায় শুধু দুনিয়া চাওয়ার বিপরীতে দুই জীবনের কল্যাণ চাওয়ার দোয়া এসেছে।",
    summaryEn:
        "In a passage about Hajj, this prayer contrasts with asking only for worldly gain.",
  ),
  (
    surah: 2,
    verse: 261,
    nameBn: "আল বাকারা",
    arabic:
        "مَّثَلُ ٱلَّذِينَ يُنفِقُونَ أَمۡوَٰلَهُمۡ فِي سَبِيلِ ٱللَّهِ كَمَثَلِ حَبَّةٍ أَنۢبَتَتۡ سَبۡعَ سَنَابِلَ فِي كُلِّ سُنۢبُلَةٖ مِّاْئَةُ حَبَّةٖۗ وَٱللَّهُ يُضَٰعِفُ لِمَن يَشَآءُۚ وَٱللَّهُ وَٰسِعٌ عَلِيمٌ",
    meaningBn:
        "যারা নিজেদের ধন সম্পদ আল্লাহ্‌র পথে ব্যয় করে তাদের উপমা একটি বীজের মত, যা সাতটি শীষ উৎপাদন করে, প্রত্যেক শীষে একশ শস্যদানা। আর আল্লাহ্‌ যাকে ইচ্ছে বহুগুণে বৃদ্ধি করে দেন। আর আল্লাহ্‌ সর্বব্যাপী- প্রাচুর্যময়, সর্বজ্ঞ [১]।",
    meaningEn:
        "The example of those who spend their wealth in the way of Allāh is like a seed [of grain] which grows seven spikes; in each spike is a hundred grains. And Allāh multiplies [His reward] for whom He wills. And Allāh is all-Encompassing and Knowing.",
    summaryBn:
        "আল্লাহর পথে ব্যয়ের প্রতিদান বোঝাতে শস্যবীজের উদাহরণ দেওয়া হয়েছে।",
    summaryEn:
        "A grain producing many ears illustrates the reward of giving in Allah’s cause.",
  ),
  (
    surah: 2,
    verse: 286,
    nameBn: "আল বাকারা",
    arabic:
        "لَا يُكَلِّفُ ٱللَّهُ نَفۡسًا إِلَّا وُسۡعَهَاۚ لَهَا مَا كَسَبَتۡ وَعَلَيۡهَا مَا ٱكۡتَسَبَتۡۗ رَبَّنَا لَا تُؤَاخِذۡنَآ إِن نَّسِينَآ أَوۡ أَخۡطَأۡنَاۚ رَبَّنَا وَلَا تَحۡمِلۡ عَلَيۡنَآ إِصۡرٗا كَمَا حَمَلۡتَهُۥ عَلَى ٱلَّذِينَ مِن قَبۡلِنَاۚ رَبَّنَا وَلَا تُحَمِّلۡنَا مَا لَا طَاقَةَ لَنَا بِهِۦۖ وَٱعۡفُ عَنَّا وَٱغۡفِرۡ لَنَا وَٱرۡحَمۡنَآۚ أَنتَ مَوۡلَىٰنَا فَٱنصُرۡنَا عَلَى ٱلۡقَوۡمِ ٱلۡكَٰفِرِينَ",
    meaningBn:
        "আল্লাহ্‌ কারও উপর এমন কোনো দায়িত্ব চাপিয়ে দেন না যা তার সাধ্যাতীত [১]। সে ভাল যা উপার্জন করে তার প্রতিফল তারই, আর মন্দ যা কামাই করে তার প্রতিফল তার উপরই বর্তায়। ‘হে আমাদের রব! যদি আমরা বিস্মৃত হই অথবা ভুল করি তবে আপনি আমাদেরকে পাকড়াও করবেন না। হে আমাদের রব! আমাদের পূর্ববর্তীগণের উপর যেমন বোঝা চাপিয়ে দিয়েছিলেন আমাদের উপর তেমন বোঝা চাপিয়ে দিবেন না। হে আমাদের রব! আপনি আমাদেরকে এমন কিছু বহন করাবেন না যার সামর্থ আমাদের নেই। আর আপনি আমাদের পাপ মোচন করুন, আমাদেরকে ক্ষমা করুন, আমাদের প্রতি দয়া করুন, আপনি আমাদের অভিভাবক। অতএব, কাফির সম্প্রদায়ের বিরুদ্ধে আমাদেরকে সাহায্য করুন [২]।’",
    meaningEn:
        "Allāh does not charge a soul except [with that within] its capacity. It will have [the consequence of] what [good] it has gained, and it will bear [the consequence of] what [evil] it has earned. \"Our Lord, do not impose blame upon us if we have forgotten or erred. Our Lord, and lay not upon us a burden like that which You laid upon those before us. Our Lord, and burden us not with that which we have no ability to bear. And pardon us; and forgive us; and have mercy upon us. You are our protector, so give us victory over the disbelieving people.\"[111]",
    summaryBn:
        "সূরার শেষ আয়াতে দায়িত্বের সঙ্গে ক্ষমা, দয়া ও সাহায্যের দোয়া এসেছে।",
    summaryEn:
        "The closing verse pairs personal responsibility with prayers for pardon, mercy and help.",
  ),
  (
    surah: 3,
    verse: 8,
    nameBn: "আল ইমরান",
    arabic:
        "رَبَّنَا لَا تُزِغۡ قُلُوبَنَا بَعۡدَ إِذۡ هَدَيۡتَنَا وَهَبۡ لَنَا مِن لَّدُنكَ رَحۡمَةًۚ إِنَّكَ أَنتَ ٱلۡوَهَّابُ",
    meaningBn:
        "‘হে আমাদের রব! সরল পথ দেয়ার পর আপনি আমাদের অন্তরসমূহকে সত্য লঙ্ঘনপ্রবণ করবেন না। আর আপনার কাছ থেকে আমাদেরকে করুণা দান করুন, নিশ্চয়ই আপনি মহাদাতা।’",
    meaningEn:
        "[Who say], \"Our Lord, let not our hearts deviate after You have guided us and grant us from Yourself mercy. Indeed, You are the Bestower.[117]",
    summaryBn:
        "আগের আয়াতে জ্ঞানে সুদৃঢ় ব্যক্তিদের কথা এসেছে। এখানে হিদায়াতের ওপর স্থির থাকার দোয়া।",
    summaryEn:
        "After describing those firmly grounded in knowledge, the passage gives a prayer for steadfast hearts.",
  ),
  (
    surah: 3,
    verse: 134,
    nameBn: "আল ইমরান",
    arabic:
        "ٱلَّذِينَ يُنفِقُونَ فِي ٱلسَّرَّآءِ وَٱلضَّرَّآءِ وَٱلۡكَٰظِمِينَ ٱلۡغَيۡظَ وَٱلۡعَافِينَ عَنِ ٱلنَّاسِۗ وَٱللَّهُ يُحِبُّ ٱلۡمُحۡسِنِينَ",
    meaningBn:
        "যারা সচ্ছল ও অসচ্ছল অবস্থায় ব্যয় [১] করে, যারা ক্রোধ সংবরণকারী [২] এবং মানুষের প্রতি ক্ষমাশীল; আর আল্লাহ মুহ্‌সিনদেরকে ভালবাসেন;",
    meaningEn:
        "Who spend [in the cause of Allāh] during ease and hardship and who restrain anger and who pardon the people - and Allāh loves the doers of good;",
    summaryBn: "মুত্তাকিদের পরিচয়ে দান, রাগ সংবরণ ও ক্ষমার কথা পাশাপাশি এসেছে।",
    summaryEn:
        "The qualities of the mindful include giving, restraining anger and forgiving others.",
  ),
  (
    surah: 5,
    verse: 2,
    nameBn: "আল মায়িদা",
    arabic:
        "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ لَا تُحِلُّواْ شَعَٰٓئِرَ ٱللَّهِ وَلَا ٱلشَّهۡرَ ٱلۡحَرَامَ وَلَا ٱلۡهَدۡيَ وَلَا ٱلۡقَلَٰٓئِدَ وَلَآ ءَآمِّينَ ٱلۡبَيۡتَ ٱلۡحَرَامَ يَبۡتَغُونَ فَضۡلٗا مِّن رَّبِّهِمۡ وَرِضۡوَٰنٗاۚ وَإِذَا حَلَلۡتُمۡ فَٱصۡطَادُواْۚ وَلَا يَجۡرِمَنَّكُمۡ شَنَـَٔانُ قَوۡمٍ أَن صَدُّوكُمۡ عَنِ ٱلۡمَسۡجِدِ ٱلۡحَرَامِ أَن تَعۡتَدُواْۘ وَتَعَاوَنُواْ عَلَى ٱلۡبِرِّ وَٱلتَّقۡوَىٰۖ وَلَا تَعَاوَنُواْ عَلَى ٱلۡإِثۡمِ وَٱلۡعُدۡوَٰنِۚ وَٱتَّقُواْ ٱللَّهَۖ إِنَّ ٱللَّهَ شَدِيدُ ٱلۡعِقَابِ",
    meaningBn:
        "হে মুমিনগণ! তোমরা আল্লাহর নিদর্শনসমূহ [১], পবিত্র মাস, কুরবানীর জন্য কা’বায় পাঠানো পশু, গলায় পরান চিহ্নবিশিষ্ট পশু এবং নিজ রবের অনুগ্রহ ও সন্তোষলাভের আশায় পবিত্র ঘর অভিমুখে যাত্রীদেরকে বৈধ মনে করবে না [২]। আর যখন তোমরা ইহরামমুক্ত হবে তখন শিকার করতে পার [৩]। তোমাদেরকে মস্‌জিদুল হালামে প্রবেশে বাঁধা দেয়ার কারণে কোনো সম্প্রদায়ের প্রতি বিদ্বেষ তোমাদেরকে যেন কখনই সীমালঙ্ঘনে প্ররোচিত না করে [৪]। নেককাজ ও তাকওয়ায় তোমরা পরস্পর সাহায্য করবে [৫] এবং পাপ ও সীমালংঘনে একে অন্যের সাহায্য করবে না। আর আল্লাহর তাকওয়া অবলম্বন কর। নিশ্চয় আল্লাহ শাস্তিদানে কঠোর।",
    meaningEn:
        "O you who have believed, do not violate the rites of Allāh or [the sanctity of] the sacred month or [neglect the marking of] the sacrificial animals and garlanding [them] or [violate the safety of] those coming to the Sacred House seeking bounty from their Lord and [His] approval. But when you come out of iḥrām, then [you may] hunt. And do not let the hatred of a people for having obstructed you from al-Masjid al-Ḥarām lead you to transgress. And cooperate in righteousness and piety, but do not cooperate in sin and aggression. And fear Allāh; indeed, Allāh is severe in penalty.",
    summaryBn:
        "পবিত্র নিদর্শনের সম্মান ও শত্রুতার মধ্যেও সীমা রক্ষার প্রসঙ্গে সৎকাজে সহযোগিতার নির্দেশ এসেছে।",
    summaryEn:
        "Respect for sacred rites and restraint toward adversaries frame the call to cooperate in goodness.",
  ),
  (
    surah: 13,
    verse: 28,
    nameBn: "আর-রাদ",
    arabic:
        "ٱلَّذِينَ ءَامَنُواْ وَتَطۡمَئِنُّ قُلُوبُهُم بِذِكۡرِ ٱللَّهِۗ أَلَا بِذِكۡرِ ٱللَّهِ تَطۡمَئِنُّ ٱلۡقُلُوبُ",
    meaningBn:
        "‘যারা ঈমান আনে [১] এবং আল্লাহ্‌র স্মরণে যাদের মন প্রশান্ত হয়; জেনে রাখ, আল্লাহ্‌র স্মরণেই মন প্রশান্ত হয় [২];",
    meaningEn:
        "Those who have believed and whose hearts are assured by the remembrance of Allāh. Unquestionably, by the remembrance of Allāh hearts are assured.\"",
    summaryBn:
        "আগের আয়াতে আল্লাহমুখী হওয়ার কথা এসেছে। এখানে মুমিনের অন্তরের প্রশান্তির কথা বলা হয়েছে।",
    summaryEn:
        "The passage moves from turning to Allah to the peace believers find in remembering Him.",
  ),
  (
    surah: 14,
    verse: 7,
    nameBn: "ইবরাহীম",
    arabic:
        "وَإِذۡ تَأَذَّنَ رَبُّكُمۡ لَئِن شَكَرۡتُمۡ لَأَزِيدَنَّكُمۡۖ وَلَئِن كَفَرۡتُمۡ إِنَّ عَذَابِي لَشَدِيدٞ",
    meaningBn:
        "আর স্মরণ করুন, যখন তোমাদের রব ঘোষণা করেন, তোমরা কৃতজ্ঞ হলে অবশ্যই আমি তোমাদেরকে আরো বেশী দেব আর অকৃতজ্ঞ হলে নিশ্চয় আমার শাস্তি তো কঠোর [১]।’",
    meaningEn:
        "And [remember] when your Lord proclaimed, 'If you are grateful, I will surely increase you [in favor]; but if you deny, indeed, My punishment is severe.'\"",
    summaryBn:
        "মূসা (আ.) তাঁর জাতিকে আল্লাহর অনুগ্রহ স্মরণ করিয়ে দেওয়ার পর কৃতজ্ঞতার কথা এসেছে।",
    summaryEn:
        "Moses reminds his people of deliverance before recounting the promise concerning gratitude.",
  ),
  (
    surah: 14,
    verse: 40,
    nameBn: "ইবরাহীম",
    arabic:
        "رَبِّ ٱجۡعَلۡنِي مُقِيمَ ٱلصَّلَوٰةِ وَمِن ذُرِّيَّتِيۚ رَبَّنَا وَتَقَبَّلۡ دُعَآءِ",
    meaningBn:
        "‘হে আমার রব! আমাকে সালাত কয়েমকারী করুন এবং আমার বংশধরদের মধ্য হতেও। হে আমাদের রব! আর আমার দো’আ কবূল করুন [১]।",
    meaningEn:
        "My Lord, make me an establisher of prayer, and [many] from my descendants. Our Lord, and accept my supplication.",
    summaryBn: "ইবরাহিম (আ.) নিজের ও বংশধরদের সালাতের জন্য দোয়া করেছেন।",
    summaryEn:
        "In this prayer, Abraham asks for steadfastness in prayer for himself and his descendants.",
  ),
  (
    surah: 16,
    verse: 90,
    nameBn: "আন-নাহল",
    arabic:
        "۞ إِنَّ ٱللَّهَ يَأۡمُرُ بِٱلۡعَدۡلِ وَٱلۡإِحۡسَٰنِ وَإِيتَآيِٕ ذِي ٱلۡقُرۡبَىٰ وَيَنۡهَىٰ عَنِ ٱلۡفَحۡشَآءِ وَٱلۡمُنكَرِ وَٱلۡبَغۡيِۚ يَعِظُكُمۡ لَعَلَّكُمۡ تَذَكَّرُونَ",
    meaningBn:
        "নিশ্চয় আল্লাহ্‌ আদল (ন্যায়পরায়ণতা) [১], ইহসান (সদাচরণ) [২] ও আত্মীয়-স্বজনকে দানের [৩] নির্দেশ দেন [৪] এবং তিনি অশ্লীলতা [৫], অসৎকাজ [৬] ও সীমালঙ্ঘন [৭] থেকে নিষেধ করেন; তিনি তোমাদেরকে উপদেশ দেন যাতে তোমরা শিক্ষা গ্রহণ কর।",
    meaningEn:
        "Indeed, Allāh orders justice and good conduct and giving [help] to relatives and forbids immorality and bad conduct and oppression. He admonishes you that perhaps you will be reminded.",
    summaryBn:
        "ন্যায় ও সদাচরণের আদেশের সঙ্গেই অন্যায় ও সীমালঙ্ঘন থেকে নিষেধ করা হয়েছে।",
    summaryEn:
        "The command to act justly and generously comes with a warning against wrongdoing and oppression.",
  ),
  (
    surah: 17,
    verse: 23,
    nameBn: "আল- ইসরা",
    arabic:
        "۞ وَقَضَىٰ رَبُّكَ أَلَّا تَعۡبُدُوٓاْ إِلَّآ إِيَّاهُ وَبِٱلۡوَٰلِدَيۡنِ إِحۡسَٰنًاۚ إِمَّا يَبۡلُغَنَّ عِندَكَ ٱلۡكِبَرَ أَحَدُهُمَآ أَوۡ كِلَاهُمَا فَلَا تَقُل لَّهُمَآ أُفّٖ وَلَا تَنۡهَرۡهُمَا وَقُل لَّهُمَا قَوۡلٗا كَرِيمٗا",
    meaningBn:
        "আর আপনার রব আদেশ দিয়েছেন তিনি ছাড়া অন্য কারো 'ইবাদাত না করতে [১] ও পিতা-মাতার প্রতি সদ্ব্যবহার করতে [২]। তারা একজন বা উভয়ই তোমার জীবদ্দশায় বার্ধক্যে উপনীত হলে তাদেরকে 'উফ' বল না এবং তাদেরকে ধমক দিও না [৩]; তাদের সাথে সম্মানসূচক কথা বল [৪]।",
    meaningEn:
        "And your Lord has decreed that you worship not except Him, and to parents, good treatment. Whether one or both of them reach old age [while] with you, say not to them [so much as], \"uff,\"[735] and do not repel them but speak to them a noble word.",
    summaryBn:
        "আল্লাহর ইবাদতের নির্দেশের সঙ্গেই বৃদ্ধ মা-বাবার প্রতি কথাবার্তার আদব এসেছে।",
    summaryEn:
        "The command to worship Allah alone is followed by guidance on speaking to ageing parents.",
  ),
  (
    surah: 17,
    verse: 24,
    nameBn: "আল- ইসরা",
    arabic:
        "وَٱخۡفِضۡ لَهُمَا جَنَاحَ ٱلذُّلِّ مِنَ ٱلرَّحۡمَةِ وَقُل رَّبِّ ٱرۡحَمۡهُمَا كَمَا رَبَّيَانِي صَغِيرٗا",
    meaningBn:
        "আর মমতাবশে তাদের প্রতি নম্রতার পক্ষপুট অবনমিত কর [১] এবং বল, ‘হে আমার রব! তাঁদের প্রতি দয়া করুন যেভাবে শৈশবে তাঁরা আমাকে প্রতিপালন করেছিলেন [২]।’",
    meaningEn:
        "And lower to them the wing of humility out of mercy and say, \"My Lord, have mercy upon them as they brought me up [when I was] small.\"",
    summaryBn:
        "মা-বাবার সঙ্গে সম্মানজনক কথার পর তাঁদের জন্য দোয়া শেখানো হয়েছে।",
    summaryEn:
        "After teaching respectful speech, the passage gives a prayer for parents.",
  ),
  (
    surah: 20,
    verse: 114,
    nameBn: "ত্বা-হা",
    arabic:
        "فَتَعَٰلَى ٱللَّهُ ٱلۡمَلِكُ ٱلۡحَقُّۗ وَلَا تَعۡجَلۡ بِٱلۡقُرۡءَانِ مِن قَبۡلِ أَن يُقۡضَىٰٓ إِلَيۡكَ وَحۡيُهُۥۖ وَقُل رَّبِّ زِدۡنِي عِلۡمٗا",
    meaningBn:
        "সুতরাং প্রকৃত মালিক আল্লাহ্ অতি মহান সর্বোচ্চ সত্ত্বা [১]। আর আপনার প্রতি আল্লাহর ওহী সম্পূর্ণ হওয়ার আগে আপনি কুরআন পাঠে তাড়াহুড়া করবেন না এবং বলুন, ‘হে আমার রব! আমাকে জ্ঞানে সমৃদ্ধ করুন।",
    meaningEn:
        "So high [above all] is Allāh, the Sovereign,[861] the Truth.[862] And, [O Muḥammad], do not hasten with [recitation of] the Qur’ān before its revelation is completed to you, and say, \"My Lord, increase me in knowledge.\"",
    summaryBn:
        "ওহি গ্রহণে তাড়াহুড়া না করার নির্দেশের সঙ্গে জ্ঞান বৃদ্ধির দোয়া এসেছে।",
    summaryEn:
        "The instruction to wait for revelation is paired with a prayer for more knowledge.",
  ),
  (
    surah: 25,
    verse: 63,
    nameBn: "আল-ফোরকান",
    arabic:
        "وَعِبَادُ ٱلرَّحۡمَٰنِ ٱلَّذِينَ يَمۡشُونَ عَلَى ٱلۡأَرۡضِ هَوۡنٗا وَإِذَا خَاطَبَهُمُ ٱلۡجَٰهِلُونَ قَالُواْ سَلَٰمٗا",
    meaningBn:
        "আর ‘রাহমান’ -এর বান্দা তারাই, যারা যমীনে অত্যন্ত বিনম্রভাবে চলাফেরা করে [১] এবং যখন জাহেল ব্যক্তিরা তাদেরকে (অশালীন ভাষায়) সম্বোধন করে, তখন তারা বলে, ‘সালাম’ [২];",
    meaningEn:
        "And the servants of the Most Merciful are those who walk upon the earth easily,[1035] and when the ignorant address them [harshly], they say [words of] peace,[1036]",
    summaryBn:
        "রহমানের বান্দাদের পরিচয় শুরু হয়েছে তাঁদের চলাফেরা ও কথার ধরন দিয়ে।",
    summaryEn:
        "The description of the servants of the Most Merciful begins with how they walk and respond to harsh words.",
  ),
  (
    surah: 25,
    verse: 74,
    nameBn: "আল-ফোরকান",
    arabic:
        "وَٱلَّذِينَ يَقُولُونَ رَبَّنَا هَبۡ لَنَا مِنۡ أَزۡوَٰجِنَا وَذُرِّيَّٰتِنَا قُرَّةَ أَعۡيُنٖ وَٱجۡعَلۡنَا لِلۡمُتَّقِينَ إِمَامًا",
    meaningBn:
        "এবং যারা প্রার্থনা করে বলে, ‘হে আমাদের রব! আমাদের জন্য এমন স্ত্রী ও সন্তান-সন্ততি দান করুন যারা হবে আমাদের জন্য চোখজুড়ানো। আর আপনি আমাদেরকে করুন মুত্তাকীদের জন্য অনুসরণযোগ্য।",
    meaningEn:
        "And those who say, \"Our Lord, grant us from among our wives and offspring comfort to our eyes[1038] and make us a leader [i.e., example] for the righteous.\"",
    summaryBn:
        "রহমানের বান্দারা পরিবারে প্রশান্তি ও মুত্তাকিদের জন্য আদর্শ হওয়ার দোয়া করেন।",
    summaryEn:
        "The servants of the Most Merciful pray for joy in their families and to set an example for the mindful.",
  ),
  (
    surah: 33,
    verse: 41,
    nameBn: "আল-আহযাব",
    arabic:
        "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱذۡكُرُواْ ٱللَّهَ ذِكۡرٗا كَثِيرٗا",
    meaningBn: "হে ঈমানদারগণ! তোমরা আল্লাহ্কে  অধিক স্মরণ কর,",
    meaningEn: "O you who have believed, remember Allāh with much remembrance",
    summaryBn:
        "মুমিনদের বেশি বেশি আল্লাহকে স্মরণ করতে বলা হয়েছে। পরের আয়াতে সকাল ও সন্ধ্যার কথা এসেছে।",
    summaryEn:
        "Believers are called to remember Allah often. The next verse mentions morning and evening.",
  ),
  (
    surah: 39,
    verse: 53,
    nameBn: "আয-যুমার",
    arabic:
        "۞ قُلۡ يَٰعِبَادِيَ ٱلَّذِينَ أَسۡرَفُواْ عَلَىٰٓ أَنفُسِهِمۡ لَا تَقۡنَطُواْ مِن رَّحۡمَةِ ٱللَّهِۚ إِنَّ ٱللَّهَ يَغۡفِرُ ٱلذُّنُوبَ جَمِيعًاۚ إِنَّهُۥ هُوَ ٱلۡغَفُورُ ٱلرَّحِيمُ",
    meaningBn:
        "বলুন, 'হে আমার বান্দাগণ! তোমরা যারা নিজেদের প্রতি অবিচার করেছ---আল্লাহর অনুগ্রহ হতে নিরাশ হয়ো না; নিশ্চয় আল্লাহ সমস্ত গোনাহ ক্ষমা করে দেবেন। নিশ্চয় তিনি ক্ষমাশীল, পরম দয়ালু [১]।'",
    meaningEn:
        "Say, \"O My servants who have transgressed against themselves [by sinning], do not despair of the mercy of Allāh. Indeed, Allāh forgives all sins.[1354] Indeed, it is He who is the Forgiving, the Merciful.\"",
    summaryBn:
        "রহমত থেকে নিরাশ না হওয়ার এই আহ্বানের পরের আয়াতেই আল্লাহর দিকে ফিরে আসতে বলা হয়েছে।",
    summaryEn:
        "This invitation to hope in Allah’s mercy is followed by a call to turn back to Him.",
  ),
  (
    surah: 49,
    verse: 12,
    nameBn: "আল-হুজুরাত",
    arabic:
        "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱجۡتَنِبُواْ كَثِيرٗا مِّنَ ٱلظَّنِّ إِنَّ بَعۡضَ ٱلظَّنِّ إِثۡمٞۖ وَلَا تَجَسَّسُواْ وَلَا يَغۡتَب بَّعۡضُكُم بَعۡضًاۚ أَيُحِبُّ أَحَدُكُمۡ أَن يَأۡكُلَ لَحۡمَ أَخِيهِ مَيۡتٗا فَكَرِهۡتُمُوهُۚ وَٱتَّقُواْ ٱللَّهَۚ إِنَّ ٱللَّهَ تَوَّابٞ رَّحِيمٞ",
    meaningBn:
        "হে ঈমানদারগণ! তোমরা অধিকাংশ অনুমান হতে দূরে থাক; কারণ কোনো কোনো অনুমান পাপ এবং তোমরা একে অন্যের গোপনীয় বিষয় সন্ধান করো না এবং একে অন্যের গীবত করো না [১]। তোমাদের মধ্যে কি কেউ তার মৃত ভাইয়ের গোশত খেতে চাইবে [২]? বস্তুত তোমরা তো একে ঘৃণ্যই মনে কর। আর তোমরা আল্লাহর তাকওয়া অবলম্বন কর; নিশ্চয় আল্লাহ্ তওবা গ্রহণকারী, পরম দয়ালু।",
    meaningEn:
        "O you who have believed, avoid much [negative] assumption. Indeed, some assumption is sin. And do not spy or backbite each other. Would one of you like to eat the flesh of his brother when dead? You would detest it. And fear Allāh; indeed, Allāh is Accepting of Repentance and Merciful.",
    summaryBn:
        "সামাজিক আচরণের আলোচনায় সন্দেহ, গোপন অনুসন্ধান ও গিবত থেকে সতর্ক করা হয়েছে।",
    summaryEn:
        "In teaching community conduct, the passage warns against suspicion, spying and backbiting.",
  ),
  (
    surah: 59,
    verse: 18,
    nameBn: "আল-হাশর",
    arabic:
        "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱتَّقُواْ ٱللَّهَ وَلۡتَنظُرۡ نَفۡسٞ مَّا قَدَّمَتۡ لِغَدٖۖ وَٱتَّقُواْ ٱللَّهَۚ إِنَّ ٱللَّهَ خَبِيرُۢ بِمَا تَعۡمَلُونَ",
    meaningBn:
        "হে ঈমানদারগণ! তোমরা আল্লাহর তাকওয়া অবলম্বন কর এবং প্ৰত্যেকের উচিত চিন্তা করে দেখা আগামী কালের জন্য সে কী অগ্রিম পাঠিয়েছে [১]। আর তোমরা আল্লাহর তাকওয়া অবলম্বন কর; তোমরা যা কর নিশ্চয় আল্লাহ সে সম্পর্কে সবিশেষ অবহিত।",
    meaningEn:
        "O you who have believed, fear Allāh. And let every soul look to what it has put forth for tomorrow - and fear Allāh. Indeed, Allāh is Aware of what you do.",
    summaryBn: "আখিরাতের জন্য কী পাঠিয়েছি তা ভেবে দেখার আহ্বান এসেছে।",
    summaryEn:
        "Believers are invited to examine what they have sent ahead for the Hereafter.",
  ),
  (
    surah: 73,
    verse: 4,
    nameBn: "আল-মুযযাম্মিল",
    arabic: "أَوۡ زِدۡ عَلَيۡهِ وَرَتِّلِ ٱلۡقُرۡءَانَ تَرۡتِيلًا",
    meaningBn:
        "অথবা তার চেয়েও একটু বাড়ান। আর কুরআন তিলাওয়াত করুন ধীরে ধীরে সুস্পষ্টভাবে [১];",
    meaningEn: "Or add to it, and recite the Qur’ān with measured recitation.",
    summaryBn:
        "রাতের ইবাদতের প্রসঙ্গে ধীরে ও স্পষ্টভাবে কুরআন তিলাওয়াতের নির্দেশ এসেছে।",
    summaryEn:
        "The instruction to recite with care comes in the context of worship at night.",
  ),
  (
    surah: 94,
    verse: 5,
    nameBn: "আশ-শারহ",
    arabic: "فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا",
    meaningBn: "সুতরাং কষ্টের সাথেই তো স্বস্তি আছে,",
    meaningEn: "For indeed, with hardship [will be] ease [i.e., relief].",
    summaryBn:
        "আগের আয়াতে নবী (সা.)-এর মর্যাদার কথা এসেছে। পরের আয়াতেও স্বস্তির আশ্বাসটি পুনরাবৃত্ত হয়েছে।",
    summaryEn:
        "This reassurance follows mention of the Prophet’s elevated standing and is repeated in the next verse.",
  ),
  (
    surah: 97,
    verse: 3,
    nameBn: "আল-কদর",
    arabic: "لَيْلَةُ ٱلْقَدْرِ خَيْرٌ مِّنْ أَلْفِ شَهْرٍ",
    meaningBn: "‘লাইলাতুল-কদর’ হাজার মাসের চেয়ে শ্রেষ্ঠ [১]।",
    meaningEn: "The Night of Decree is better than a thousand months.",
    summaryBn:
        "কদরের রাতের মর্যাদা বোঝাতে এখানে হাজার মাসের সঙ্গে তুলনা করা হয়েছে।",
    summaryEn:
        "The comparison with a thousand months expresses the distinction of the Night of Decree.",
  ),
];
