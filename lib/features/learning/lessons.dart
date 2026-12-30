// Language order is shared by the catalogue, the reader and its tests.
// The references are primary readings, never generated translations.
const learningLocales = ['bn', 'en', 'hi', 'ur', 'ar', 'id', 'ms', 'tr', 'fr'];
String localLesson(String row, String language) {
  final parts = row.split('|');
  final i = learningLocales.indexOf(language);
  return parts[i < 0 ? 1 : i];
}

const libraryTitle =
    'ইসলামিক জ্ঞানভান্ডার|Islamic library|इस्लामी पुस्तकालय|اسلامی کتب خانہ|المكتبة الإسلامية|Pustaka Islam|Perpustakaan Islam|İslam kütüphanesi|Bibliothèque islamique';
const sourcesTitle =
    'সূত্র ও নম্বর|Sources and numbers|स्रोत और नंबर|حوالہ جات اور نمبر|المصادر والأرقام|Sumber dan nomor|Sumber dan nombor|Kaynaklar ve numaralar|Sources et numéros';
const sections = {
  'prayer':
      'নামাজ শিক্ষা|Prayer guide|नमाज़ सीखें|نماز سیکھیں|تعلم الصلاة|Belajar salat|Belajar solat|Namaz rehberi|Apprendre la prière',
  'purity':
      'পবিত্রতা|Purification|पवित्रता|طہارت|الطهارة|Bersuci|Bersuci|Temizlik|Purification',
  'call':
      'আজান ও ইকামত|Adhan and iqamah|अज़ान और इक़ामत|اذان اور اقامت|الأذان والإقامة|Azan dan ikamah|Azan dan iqamah|Ezan ve kamet|Adhan et iqama',
  'friday':
      'জুমা|Friday prayer|जुमे की नमाज़|جمعہ|الجمعة|Salat Jumat|Solat Jumaat|Cuma namazı|Prière du vendredi',
  'dua':
      'কুরআনের দোয়া|Quranic supplications|क़ुरआनी दुआएँ|قرآنی دعائیں|أدعية قرآنية|Doa Al-Qur’an|Doa al-Quran|Kur’an duaları|Invocations du Coran',
  'fast':
      'রমজান ও বিশেষ দিন|Ramadan and special days|रमज़ान और ख़ास दिन|رمضان اور خاص دن|رمضان وأيام مميزة|Ramadan dan hari istimewa|Ramadan dan hari istimewa|Ramazan ve özel günler|Ramadan et jours particuliers',
  'zakat': 'যাকাত|Zakat|ज़कात|زکوٰۃ|الزكاة|Zakat|Zakat|Zekât|Zakât',
  'hajj':
      'হজ ও ওমরাহ|Hajj and Umrah|हज और उमरा|حج اور عمرہ|الحج والعمرة|Haji dan umrah|Haji dan umrah|Hac ve umre|Hajj et omra',
  'udh':
      'কোরবানি ও আকিকা|Sacrifice and aqiqah|क़ुर्बानी और अक़ीक़ा|قربانی اور عقیقہ|الأضحية والعقيقة|Kurban dan akikah|Korban dan akikah|Kurban ve akika|Sacrifice et aqîqa',
  'prophets':
      'কুরআনে নবীদের কথা|Prophets in the Quran|क़ुरआन में नबी|قرآن میں انبیاء|الأنبياء في القرآن|Nabi dalam Al-Qur’an|Nabi dalam al-Quran|Kur’an’da peygamberler|Prophètes du Coran',
  'history':
      'ইতিহাস ও পবিত্র স্থান|History and sacred places|इतिहास और पवित्र स्थान|تاریخ اور مقدس مقامات|التاريخ والأماكن المقدسة|Sejarah dan tempat suci|Sejarah dan tempat suci|Tarih ve kutsal yerler|Histoire et lieux saints',
  'family': 'পরিবার|Family|परिवार|خاندان|الأسرة|Keluarga|Keluarga|Aile|Famille',
  'names':
      'কুরআনে উল্লিখিত নাম|Names in the Quran|क़ुरआन में नाम|قرآنی نام|أسماء في القرآن|Nama dalam Al-Qur’an|Nama dalam al-Quran|Kur’an’da isimler|Prénoms du Coran',
  'start':
      'নতুন মুসলিমের প্রথম পাঠ|First readings for new Muslims|नए मुसलमानों के लिए|نئے مسلمانوں کے لیے|للمسلمين الجدد|Untuk mualaf|Untuk mualaf|Yeni Müslümanlar için|Premières lectures',
  'kids':
      'শিশুদের সঙ্গে পড়ি|Read with children|बच्चों के साथ पढ़ें|بچوں کے ساتھ پڑھیں|نقرأ مع الأطفال|Baca bersama anak|Baca bersama anak|Çocuklarla okuyun|Lire avec les enfants',
  'funeral':
      'জানাজা|Funeral prayer|जनाज़ा|جنازہ|الجنازة|Salat jenazah|Solat jenazah|Cenaze namazı|Prière funéraire',
};

class Reading {
  const Reading(
    this.section,
    this.title,
    this.refs, [
    this.note = '',
    this.ar = '',
  ]);
  final String section, title, refs, note, ar;
  List<String> get references => refs.split(' ');
  String label(String l) => localLesson(title, l);
  String get id => '$section/${title.split('|')[1]}';
}

const readings = [
  Reading(
    "prayer",
    "সময়, কিবলা ও নিয়ত|Time, qibla and intention|वक़्त, क़िबला और नीयत|وقت، قبلہ اور نیت|الوقت والقبلة والنية|Waktu, kiblat dan niat|Waktu, kiblat dan niat|Vakit, kıble ve niyet|Horaire, qibla et intention",
    "2:144 4:103 bukhari:1",
  ),
  Reading(
    "prayer",
    "অসুস্থতায় নামাজ|Prayer during illness|बीमारी में नमाज़|بیماری میں نماز|صلاة المريض|Salat saat sakit|Solat ketika sakit|Hastalıkta namaz|Prière en cas de maladie",
    "bukhari:1117",
    "দাঁড়াতে না পারলে বসে, তাও সম্ভব না হলে কাত হয়ে নামাজ পড়ার নির্দেশ রয়েছে।|Pray standing if able, otherwise seated, or on your side if you cannot sit.|खड़े न हो सकें तो बैठकर, वह भी न हो तो करवट से नमाज़ पढ़ें।|کھڑے نہ ہو سکیں تو بیٹھ کر، ورنہ پہلو پر نماز پڑھیں۔|صل قائما، فإن لم تستطع فقاعدا، فإن لم تستطع فعلى جنب.|Jika tak mampu berdiri, salatlah sambil duduk. Jika tidak mampu, berbaring miring.|Jika tidak mampu berdiri, solatlah duduk. Jika tidak mampu, mengiring.|Ayakta kılamazsan oturarak, buna da gücün yetmezse yan yatarak kıl.|Priez debout si possible, sinon assis ou, à défaut, sur le côté.",
  ),
  Reading(
    "prayer",
    "সফরে নামাজ|Prayer while travelling|सफ़र में नमाज़|سفر میں نماز|صلاة المسافر|Salat dalam perjalanan|Solat musafir|Yolculukta namaz|Prière en voyage",
    "4:101 bukhari:1090",
  ),
  Reading(
    "prayer",
    "জামাতে দেরি হলে|Joining late|जमात में देर|جماعت میں تاخیر|إدراك الجماعة|Terlambat berjemaah|Lewat berjemaah|Cemaate geç kalmak|Rejoindre la prière en retard",
    "bukhari:636",
    "শান্তভাবে হেঁটে যান। জামাতে যতটুকু পান পড়ুন, বাকি অংশ পূর্ণ করুন।|Walk calmly. Join what remains of the prayer and complete what you missed.|शांति से आएँ और छूटी हुई नमाज़ पूरी करें।|سکون سے آئیں اور چھوٹی ہوئی رکعتیں پوری کریں۔|امش بسكينة وأتم ما فاتك.|Berjalanlah dengan tenang dan lengkapi rakaat yang tertinggal.|Berjalan dengan tenang dan lengkapkan rakaat yang tertinggal.|Sakin yürüyün ve kaçırdığınız rekâtları tamamlayın.|Marchez calmement et complétez les unités manquées.",
  ),
  Reading(
    "prayer",
    "ভুলে যাওয়া ও সন্দেহ|Forgetting and doubt|भूल और संदेह|بھول اور شک|النسيان والشك|Lupa dan ragu|Lupa dan ragu|Unutma ve şüphe|Oubli et doute",
    "bukhari:597 muslim:571a",
    "ভুলে যাওয়া নামাজ মনে পড়লে পড়ুন। রাকাতের সংখ্যা নিয়ে সন্দেহ হলে করণীয় জানতে দ্বিতীয় সূত্রটি পড়ুন।|Pray a forgotten prayer when you remember it. See the second narration for uncertainty about the count.|भूली नमाज़ याद आते ही पढ़ें। गिनती में शक पर दूसरी हदीस देखें।|بھولی ہوئی نماز یاد آتے ہی پڑھیں۔ شک پر دوسری حدیث دیکھیں۔|صل ما نسيت عند التذكر، وراجع الحديث الثاني للشك في العدد.|Salatlah saat teringat. Untuk keraguan jumlah rakaat, lihat hadis kedua.|Tunaikan solat apabila teringat. Untuk keraguan bilangan rakaat, lihat hadis kedua.|Unuttuğunuz namazı hatırlayınca kılın. Rekât şüphesi için ikinci hadise bakın.|Priez dès le rappel. En cas de doute sur le nombre, voir le second hadith.",
  ),
  Reading(
    "prayer",
    "তাহাজ্জুদ ও বিতর|Night prayer and Witr|तहज्जुद और वित्र|تہجد اور وتر|التهجد والوتر|Tahajud dan witir|Tahajud dan witir|Teheccüd ve vitir|Prière de nuit et witr",
    "17:79 bukhari:990",
  ),
  Reading(
    "prayer",
    "ইস্তিখারা|Istikhara|इस्तिख़ारा|استخارہ|الاستخارة|Istikharah|Istikharah|İstihare|Prière de consultation",
    "bukhari:1166",
    "কোনো বিষয়ে সিদ্ধান্তের আগে দুই রাকাত নফল পড়ে আল্লাহর কাছে কল্যাণ চাওয়ার দোয়া এই হাদিসে আছে।|This narration gives the supplication for guidance after two voluntary units of prayer.|दो रकअत नफ़्ल के बाद मार्गदर्शन की दुआ पढ़ें।|دو رکعت نفل کے بعد استخارے کی دعا پڑھیں۔|اقرأ دعاء الاستخارة بعد ركعتين من غير الفريضة.|Baca doa istikharah setelah dua rakaat sunah.|Baca doa istikharah selepas dua rakaat sunat.|İki rekât nafileden sonra istihare duasını okuyun.|Lisez l’invocation de consultation après deux unités de prière surérogatoire.",
  ),
  Reading(
    "purity",
    "অজু|Wudu|वुज़ू|وضو|الوضوء|Wudu|Wuduk|Abdest|Ablutions",
    "5:6 bukhari:159",
  ),
  Reading(
    "purity",
    "গোসল|Ghusl|ग़ुस्ल|غسل|الغسل|Mandi wajib|Mandi wajib|Gusül|Grandes ablutions",
    "5:6 bukhari:248",
    "হাত ধোয়া, অজু করা, চুলের গোড়ায় পানি পৌঁছানো, মাথায় তিনবার পানি ঢালা এবং পুরো শরীর ধোয়ার বর্ণনা পড়ুন।|Read the account of washing the hands, making wudu, wetting the hair roots, pouring water over the head three times and washing the whole body.|ग़ुस्ल में हाथ, बालों की जड़ें और पूरा शरीर धोने का वर्णन पढ़ें।|غسل میں ہاتھ، بالوں کی جڑیں اور پورا جسم دھونے کی روایت پڑھیں۔|اقرأ صفة الغسل وتخليل أصول الشعر وغسل الجسد كله.|Baca cara mandi termasuk membasahi pangkal rambut dan seluruh tubuh.|Baca cara mandi termasuk membasahi pangkal rambut dan seluruh tubuh.|Saç diplerini ve tüm bedeni yıkamaya dair rivayeti okuyun.|Lisez le récit du lavage des racines des cheveux et du corps entier.",
  ),
  Reading(
    "purity",
    "তায়াম্মুম|Tayammum|तयम्मुम|تیمم|التيمم|Tayamum|Tayamum|Teyemmüm|Ablutions sèches",
    "5:6 4:43 bukhari:344",
  ),
  Reading(
    "call",
    "আজানের জবাব ও দোয়া|Responding to the adhan|अज़ान का जवाब|اذان کا جواب|إجابة المؤذن|Menjawab azan|Menjawab azan|Ezana cevap|Répondre à l’appel",
    "muslim:385 bukhari:614",
    "মুয়াজ্জিনের বাক্যগুলো অনুসরণ করুন। নামাজ ও সাফল্যের আহ্বানের জবাবে নিচের বাক্যটি বলুন। আজানের পরের দোয়া দ্বিতীয় সূত্রে আছে।|Repeat the call. Respond to the two invitations to prayer and success with the words below. The second source gives the supplication after the adhan.|नमाज़ और कामयाबी की पुकार पर नीचे के शब्द कहें।|نماز اور کامیابی کی دعوت پر درج ذیل الفاظ کہیں۔|عند الحيعلتين قل الذكر الآتي.|Saat ajakan salat dan keberhasilan, ucapkan bacaan berikut.|Ketika seruan solat dan kejayaan, sebut lafaz berikut.|Namaza ve kurtuluşa çağrıda aşağıdaki sözleri söyleyin.|Répondez aux appels à la prière et à la réussite par les mots ci-dessous.",
    "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
  ),
  Reading(
    "call",
    "ইকামত|Iqamah|इक़ामत|اقامت|الإقامة|Ikamah|Iqamah|Kamet|Iqama",
    "bukhari:605 bukhari:636",
    "ইকামত শুনে তাড়াহুড়া করে ছুটবেন না। শান্তভাবে জামাতে যোগ দিন।|When you hear the iqamah, approach the prayer calmly without running.|इक़ामत सुनकर बिना दौड़े शांति से आएँ।|اقامت سن کر سکون سے آئیں، دوڑیں نہیں۔|إذا سمعتم الإقامة فامشوا بسكينة ولا تسرعوا.|Saat ikamah, berjalanlah tenang tanpa berlari.|Ketika iqamat, berjalan dengan tenang tanpa berlari.|Kameti duyunca koşmadan sakince yürüyün.|À l’iqama, marchez calmement sans courir.",
  ),
  Reading(
    "friday",
    "জুমার আহ্বান ও খুতবা|Friday call and sermon|जुमे की अज़ान और ख़ुतबा|جمعہ کی اذان اور خطبہ|نداء الجمعة والخطبة|Azan dan khotbah Jumat|Azan dan khutbah Jumaat|Cuma ezanı ve hutbe|Appel du vendredi et sermon",
    "62:9 62:10 bukhari:883",
    "জুমার গোসল ও পরিচ্ছন্নতা, দুজনের মাঝে জোর করে না বসা এবং খুতবা নীরবে শোনার কথা হাদিসে এসেছে।|The narration describes bathing and cleaning oneself, avoiding separating two people and listening quietly to the sermon.|सफ़ाई करें और ख़ुतबा चुपचाप सुनें।|صفائی کریں اور خاموشی سے خطبہ سنیں۔|اغتسل وأنصت للخطبة.|Mandi dan simak khotbah dengan tenang.|Mandi dan dengar khutbah dengan senyap.|Yıkanın ve hutbeyi sessizce dinleyin.|Faites les grandes ablutions et écoutez le sermon en silence.",
  ),
  Reading(
    "dua",
    "দুনিয়া ও আখিরাত|This life and the next|दुनिया और आख़िरत|دنیا اور آخرت|الدنيا والآخرة|Dunia dan akhirat|Dunia dan akhirat|Dünya ve ahiret|Ici-bas et au-delà",
    "2:201 2:286",
  ),
  Reading(
    "dua",
    "মা-বাবা|Parents|माता-पिता|والدین|الوالدان|Orang tua|Ibu bapa|Anne baba|Parents",
    "17:24 14:41",
  ),
  Reading(
    "dua",
    "সন্তান ও পরিবার|Children and family|बच्चे और परिवार|بچے اور خاندان|الذرية والأسرة|Anak dan keluarga|Anak dan keluarga|Çocuklar ve aile|Enfants et famille",
    "25:74 14:40 3:38",
  ),
  Reading(
    "dua",
    "জ্ঞান ও সহজতা|Knowledge and ease|ज्ञान और आसानी|علم اور آسانی|العلم والتيسير|Ilmu dan kemudahan|Ilmu dan kemudahan|İlim ve kolaylık|Savoir et facilité",
    "20:114 20:25 20:26 20:27 20:28",
  ),
  Reading(
    "dua",
    "কষ্ট ও প্রয়োজন|Distress and need|कठिनाई और ज़रूरत|پریشانی اور ضرورت|الكرب والحاجة|Kesulitan dan kebutuhan|Kesusahan dan keperluan|Sıkıntı ve ihtiyaç|Détresse et besoin",
    "21:83 21:87 28:24",
  ),
  Reading(
    "dua",
    "ক্ষমা ও হিদায়াত|Forgiveness and guidance|माफ़ी और हिदायत|مغفرت اور ہدایت|المغفرة والهداية|Ampunan dan petunjuk|Keampunan dan petunjuk|Bağışlanma ve hidayet|Pardon et guidance",
    "7:23 3:8 23:118",
  ),
  Reading(
    "fast",
    "রোজা ও ইতিকাফ|Fasting and itikaf|रोज़ा और एतिकाफ़|روزہ اور اعتکاف|الصيام والاعتكاف|Puasa dan iktikaf|Puasa dan iktikaf|Oruç ve itikâf|Jeûne et retraite",
    "2:183 2:184 2:185 2:187",
  ),
  Reading(
    "fast",
    "লাইলাতুল কদর|Night of Decree|लैलतुल क़द्र|شب قدر|ليلة القدر|Lailatulqadar|Lailatulqadar|Kadir gecesi|Nuit du Destin",
    "97:1 97:2 97:3 97:4 97:5 bukhari:2020",
  ),
  Reading(
    "fast",
    "আশুরা|Ashura|आशूरा|عاشورا|عاشوراء|Asyura|Asyura|Aşure|Achoura",
    "bukhari:2004",
    "মুসা (আ.) ও বনি ইসরাইলের মুক্তির ঘটনার সঙ্গে আশুরার রোজার সম্পর্ক এই হাদিসে এসেছে।|This report connects the fast of Ashura with the deliverance of Moses and the Israelites.|आशूरा के रोज़े और बनी इसराईल की मुक्ति का संबंध पढ़ें।|عاشورا کے روزے اور بنی اسرائیل کی نجات کا تعلق پڑھیں۔|اقرأ صلة صوم عاشوراء بنجاة بني إسرائيل.|Baca kaitan puasa Asyura dengan keselamatan Bani Israil.|Baca kaitan puasa Asyura dengan keselamatan Bani Israel.|Aşure orucu ve İsrailoğullarının kurtuluşu arasındaki bağı okuyun.|Découvrez le lien entre le jeûne d’Achoura et la délivrance des Israélites.",
  ),
  Reading(
    "zakat",
    "যাকাতের খাত|Zakat recipients|ज़कात के हक़दार|زکوٰۃ کے مستحق|مصارف الزكاة|Penerima zakat|Asnaf zakat|Zekât verilecek kişiler|Bénéficiaires de la zakât",
    "9:60 9:103 2:267",
  ),
  Reading(
    "zakat",
    "ফিতরা|Zakat al-fitr|फ़ितरा|فطرانہ|زكاة الفطر|Zakat fitrah|Zakat fitrah|Fitre|Zakât al-fitr",
    "bukhari:1503",
    "ঈদের নামাজের জন্য মানুষ বের হওয়ার আগেই ফিতরা দেওয়ার নির্দেশ এসেছে।|The report instructs payment before people leave for the Eid prayer.|ईद की नमाज़ के लिए निकलने से पहले फ़ितरा दें।|نماز عید کے لیے نکلنے سے پہلے فطرانہ دیں۔|أخرج زكاة الفطر قبل خروج الناس لصلاة العيد.|Bayar zakat fitrah sebelum berangkat salat Id.|Bayar zakat fitrah sebelum keluar untuk solat hari raya.|Bayram namazına çıkmadan önce fitre verin.|Versez la zakat al-fitr avant le départ pour la prière de l’Aïd.",
  ),
  Reading(
    "hajj",
    "মীকাত, ইহরাম ও তালবিয়া|Miqat, ihram and talbiyah|मीक़ात, इहराम और तल्बिया|میقات، احرام اور تلبیہ|الميقات والإحرام والتلبية|Mikat, ihram dan talbiah|Miqat, ihram dan talbiah|Mikat, ihram ve telbiye|Miqat, ihram et talbiya",
    "3:97 2:196 bukhari:1524 bukhari:1549 bukhari:1838",
  ),
  Reading(
    "hajj",
    "তাওয়াফ ও সাঈ|Tawaf and sai|तवाफ़ और सई|طواف اور سعی|الطواف والسعي|Tawaf dan sai|Tawaf dan saie|Tavaf ve sa‘y|Tawaf et saï",
    "22:29 2:158 muslim:1218a",
    "কাবার চারদিকে একবার ঘোরা এক চক্কর। সাফা থেকে মারওয়া একবার, মারওয়া থেকে সাফা পরের বার। প্রতিটি সম্পন্ন হলে কাউন্টারে চাপুন।|Count one full circuit around the Kaaba. For sai, Safa to Marwa counts as one and the return as the next. Tap after each completed circuit or leg.|तवाफ़ का पूरा चक्कर एक है। सई में हर दिशा अलग गिनें।|طواف کا پورا چکر ایک ہے۔ سعی میں ہر سمت الگ گنیں۔|احسب كل دورة كاملة في الطواف، وكل اتجاه على حدة في السعي.|Hitung satu putaran penuh untuk tawaf dan tiap arah untuk sai.|Kira satu pusingan penuh bagi tawaf dan setiap arah bagi sai.|Tavafta tam turu, sa‘yde her yönü ayrı sayın.|Comptez chaque tour complet du tawaf et chaque trajet simple du saï.",
  ),
  Reading(
    "hajj",
    "মিনা, আরাফাত ও মুজদালিফা|Mina, Arafat and Muzdalifah|मिना, अरफ़ात और मुज़दलिफ़ा|منیٰ، عرفات اور مزدلفہ|منى وعرفات ومزدلفة|Mina, Arafah dan Muzdalifah|Mina, Arafah dan Muzdalifah|Mina, Arafat ve Müzdelife|Mina, Arafat et Muzdalifa",
    "2:198 2:199 2:203 muslim:1218a bukhari:1755",
  ),
  Reading(
    "udh",
    "কোরবানির সময় ও পশু|Sacrifice timing and animals|क़ुर्बानी का समय और पशु|قربانی کا وقت اور جانور|وقت الأضحية وبهيمتها|Waktu dan hewan kurban|Masa dan haiwan korban|Kurban vakti ve hayvanlar|Moment du sacrifice et animaux",
    "22:36 22:37 bukhari:5560 muslim:1963",
    "ঈদের নামাজের পর কোরবানি করার বর্ণনা পড়ুন। পশুর বয়স সম্পর্কে শেষ হাদিসটি দেখুন।|Read about offering the sacrifice after the Eid prayer. The final report concerns the age of the animal.|ईद की नमाज़ के बाद क़ुर्बानी और पशु की उम्र के बारे में पढ़ें।|نماز عید کے بعد قربانی اور جانور کی عمر کے بارے میں پڑھیں۔|اقرأ عن الذبح بعد صلاة العيد وسن الأضحية.|Baca tentang kurban setelah salat Id dan umur hewan.|Baca tentang korban selepas solat hari raya dan umur haiwan.|Bayram namazından sonra kesim ve hayvanın yaşı hakkında okuyun.|Lisez les récits sur le sacrifice après la prière de l’Aïd et l’âge de l’animal.",
  ),
  Reading(
    "udh",
    "আকিকা|Aqiqah|अक़ीक़ा|عقیقہ|العقيقة|Akikah|Akikah|Akika|Aqîqa",
    "bukhari:5472",
    "সালমান ইবনে আমির (রা.) নবজাতক পুত্রের আকিকা সম্পর্কে নবী ﷺ-এর নির্দেশ বর্ণনা করেছেন।|Salman ibn Amir reports the Prophet’s instruction about aqiqah for a newborn boy.|इस हदीस में नवजात लड़के के अक़ीक़े का ज़िक्र है।|اس حدیث میں نومولود لڑکے کے عقیقے کا ذکر ہے۔|يتناول الحديث العقيقة عن الغلام.|Hadis ini membahas akikah untuk bayi laki-laki.|Hadis ini tentang akikah untuk bayi lelaki.|Bu hadis erkek bebeğin akikası hakkındadır.|Ce hadith évoque la aqiqah pour un garçon nouveau-né.",
  ),
  Reading(
    "history",
    "কাবা|Kaaba|काबा|کعبہ|الكعبة|Ka’bah|Kaabah|Kâbe|Kaaba",
    "2:125 2:127 3:96",
  ),
  Reading(
    "history",
    "ইসরা ও আল-আকসা|Isra and Al-Aqsa|इसरा और अल-अक़्सा|اسراء اور الاقصیٰ|الإسراء والأقصى|Isra dan Al-Aqsa|Israk dan Al-Aqsa|İsra ve Mescid-i Aksa|Isra et Al-Aqsa",
    "17:1",
  ),
  Reading(
    "history",
    "বদর|Badr|बद्र|بدر|بدر|Badar|Badar|Bedir|Badr",
    "3:123 8:9 8:10",
  ),
  Reading(
    "family",
    "বিবাহ ও সন্তান লালন|Marriage and parenting|विवाह और परवरिश|نکاح اور پرورش|الزواج وتربية الأولاد|Pernikahan dan pengasuhan|Perkahwinan dan asuhan|Evlilik ve ebeveynlik|Mariage et parentalité",
    "30:21 4:19 2:233",
  ),
  Reading(
    "family",
    "মা-বাবার প্রতি আচরণ|Kindness to parents|माता-पिता से भलाई|والدین سے حسن سلوک|بر الوالدين|Berbakti kepada orang tua|Berbakti kepada ibu bapa|Anne babaya iyilik|Bienveillance envers les parents",
    "17:23 17:24 31:14",
  ),
  Reading(
    "start",
    "আল্লাহর একত্ব|Oneness of Allah|अल्लाह की एकता|توحید|التوحيد|Tauhid|Tauhid|Tevhid|Unicité d’Allah",
    "112:1 112:2 112:3 112:4",
  ),
  Reading(
    "start",
    "সূরা ফাতিহা|Al-Fatiha|अल-फ़ातिहा|الفاتحہ|الفاتحة|Al-Fatihah|Al-Fatihah|Fâtiha|Al-Fatiha",
    "1:1 1:2 1:3 1:4 1:5 1:6 1:7",
  ),
  Reading(
    "start",
    "প্রথম নামাজ|First prayer|पहली नमाज़|پہلی نماز|الصلاة الأولى|Salat pertama|Solat pertama|İlk namaz|Première prière",
    "5:6 2:144 4:103 bukhari:757",
  ),
  Reading(
    "kids",
    "লুকমানের উপদেশ|Luqman’s advice|लुक़मान की सीख|لقمان کی نصیحت|وصايا لقمان|Nasihat Lukman|Nasihat Luqman|Lokman’ın öğütleri|Conseils de Luqman",
    "31:13 31:17 31:18 31:19",
  ),
  Reading(
    "kids",
    "সুলাইমান ও পিঁপড়া|Solomon and the ant|सुलैमान और चींटी|سلیمان اور چیونٹی|سليمان والنملة|Sulaiman dan semut|Sulaiman dan semut|Süleyman ve karınca|Salomon et la fourmi",
    "27:18 27:19",
  ),
  Reading(
    "kids",
    "হাতির ঘটনা|The elephant|हाथी|ہاتھی|الفيل|Gajah|Gajah|Fil|L’éléphant",
    "105:1 105:2 105:3 105:4 105:5",
  ),
  Reading(
    "funeral",
    "গোসল ও জানাজার নামাজ|Washing and funeral prayer|ग़ुस्ल और जनाज़ा|غسل اور نماز جنازہ|الغسل وصلاة الجنازة|Memandikan dan salat jenazah|Mandi dan solat jenazah|Cenaze yıkama ve namaz|Toilette et prière funéraire",
    "bukhari:1254 bukhari:1318",
    "প্রথম বর্ণনায় মৃতের গোসলের কথা আছে। দ্বিতীয়টিতে নাজাশির জানাজায় চার তাকবিরের বর্ণনা রয়েছে।|The first account concerns washing the deceased. The second describes four takbirs in the funeral prayer for the Negus.|पहली हदीस में ग़ुस्ल और दूसरी में जनाज़े की चार तकबीरें हैं।|پہلی حدیث میں غسل اور دوسری میں جنازے کی چار تکبیریں ہیں۔|الأول في غسل الميت والثاني في التكبيرات الأربع على النجاشي.|Riwayat pertama tentang memandikan jenazah, kedua tentang empat takbir.|Riwayat pertama tentang memandikan jenazah, kedua tentang empat takbir.|İlk rivayet cenazenin yıkanması, ikincisi dört tekbir hakkındadır.|Le premier récit décrit la toilette mortuaire, le second les quatre takbirs.",
  ),
  Reading(
    "prophets",
    "আদম|Adam|आदम|آدم|آدم|Adam|Adam|Âdem|Adam",
    "2:30 2:31 2:34 2:35 2:36 2:37 7:23",
  ),
  Reading(
    "prophets",
    "ইদরিস|Idris|इदरीस|ادریس|إدريس|Idris|Idris|İdris|Idris",
    "19:56 19:57 21:85",
  ),
  Reading(
    "prophets",
    "নূহ|Nuh|नूह|نوح|نوح|Nuh|Nuh|Nuh|Noé",
    "71:1 71:5 71:10 11:36 11:37 11:40 11:44",
  ),
  Reading(
    "prophets",
    "হুদ|Hud|हूद|ہود|هود|Hud|Hud|Hûd|Houd",
    "7:65 7:66 7:67 7:68 7:72",
  ),
  Reading(
    "prophets",
    "সালিহ|Salih|सालिह|صالح|صالح|Saleh|Saleh|Salih|Salih",
    "7:73 7:74 7:77 7:78 7:79",
  ),
  Reading(
    "prophets",
    "ইবরাহিম|Ibrahim|इब्राहीम|ابراہیم|إبراهيم|Ibrahim|Ibrahim|İbrahim|Abraham",
    "6:75 6:76 6:77 6:78 6:79 21:69 2:127",
  ),
  Reading(
    "prophets",
    "লুত|Lut|लूत|لوط|لوط|Lut|Lut|Lût|Loth",
    "11:77 11:78 11:81 11:82",
  ),
  Reading(
    "prophets",
    "ইসমাইল|Ismail|इस्माईल|اسماعیل|إسماعيل|Ismail|Ismail|İsmail|Ismaël",
    "19:54 19:55 2:127",
  ),
  Reading(
    "prophets",
    "ইসহাক|Ishaq|इसहाक़|اسحاق|إسحاق|Ishak|Ishak|İshak|Isaac",
    "11:71 37:112 37:113",
  ),
  Reading(
    "prophets",
    "ইয়াকুব|Yaqub|याक़ूब|یعقوب|يعقوب|Yakub|Yaakub|Yakup|Jacob",
    "12:18 12:86 12:87 2:133",
  ),
  Reading(
    "prophets",
    "ইউসুফ|Yusuf|यूसुफ़|یوسف|يوسف|Yusuf|Yusuf|Yusuf|Joseph",
    "12:4 12:15 12:33 12:55 12:90 12:92 12:100 12:101",
  ),
  Reading(
    "prophets",
    "আইয়ুব|Ayyub|अय्यूब|ایوب|أيوب|Ayub|Ayub|Eyyûb|Job",
    "21:83 21:84 38:41 38:42 38:44",
  ),
  Reading(
    "prophets",
    "শুআইব|Shuayb|शुऐब|شعیب|شعيب|Syuaib|Syuaib|Şuayb|Chouayb",
    "11:84 11:85 11:88 11:94",
  ),
  Reading(
    "prophets",
    "মুসা|Musa|मूसा|موسیٰ|موسى|Musa|Musa|Musa|Moïse",
    "28:7 28:13 28:24 20:11 20:12 20:24 26:63 26:65",
  ),
  Reading(
    "prophets",
    "হারুন|Harun|हारून|ہارون|هارون|Harun|Harun|Harun|Aaron",
    "20:29 20:30 20:31 20:32 20:36 19:53",
  ),
  Reading(
    "prophets",
    "জুলকিফল|Dhul-Kifl|ज़ुलकिफ़्ल|ذوالکفل|ذو الكفل|Zulkifli|Zulkifli|Zülkifl|Dhul-Kifl",
    "21:85 21:86 38:48",
  ),
  Reading(
    "prophets",
    "দাউদ|Dawud|दाऊद|داؤد|داود|Daud|Daud|Davud|David",
    "2:251 34:10 34:11 38:26",
  ),
  Reading(
    "prophets",
    "সুলাইমান|Sulayman|सुलैमान|سلیمان|سليمان|Sulaiman|Sulaiman|Süleyman|Salomon",
    "27:16 27:17 27:18 27:19 27:40",
  ),
  Reading(
    "prophets",
    "ইলিয়াস|Ilyas|इलियास|الیاس|إلياس|Ilyas|Ilyas|İlyas|Élie",
    "37:123 37:124 37:125 37:126",
  ),
  Reading(
    "prophets",
    "আল-ইয়াসা|Al-Yasa|अल-यसा|الیسع|اليسع|Ilyasa|Ilyasa|Elyesa|Élisée",
    "6:86 38:48",
  ),
  Reading(
    "prophets",
    "ইউনুস|Yunus|यूनुस|یونس|يونس|Yunus|Yunus|Yunus|Jonas",
    "37:139 37:140 37:142 21:87 21:88",
  ),
  Reading(
    "prophets",
    "জাকারিয়া|Zakariya|ज़करिया|زکریا|زكريا|Zakaria|Zakaria|Zekeriya|Zacharie",
    "19:2 19:3 19:4 19:5 19:7 21:89 21:90",
  ),
  Reading(
    "prophets",
    "ইয়াহইয়া|Yahya|यह्या|یحییٰ|يحيى|Yahya|Yahya|Yahya|Jean",
    "19:7 19:12 19:13 19:14 19:15",
  ),
  Reading(
    "prophets",
    "ঈসা|Isa|ईसा|عیسیٰ|عيسى|Isa|Isa|İsa|Jésus",
    "3:45 3:49 19:30 19:31 19:32 19:33",
  ),
  Reading(
    "prophets",
    "মুহাম্মদ|Muhammad|मुहम्मद|محمد|محمد|Muhammad|Muhammad|Muhammed|Muhammad",
    "33:40 33:21 9:40 48:29 68:4 21:107",
  ),
  Reading(
    "names",
    "মারইয়াম|Maryam|मरयम|مریم|مريم|Maryam|Maryam|Meryem|Marie",
    "3:36",
  ),
  Reading(
    "names",
    "সালসাবিল · ঝরনার নাম|Salsabil · spring|सलसबील · झरना|سلسبیل · چشمہ|سلسبيل · عين|Salsabil · mata air|Salsabil · mata air|Selsebil · pınar|Salsabil · source",
    "76:18",
  ),
  Reading(
    "names",
    "তাসনিম · ঝরনার নাম|Tasnim · spring|तस्नीम · झरना|تسنیم · چشمہ|تسنيم · عين|Tasnim · mata air|Tasnim · mata air|Tesnim · pınar|Tasnim · source",
    "83:27 83:28",
  ),
  Reading(
    "names",
    "নূর · আলো|Nur · light|नूर · प्रकाश|نور · روشنی|نور|Nur · cahaya|Nur · cahaya|Nur · ışık|Nour · lumière",
    "24:35",
  ),
  Reading(
    "names",
    "সাকিনা · প্রশান্তি|Sakinah · tranquillity|सकीना · सुकून|سکینہ · سکون|سكينة|Sakinah · ketenangan|Sakinah · ketenangan|Sekine · huzur|Sakina · sérénité",
    "48:4",
  ),
  Reading("names", "আহমদ|Ahmad|अहमद|احمد|أحمد|Ahmad|Ahmad|Ahmet|Ahmad", "61:6"),
  Reading("names", "যায়েদ|Zayd|ज़ैद|زید|زيد|Zaid|Zaid|Zeyd|Zayd", "33:37"),
];
