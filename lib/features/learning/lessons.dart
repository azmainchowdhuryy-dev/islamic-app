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
    "যাত্রার আগে · সামর্থ্য, পাথেয় ও আচরণ|Before departure · ability, provisions and conduct|सफ़र की तैयारी और आचरण|استطاعت، زاد راہ اور آداب|الاستطاعة والزاد والآداب|Kemampuan, bekal dan adab|Kemampuan, bekalan dan adab|İmkân, azık ve edep|Capacité, provisions et conduite",
    "3:97 2:197 22:27 22:28 bukhari:1773",
  ),
  Reading(
    "hajj",
    "মীকাত, ইহরাম ও তালবিয়া|Miqat, ihram and talbiyah|मीक़ात, इहराम और तल्बिया|میقات، احرام اور تلبیہ|الميقات والإحرام والتلبية|Mikat, ihram dan talbiah|Miqat, ihram dan talbiah|Mikat, ihram ve telbiye|Miqat, ihram et talbiya",
    "3:97 2:196 bukhari:1524 bukhari:1549 bukhari:1838",
  ),
  Reading(
    "hajj",
    "ইহরামের নিষেধ ও ব্যতিক্রম|Ihram restrictions and exceptions|इहराम की पाबंदियाँ|احرام کی پابندیاں|محظورات الإحرام والاستثناءات|Larangan ihram dan pengecualian|Larangan ihram dan pengecualian|İhram yasakları ve istisnalar|Interdits de l’ihram et exceptions",
    "2:196 5:95 5:96 bukhari:1838",
  ),
  Reading(
    "hajj",
    "ওমরাহ · ইহরাম, তাওয়াফ, সাঈ, চুল মুণ্ডন বা ছাঁটা|Umrah · ihram, tawaf, sai, shaving or trimming|उमरा · इहराम, तवाफ़, सई और बाल|عمرہ، احرام، طواف، سعی اور حلق یا قصر|العمرة والإحرام والطواف والسعي والحلق أو التقصير|Umrah · ihram, tawaf, sai, cukur atau potong rambut|Umrah · ihram, tawaf, sai, cukur atau gunting|Umre · ihram, tavaf, sa‘y ve saç kesimi|Omra · ihram, tawaf, saï et coupe des cheveux",
    "2:196 2:158 bukhari:1524 bukhari:1549 bukhari:1645 bukhari:1727 abudawud:1984",
    "মীকাতে ইহরাম ও তালবিয়া → কাবা তাওয়াফ → দুই রাকাত → সাফা থেকে মারওয়া পর্যন্ত সাঈ → চুল মুণ্ডন বা ছাঁটা। নারীরা চুল ছাঁটবেন।|Ihram and talbiyah at the miqat → tawaf → two rakahs → sai from Safa to Marwa → shave or trim. Women trim only.|मीक़ात पर इहराम और तल्बिया → तवाफ़ → दो रकअत → सफ़ा से मरवा तक सई → बाल मुंडाना या कटवाना। महिलाएँ केवल कटवाएँ।|میقات پر احرام اور تلبیہ ← طواف ← دو رکعت ← صفا سے مروہ تک سعی ← حلق یا قصر۔ خواتین صرف بال تراشیں۔|الإحرام والتلبية عند الميقات ثم الطواف ثم ركعتان ثم السعي من الصفا إلى المروة ثم الحلق أو التقصير، والمرأة تقصّر فقط.|Ihram dan talbiah di miqat → tawaf → dua rakaat → sai dari Safa ke Marwah → cukur atau pangkas. Perempuan hanya memangkas.|Ihram dan talbiah di miqat → tawaf → dua rakaat → sai dari Safa ke Marwah → bercukur atau bergunting. Wanita hanya bergunting.|Mikatta ihram ve telbiye → tavaf → iki rekât → Safâ’dan Merve’ye sa‘y → tıraş veya kısaltma. Kadınlar yalnızca kısaltır.|Ihram et talbiya au miqat, tawaf, deux unités de prière, saï de Safa à Marwa, puis rasage ou coupe. Les femmes raccourcissent seulement.",
  ),
  Reading(
    "hajj",
    "কাবার সাত চক্কর ও মাকামে ইব্রাহিমের কাছে দুই রাকাত|Seven circuits and two units near Maqam Ibrahim|सात चक्कर और दो रकअत|سات چکر اور دو رکعت|سبعة أشواط وركعتان عند المقام|Tujuh putaran dan dua rakaat|Tujuh pusingan dan dua rakaat|Yedi şavt ve iki rekât|Sept tours et deux unités près du Maqam",
    "2:125 22:26 22:29 bukhari:1645 bukhari:1691",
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
    "হজের দিনগুলোর সংক্ষিপ্ত ক্রম। ৮ জিলহজ মিনায় যাত্রা। ৯ তারিখ আরাফাতে অবস্থান। সূর্যাস্তের পর মুজদালিফা। ১০ তারিখ মিনায় ফেরা ও তাওয়াফে ইফাদা। বিস্তারিত ক্রম জাবির (রা.)-এর বর্ণনায় পড়ুন।|Outline of the pilgrimage days. On 8 Dhul Hijjah go to Mina. On the 9th stand at Arafat and leave after sunset for Muzdalifah. On the 10th return to Mina and perform tawaf al-ifadah in Makkah. Read Jabir’s account for details.|८ ज़िलहिज्जा को मिना, ९ को अरफ़ात और सूर्यास्त के बाद मुज़दलिफ़ा। १० को मिना वापसी और मक्का में तवाफ़े इफ़ाज़ा। विवरण जाबिर की रिवायत में पढ़ें।|۸ ذوالحجہ کو منیٰ، ۹ کو عرفات اور غروب کے بعد مزدلفہ۔ ۱۰ کو منیٰ واپسی اور مکہ میں طواف افاضہ۔ تفصیل جابر کی روایت میں پڑھیں۔|يوم ٨ ذي الحجة إلى منى، ويوم ٩ الوقوف بعرفة وبعد الغروب إلى مزدلفة. يوم ١٠ العودة إلى منى وطواف الإفاضة بمكة. راجع حديث جابر للتفصيل.|8 Zulhijah ke Mina, 9 wukuf di Arafah lalu ke Muzdalifah setelah matahari terbenam. Tanggal 10 kembali ke Mina dan tawaf ifadah di Makkah. Baca riwayat Jabir.|8 Zulhijah ke Mina, 9 wukuf di Arafah lalu ke Muzdalifah selepas matahari terbenam. 10 kembali ke Mina dan tawaf ifadah di Makkah. Baca riwayat Jabir.|8 Zilhicce’de Mina, 9’unda Arafat vakfesi ve gün batımından sonra Müzdelife. 10’unda Mina’ya dönüş ve Mekke’de ziyaret tavafı. Ayrıntılar için Câbir’in rivayetine bakın.|Le 8 de dhoul-hijja, départ pour Mina. Le 9, station à Arafat puis départ pour Muzdalifa après le coucher du soleil. Le 10, retour à Mina et tawaf al-ifadah à La Mecque. Lire le récit de Jabir.",
  ),
  Reading(
    "hajj",
    "আরাফাত থেকে মুজদালিফা · আল্লাহর স্মরণ ও দোয়া|Arafat to Muzdalifah · remembrance and dua|अरफ़ात से मुज़दलिफ़ा|عرفات سے مزدلفہ|من عرفات إلى مزدلفة|Arafah ke Muzdalifah|Arafah ke Muzdalifah|Arafat’tan Müzdelife’ye|D’Arafat à Mouzdalifa",
    "2:198 2:199 2:200 2:201 muslim:1218a",
  ),
  Reading(
    "hajj",
    "মিনায় পাথর নিক্ষেপ, হাদি ও বিদায়ী তাওয়াফ|Stoning at Mina, hady and farewell tawaf|मिना, हदी और विदाई तवाफ़|منیٰ، رمی، ہدی اور طواف وداع|الرمي بمنى والهدي وطواف الوداع|Melontar di Mina, hadyu dan tawaf wada|Melontar di Mina, dam dan tawaf wada|Mina, taşlama, hedy ve veda tavafı|Lapidation à Mina, offrande et tawaf d’adieu",
    "22:36 22:37 2:203 muslim:1218a bukhari:1755",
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
    "2:30 2:31 2:32 2:33 2:34 2:35 2:36 7:23 2:37",
  ),
  Reading(
    "prophets",
    "ইদরিস|Idris|इदरीस|ادریس|إدريس|Idris|Idris|İdris|Idris",
    "19:56 19:57 21:85 21:86",
  ),
  Reading(
    "prophets",
    "নূহ|Nuh|नूह|نوح|نوح|Nuh|Nuh|Nuh|Noé",
    "71:1 71:2 71:3 71:4 71:5 71:6 71:7 71:8 71:9 71:10 71:11 71:12 11:36 11:37 11:38 11:39 11:40 11:41 11:42 11:43 11:44",
  ),
  Reading(
    "prophets",
    "হুদ|Hud|हूद|ہود|هود|Hud|Hud|Hûd|Houd",
    "7:65 7:66 7:67 7:68 7:69 7:70 7:71 7:72",
  ),
  Reading(
    "prophets",
    "সালিহ|Salih|सालिह|صالح|صالح|Saleh|Saleh|Salih|Salih",
    "7:73 7:74 7:75 7:76 7:77 7:78 7:79",
  ),
  Reading(
    "prophets",
    "ইবরাহিম|Ibrahim|इब्राहीम|ابراہیم|إبراهيم|Ibrahim|Ibrahim|İbrahim|Abraham",
    "6:75 6:76 6:77 6:78 6:79 21:51 21:52 21:53 21:54 21:55 21:56 21:57 21:58 21:59 21:60 21:61 21:62 21:63 21:64 21:65 21:66 21:67 21:68 21:69 21:70 2:127 2:128 2:129",
  ),
  Reading(
    "prophets",
    "লুত|Lut|लूत|لوط|لوط|Lut|Lut|Lût|Loth",
    "11:77 11:78 11:79 11:80 11:81 11:82 11:83",
  ),
  Reading(
    "prophets",
    "ইসমাইল|Ismail|इस्माईल|اسماعیل|إسماعيل|Ismail|Ismail|İsmail|Ismaël",
    "2:127 2:128 2:129 19:54 19:55",
  ),
  Reading(
    "prophets",
    "ইসহাক|Ishaq|इसहाक़|اسحاق|إسحاق|Ishak|Ishak|İshak|Isaac",
    "11:71 11:72 11:73 37:112 37:113",
  ),
  Reading(
    "prophets",
    "ইয়াকুব|Yaqub|याक़ूब|یعقوب|يعقوب|Yakub|Yaakub|Yakup|Jacob",
    "12:16 12:17 12:18 12:83 12:84 12:85 12:86 12:87 12:93 12:94 12:95 12:96 2:133",
  ),
  Reading(
    "prophets",
    "ইউসুফ|Yusuf|यूसुफ़|یوسف|يوسف|Yusuf|Yusuf|Yusuf|Joseph",
    "12:4 12:5 12:6 12:15 12:16 12:17 12:18 12:19 12:32 12:33 12:34 12:35 12:54 12:55 12:56 12:89 12:90 12:91 12:92 12:93 12:94 12:95 12:96 12:97 12:98 12:99 12:100 12:101",
  ),
  Reading(
    "prophets",
    "আইয়ুব|Ayyub|अय्यूब|ایوب|أيوب|Ayub|Ayub|Eyyûb|Job",
    "21:83 21:84 38:41 38:42 38:43 38:44",
  ),
  Reading(
    "prophets",
    "শুআইব|Shuayb|शुऐब|شعیب|شعيب|Syuaib|Syuaib|Şuayb|Chouayb",
    "11:84 11:85 11:86 11:87 11:88 11:89 11:90 11:91 11:92 11:93 11:94 11:95",
  ),
  Reading(
    "prophets",
    "মুসা|Musa|मूसा|موسیٰ|موسى|Musa|Musa|Musa|Moïse",
    "28:7 28:8 28:9 28:10 28:11 28:12 28:13 28:14 28:22 28:23 28:24 28:25 28:26 28:27 28:28 20:9 20:10 20:11 20:12 20:13 20:14 20:15 20:16 20:17 20:18 20:19 20:20 20:21 20:22 20:23 20:24 26:60 26:61 26:62 26:63 26:64 26:65 26:66 26:67 26:68",
  ),
  Reading(
    "prophets",
    "হারুন|Harun|हारून|ہارون|هارون|Harun|Harun|Harun|Aaron",
    "20:29 20:30 20:31 20:32 20:33 20:34 20:35 20:36 19:53 20:90 20:91 20:92 20:93 20:94",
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
    "27:16 27:17 27:18 27:19 27:38 27:39 27:40 27:41 27:42 27:43 27:44",
  ),
  Reading(
    "prophets",
    "ইলিয়াস|Ilyas|इलियास|الیاس|إلياس|Ilyas|Ilyas|İlyas|Élie",
    "37:123 37:124 37:125 37:126 37:127 37:128 37:129 37:130 37:131 37:132",
  ),
  Reading(
    "prophets",
    "আল-ইয়াসা|Al-Yasa|अल-यसा|الیسع|اليسع|Ilyasa|Ilyasa|Elyesa|Élisée",
    "6:86 38:48",
  ),
  Reading(
    "prophets",
    "ইউনুস|Yunus|यूनुस|یونس|يونس|Yunus|Yunus|Yunus|Jonas",
    "37:139 37:140 37:141 37:142 37:143 37:144 21:87 21:88 37:145 37:146 37:147 37:148",
  ),
  Reading(
    "prophets",
    "জাকারিয়া|Zakariya|ज़करिया|زکریا|زكريا|Zakaria|Zakaria|Zekeriya|Zacharie",
    "19:2 19:3 19:4 19:5 19:6 19:7 19:8 19:9 19:10 19:11 21:89 21:90",
  ),
  Reading(
    "prophets",
    "ইয়াহইয়া|Yahya|यह्या|یحییٰ|يحيى|Yahya|Yahya|Yahya|Jean",
    "19:7 19:12 19:13 19:14 19:15",
  ),
  Reading(
    "prophets",
    "ঈসা|Isa|ईसा|عیسیٰ|عيسى|Isa|Isa|İsa|Jésus",
    "3:45 3:46 3:47 19:30 19:31 19:32 19:33 3:48 3:49 3:50 3:51 4:157 4:158",
  ),
  Reading(
    "prophets",
    "মুহাম্মদ|Muhammad|मुहम्मद|محمد|محمد|Muhammad|Muhammad|Muhammed|Muhammad",
    "93:6 93:7 93:8 93:9 93:10 93:11 9:40 48:29 33:21 68:4 33:40 21:107",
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
  Reading(
    "prayer",
    "ওয়াক্তের যত্ন ও মনোযোগ|Keeping time and focus|समय और एकाग्रता|وقت اور خشوع|الوقت والخشوع|Waktu dan khusyuk|Waktu dan khusyuk|Vakit ve huşu|Horaire et recueillement",
    "23:1 23:2 2:238 4:103 bukhari:527",
  ),
  Reading(
    "prayer",
    "প্রস্তুতি · পোশাক, কিবলা ও পবিত্রতা|Clothing, qibla and purity|वस्त्र, क़िबला और पाकी|لباس، قبلہ اور طہارت|اللباس والقبلة والطهارة|Pakaian, kiblat dan bersuci|Pakaian, kiblat dan bersuci|Giyim, kıble ve temizlik|Tenue, qibla et pureté",
    "7:31 2:144 5:6",
  ),
  Reading(
    "prayer",
    "কিরাত অনুশীলন · ফাতিহা ও ইখলাস|Recitation practice · Fatiha and Ikhlas|फ़ातिहा और इख़्लास|فاتحہ اور اخلاص|تلاوة الفاتحة والإخلاص|Latihan Fatihah dan Ikhlas|Latihan Fatihah dan Ikhlas|Fâtiha ve İhlâs|Récitation · Fatiha et Ikhlas",
    "1:1 1:2 1:3 1:4 1:5 1:6 1:7 112:1 112:2 112:3 112:4 bukhari:756 bukhari:759",
  ),
  Reading(
    "prayer",
    "রুকু ও সিজদায় স্থিরতা, সিজদায় দোয়া|Pause in bowing and prostration, make dua in sujud|रुकू और सजदे में ठहराव, सजदे में दुआ|رکوع اور سجدے میں اطمینان، سجدے میں دعا|الطمأنينة والدعاء في السجود|Tumakninah dan doa saat sujud|Tumakninah dan doa ketika sujud|Rükûda ve secdede sükûnet, secdede dua|Recueillement et invocation en prosternation",
    "22:77 96:19 bukhari:757 muslim:482",
  ),
  Reading(
    "prayer",
    "শেষ বৈঠক · তাশাহহুদ, দরুদ ও সালাম|Final sitting · tashahhud, blessings and salam|तशह्हुद, दरूद और सलाम|تشہد، درود اور سلام|التشهد والصلاة على النبي والسلام|Tasyahud, selawat dan salam|Tahiyat, selawat dan salam|Tahiyyat, salavat ve selam|Tachahhoud, bénédictions et salut",
    "33:56 bukhari:831 bukhari:6357 bukhari:838",
  ),
  Reading(
    "prayer",
    "জামাত · কাতার ও দেরিতে যোগদান|Congregation · rows and late arrival|जमात और सफ़|جماعت اور صفیں|الجماعة والصفوف|Jemaah dan saf|Jemaah dan saf|Cemaat ve saflar|Assemblée et rangs",
    "2:43 bukhari:636 bukhari:724",
  ),
  Reading(
    "prayer",
    "অজু নিয়ে সন্দেহ আর রাকাত ভুলে গেলে পার্থক্য|Doubt about wudu or the number of units|वुज़ू या रकअत का संदेह|وضو یا رکعتوں میں شک|الشك في الوضوء أو عدد الركعات|Ragu wudu atau rakaat|Ragu wuduk atau rakaat|Abdest veya rekât şüphesi|Doute sur les ablutions ou le nombre d’unités",
    "20:14 bukhari:137 muslim:571a bukhari:597",
  ),
  Reading(
    "purity",
    "পরিচ্ছন্নতা ও পোশাক|Cleanliness and clothing|सफ़ाई और कपड़े|صفائی اور لباس|النظافة واللباس|Kebersihan dan pakaian|Kebersihan dan pakaian|Temizlik ve giysi|Propreté et tenue",
    "2:222 9:108 74:4",
  ),
  Reading(
    "purity",
    "অজুর ক্রম ও পরিমিত পানি|Wudu order and using water sparingly|वुज़ू का क्रम और पानी|وضو کی ترتیب اور پانی|ترتيب الوضوء والماء|Urutan wudu dan air|Urutan wuduk dan air|Abdest sırası ve su|Ordre des ablutions et eau",
    "5:6 bukhari:164 bukhari:201",
  ),
  Reading(
    "purity",
    "পানি না পেলে · তায়াম্মুমে মুখ ও হাত মাসেহ|Without water · wipe face and hands in tayammum|पानी न हो तो चेहरे और हाथों का मसह|پانی نہ ملے تو چہرے اور ہاتھوں کا مسح|عند فقد الماء امسح الوجه واليدين|Tanpa air · usap wajah dan tangan|Tanpa air · sapu muka dan tangan|Su yokken yüz ve elleri mesh|Sans eau · passer les mains sur le visage et les mains",
    "4:43 5:6 bukhari:338",
  ),
  Reading(
    "purity",
    "শুধু সন্দেহে নামাজ ছাড়বেন না|Do not leave prayer over mere doubt|केवल शक से नमाज़ न छोड़ें|صرف شک سے نماز نہ چھوڑیں|لا تنصرف من الصلاة لمجرد الشك|Jangan berhenti hanya karena ragu|Jangan berhenti hanya kerana ragu|Sırf şüpheyle namazı bırakmayın|Ne quittez pas la prière pour un simple doute",
    "bukhari:137",
  ),
  Reading(
    "call",
    "মদিনায় আজানের সূচনা ও বিলাল (রা.)|The first call in Medina and Bilal|मदीना में अज़ान और बिलाल|مدینہ میں اذان اور بلال|الأذان في المدينة وبلال|Azan di Madinah dan Bilal|Azan di Madinah dan Bilal|Medine’de ezan ve Bilâl|L’appel à Médine et Bilal",
    "5:58 bukhari:604",
  ),
  Reading(
    "call",
    "আজানের পরে দরুদ ও ওসিলার দোয়া|After the call · blessings and the request for Wasila|अज़ान के बाद दरूद और वसीला|اذان کے بعد درود اور وسیلہ|الصلاة على النبي وسؤال الوسيلة|Selawat dan wasilah setelah azan|Selawat dan wasilah selepas azan|Ezan sonrası salavat ve vesile|Après l’appel · bénédictions et Wasila",
    "33:56 muslim:384 bukhari:614",
  ),
  Reading(
    "friday",
    "জুমার আজানের ইতিহাস · উসমান (রা.)|Friday call in the time of Uthman|उस्मान के समय की अज़ान|عثمان کے دور کی اذان|نداء الجمعة في عهد عثمان|Azan Jumat pada masa Utsman|Azan Jumaat pada zaman Uthman|Osman döneminde cuma ezanı|L’appel du vendredi sous Othman",
    "62:9 62:10 62:11 bukhari:912",
  ),
  Reading(
    "friday",
    "গোসল করে আগে যান, দুজনের মাঝে জোর করে বসবেন না|Bathe, arrive early and avoid separating people|ग़ुस्ल कर जल्दी जाएँ, दो लोगों को अलग न करें|غسل کرکے جلد جائیں، دو افراد میں جدائی نہ کریں|اغتسل وبكر ولا تفرق بين اثنين|Mandi, datang awal dan jangan memisahkan dua orang|Mandi, datang awal dan jangan pisahkan dua orang|Yıkanın, erken gidin ve iki kişinin arasına girmeyin|Se laver, arriver tôt et ne pas séparer deux personnes",
    "bukhari:881 bukhari:910",
  ),
  Reading(
    "friday",
    "খুতবার সময় কাউকে চুপ করতেও বলবেন না|During the sermon do not even tell others to be quiet|ख़ुतबे में दूसरे को चुप भी न कहें|خطبے میں کسی کو خاموش بھی نہ کہیں|لا تقل لصاحبك أنصت أثناء الخطبة|Jangan menyuruh diam saat khotbah|Jangan menyuruh diam semasa khutbah|Hutbede başkasına sus bile demeyin|Pendant le sermon, ne demandez même pas le silence",
    "bukhari:934",
  ),
  Reading(
    "friday",
    "জুমার দিনে দোয়া কবুলের বিশেষ সময়|A special time for dua on Friday|जुमे में दुआ का विशेष समय|جمعے کو قبولیت کی گھڑی|ساعة الإجابة يوم الجمعة|Waktu berdoa pada hari Jumat|Waktu berdoa hari Jumaat|Cuma günü dua vakti|Un moment pour invoquer le vendredi",
    "bukhari:935",
  ),
  Reading(
    "friday",
    "জুমার পর দুই রাকাত ও জীবিকার সন্ধান|Two units after Friday prayer and seeking provision|जुमे के बाद दो रकअत और रोज़ी|جمعے کے بعد دو رکعت اور رزق کی تلاش|ركعتان بعد الجمعة وابتغاء الرزق|Dua rakaat setelah Jumat dan mencari rezeki|Dua rakaat selepas Jumaat dan mencari rezeki|Cuma sonrası iki rekât ve rızık|Deux unités après la prière et recherche de subsistance",
    "62:10 bukhari:1172",
  ),
  Reading(
    "dua",
    "আমল কবুলের দোয়া|Acceptance of deeds|कर्म की स्वीकृति|قبولیت کی دعا|قبول العمل|Penerimaan amal|Penerimaan amal|Amellerin kabulü|Acceptation des œuvres",
    "2:127 2:128 2:129",
  ),
  Reading(
    "dua",
    "নিজের ও মুমিনদের জন্য ক্ষমা|Forgiveness for believers|ईमान वालों की क्षमा|مومنوں کی مغفرت|المغفرة للمؤمنين|Ampunan bagi orang beriman|Keampunan bagi orang beriman|Müminler için bağışlanma|Pardon des croyants",
    "3:16 3:193 3:194 59:10",
  ),
  Reading(
    "dua",
    "আশ্রয় ও সুরক্ষা|Refuge and protection|शरण और सुरक्षा|پناہ اور حفاظت|الاستعاذة والحماية|Perlindungan|Perlindungan|Sığınma ve korunma|Refuge et protection",
    "18:10 23:97 23:98 113:1 113:2 113:3 113:4 113:5 114:1 114:2 114:3 114:4 114:5 114:6",
  ),
  Reading(
    "dua",
    "ধৈর্য ও অবিচলতা|Patience and steadfastness|धैर्य और दृढ़ता|صبر اور ثابت قدمی|الصبر والثبات|Sabar dan teguh|Sabar dan teguh|Sabır ve sebat|Patience et fermeté",
    "2:250 7:126 3:147",
  ),
  Reading(
    "dua",
    "নিরাপদ জনপদ|A safe community|सुरक्षित नगर|محفوظ شہر|البلد الآمن|Negeri yang aman|Negeri yang aman|Güvenli belde|Une cité sûre",
    "14:35 2:126",
  ),
  Reading(
    "dua",
    "কৃতজ্ঞতা ও সৎকর্ম|Gratitude and good deeds|आभार और अच्छे कर्म|شکر اور نیکی|الشكر والعمل الصالح|Syukur dan amal saleh|Syukur dan amal soleh|Şükür ve salih amel|Gratitude et bonnes œuvres",
    "27:19 46:15",
  ),
  Reading(
    "fast",
    "অসুস্থতা, সফর ও কাজা|Illness, travel and making up fasts|बीमारी, यात्रा और क़ज़ा|مرض، سفر اور قضا|المرض والسفر والقضاء|Sakit, perjalanan dan puasa ganti|Sakit, musafir dan puasa ganti|Hastalık, yolculuk ve kaza|Maladie, voyage et rattrapage",
    "2:184 2:185",
  ),
  Reading(
    "fast",
    "সাহরি ও ইফতারের সময়|Time of suhur and iftar|सहरी और इफ़्तार|سحری اور افطار|وقت السحور والإفطار|Waktu sahur dan berbuka|Waktu sahur dan berbuka|Sahur ve iftar|Repas avant l’aube et rupture",
    "2:187 bukhari:1923 bukhari:1954",
  ),
  Reading(
    "fast",
    "ভুলে খেলে বা পান করলে রোজা পূর্ণ করুন|Finish the fast after eating or drinking forgetfully|भूलकर खाने पीने पर रोज़ा पूरा करें|بھول کر کھانے پینے پر روزہ پورا کریں|من أكل أو شرب ناسيا فليتم صومه|Jika lupa makan atau minum, lanjutkan puasa|Jika terlupa lalu makan atau minum, teruskan puasa|Unutarak yiyip içerseniz oruca devam edin|Après avoir mangé ou bu par oubli, terminez le jeûne",
    "bukhari:1933",
  ),
  Reading(
    "fast",
    "শেষ দশকে ইতিকাফ|Itikaf in the last ten nights|अंतिम दस रातों का एतिकाफ़|آخری عشرے کا اعتکاف|الاعتكاف في العشر الأواخر|Iktikaf sepuluh malam terakhir|Iktikaf sepuluh malam terakhir|Son on günde itikâf|Retraite des dix dernières nuits",
    "2:187 bukhari:2026",
  ),
  Reading(
    "fast",
    "ঈদুল ফিতর ও ফিতরা|Eid al-Fitr and fitra|ईद और फ़ितरा|عید اور فطرہ|عيد الفطر وزكاة الفطر|Idulfitri dan fitrah|Aidilfitri dan fitrah|Ramazan Bayramı ve fitre|Aïd al-Fitr et aumône",
    "2:185 bukhari:1503",
  ),
  Reading(
    "zakat",
    "দানের পর খোঁটা নয়|Give without reproach|दान देकर ताना न दें|دے کر احسان نہ جتائیں|الصدقة بلا منّ|Memberi tanpa mengungkit|Beri tanpa mengungkit|Başa kakmadan verin|Donner sans reproche",
    "2:261 2:262 2:263 2:264 2:267",
  ),
  Reading(
    "zakat",
    "গোপন দান ও অভাবীকে চেনা|Private charity and recognizing need|गुप्त दान और ज़रूरतमंद|پوشیدہ صدقہ اور حاجت مند|صدقة السر ومعرفة المحتاج|Sedekah rahasia dan kebutuhan|Sedekah tersembunyi dan keperluan|Gizli sadaka ve ihtiyaç|Aumône discrète et besoins",
    "2:271 2:272 2:273 2:274",
  ),
  Reading(
    "zakat",
    "নিসাব · রুপা, ফসল ও গবাদিপশুর দলিল|Nisab · silver, crops and livestock|निसाब · चाँदी, फ़सल और पशु|نصاب، چاندی، فصل اور مویشی|نصاب الفضة والزروع والأنعام|Nisab perak, panen dan ternak|Nisab perak, tanaman dan ternakan|Gümüş, ürün ve hayvan nisabı|Seuils pour argent, récoltes et bétail",
    "9:103 bukhari:1447 bukhari:1454",
  ),
  Reading(
    "udh",
    "ইবরাহিম (আ.)-এর পরীক্ষা ও তাকওয়া|Ibrahim’s trial and devotion|इब्राहीम की परीक्षा|ابراہیم کی آزمائش|ابتلاء إبراهيم والتقوى|Ujian Ibrahim dan takwa|Ujian Ibrahim dan takwa|İbrahim’in imtihanı ve takva|Épreuve d’Abraham et piété",
    "37:100 37:101 37:102 37:103 37:104 37:105 37:106 37:107 37:108 37:109 37:110 37:111 22:37",
  ),
  Reading(
    "udh",
    "পশু নির্বাচন · ত্রুটি ও বয়স|Selecting animals · defects and age|पशु के दोष और आयु|جانور کی عمر اور عیوب|عيوب الأضحية وسنها|Cacat dan umur hewan|Kecacatan dan umur haiwan|Hayvanın kusurları ve yaşı|Défauts et âge de l’animal",
    "abudawud:2802 muslim:1963",
    "স্পষ্ট একচোখা, অসুস্থ, খোঁড়া বা চরম কৃশ পশু এড়িয়ে চলুন। বয়সের শর্ত ও ভেড়ার ব্যতিক্রম দ্বিতীয় সূত্রে দেখুন।|Avoid evident loss of sight in one eye, clear illness, obvious lameness or severe emaciation. See the second report for age and the sheep exception.|स्पष्ट कानेपन, बीमारी, लंगड़ेपन या अत्यधिक दुबलेपन से बचें। आयु के लिए दूसरी हदीस पढ़ें।|واضح کانا پن، بیماری، لنگڑا پن اور شدید کمزوری سے بچیں۔ عمر کے لیے دوسری روایت دیکھیں۔|تجنب العور والمرض والعرج البين والهزال الشديد. راجع الحديث الثاني للسن.|Hindari hewan yang jelas buta sebelah, sakit, pincang atau sangat kurus. Lihat hadis kedua untuk usia.|Elakkan haiwan yang jelas buta sebelah, sakit, tempang atau terlalu kurus. Lihat hadis kedua untuk umur.|Tek gözü açıkça kör, hasta, topal veya çok zayıf hayvandan sakının. Yaş için ikinci rivayete bakın.|Évitez les bêtes manifestement borgnes, malades, boiteuses ou très maigres. Voir le second récit pour l’âge.",
  ),
  Reading(
    "udh",
    "মাংস বণ্টন · নিজে খাওয়া, অন্যকে দেওয়া ও সংরক্ষণ|Meat · eat, share and store|मांस खाना, बाँटना और रखना|گوشت کھانا، بانٹنا اور رکھنا|الأكل والإطعام والادخار|Makan, berbagi dan menyimpan|Makan, kongsi dan simpan|Etin yenmesi, paylaşılması ve saklanması|Manger, partager et conserver la viande",
    "22:28 22:36 bukhari:5569",
  ),
  Reading(
    "udh",
    "আকিকার পশু, সপ্তম দিন ও নাম রাখা|Aqiqah animals, the seventh day and naming|अक़ीक़ा, सातवाँ दिन और नाम|عقیقہ، ساتواں دن اور نام|العقيقة واليوم السابع والتسمية|Akikah, hari ketujuh dan nama|Akikah, hari ketujuh dan nama|Akika, yedinci gün ve ad verme|Aqiqa, septième jour et prénom",
    "abudawud:2834 abudawud:2838",
    "প্রথম বর্ণনায় ছেলের জন্য দুটি সমমানের ভেড়া ও মেয়ের জন্য একটি ভেড়ার কথা আছে। দ্বিতীয়টিতে সপ্তম দিনের কথা এসেছে।|The first report mentions two similar sheep for a boy and one for a girl. The second mentions the seventh day.|पहली रिवायत में लड़के के लिए दो समान भेड़ें और लड़की के लिए एक है। दूसरी में सातवाँ दिन है।|پہلی روایت میں لڑکے کے لیے دو یکساں بھیڑیں اور لڑکی کے لیے ایک ہے۔ دوسری میں ساتواں دن ہے۔|في الأول عن الغلام شاتان متكافئتان وعن الجارية شاة، وفي الثاني اليوم السابع.|Riwayat pertama menyebut dua domba sepadan untuk putra dan satu untuk putri. Riwayat kedua menyebut hari ketujuh.|Riwayat pertama menyebut dua ekor biri-biri setara untuk lelaki dan seekor untuk perempuan. Riwayat kedua menyebut hari ketujuh.|İlk rivayette erkek için iki benzer koyun, kız için bir koyun, ikincide yedinci gün anılır.|Le premier récit mentionne deux moutons semblables pour un garçon et un pour une fille. Le second évoque le septième jour.",
  ),
  Reading(
    "history",
    "হিরা ও প্রথম ওহি|Hira and the first revelation|हिरा और पहली वह्य|حرا اور پہلی وحی|حراء وبدء الوحي|Hira dan wahyu pertama|Hira dan wahyu pertama|Hira ve ilk vahiy|Hira et la première révélation",
    "96:1 96:2 96:3 96:4 96:5 bukhari:3",
  ),
  Reading(
    "history",
    "হিজরত ও আনসারদের আতিথেয়তা|Hijrah and the hospitality of the Ansar|हिजरत और अंसार|ہجرت اور انصار|الهجرة والأنصار|Hijrah dan kaum Ansar|Hijrah dan Ansar|Hicret ve ensar|Hégire et accueil des Ansar",
    "9:40 59:8 59:9",
  ),
  Reading(
    "history",
    "কিবলা পরিবর্তন|Change of qibla|क़िबला परिवर्तन|تحویل قبلہ|تحويل القبلة|Perubahan kiblat|Perubahan kiblat|Kıblenin değişmesi|Changement de qibla",
    "2:142 2:143 2:144 2:145 2:146 2:147 2:148 2:149 2:150",
  ),
  Reading(
    "history",
    "উহুদ · শৃঙ্খলা ও পরামর্শ|Uhud · discipline and consultation|उहुद · अनुशासन|احد اور مشاورت|أحد والشورى|Uhud dan musyawarah|Uhud dan musyawarah|Uhud ve istişare|Ouhoud et concertation",
    "3:121 3:122 3:152 3:153 3:154 3:155 3:159",
  ),
  Reading(
    "history",
    "খন্দক ও সম্মিলিত বাহিনী|The trench and the confederates|खंदक और संयुक्त सेना|خندق اور احزاب|الخندق والأحزاب|Khandaq dan Ahzab|Khandaq dan Ahzab|Hendek ve Ahzâb|Le Fossé et les coalisés",
    "33:9 33:10 33:11 33:12 33:22 33:23 33:24 33:25",
  ),
  Reading(
    "history",
    "হুদাইবিয়া · গাছের নিচে অঙ্গীকার|Hudaybiyyah · pledge under the tree|हुदैबिया की बैअत|حدیبیہ اور بیعت|الحديبية وبيعة الرضوان|Hudaibiyah dan baiat|Hudaibiyah dan baiat|Hudeybiye ve biat|Houdaybiya et le serment",
    "48:18 48:19 48:20 48:21 48:24 48:25 48:26 48:27",
  ),
  Reading(
    "family",
    "মোহর ও দাম্পত্য অধিকার|Marriage gift and marital rights|महर और दांपत्य अधिकार|مہر اور ازدواجی حقوق|المهر والحقوق الزوجية|Mahar dan hak pasangan|Mahar dan hak pasangan|Mehir ve eşlerin hakları|Dot et droits conjugaux",
    "4:4 4:19 4:20 4:21 2:228",
  ),
  Reading(
    "family",
    "বিরোধে সমঝোতা ও সালিশ|Reconciliation and mediation|सुलह और मध्यस्थता|صلح اور ثالثی|الصلح والتحكيم|Damai dan mediasi|Perdamaian dan mediasi|Uzlaşma ve hakemlik|Réconciliation et médiation",
    "4:35 4:128 4:130",
  ),
  Reading(
    "family",
    "সন্তানের ভরণপোষণ ও পারস্পরিক পরামর্শ|Child support and consultation|बच्चे की देखभाल और सलाह|بچے کا خرچ اور مشورہ|النفقة والتشاور|Nafkah dan musyawarah|Nafkah dan perbincangan|Nafaka ve istişare|Entretien de l’enfant et concertation",
    "65:6 65:7 2:233",
  ),
  Reading(
    "family",
    "ঘরে প্রবেশের অনুমতি ও গোপনীয়তা|Permission and privacy at home|अनुमति और निजता|اجازت اور رازداری|الاستئذان والخصوصية|Izin dan privasi|Izin dan privasi|İzin ve mahremiyet|Permission et intimité",
    "24:27 24:28 24:29 24:58 24:59",
  ),
  Reading(
    "family",
    "ঘরের কাজে সাহায্য ও শিশুর প্রতি স্নেহ|Helping at home and kindness to children|घर में मदद और बच्चों से स्नेह|گھر کے کام اور بچوں سے محبت|خدمة الأهل ورحمة الأطفال|Membantu keluarga dan menyayangi anak|Membantu keluarga dan menyayangi anak|Evde yardım ve çocuklara şefkat|Entraide à la maison et tendresse",
    "4:36 bukhari:6039 bukhari:5997",
  ),
  Reading(
    "kids",
    "৫–৭ · কোমল স্বর ও সুন্দর সম্বোধন|5–7 · Kind words and a gentle voice|5–7 · मीठे बोल|۵–۷ · نرم لہجہ|٥–٧ · لين الكلام|5–7 · Bicara lembut|5–7 · Tutur lembut|5–7 · Güzel söz|5–7 · Parler doucement",
    "31:18 31:19 49:11",
  ),
  Reading(
    "kids",
    "৫–৭ · খাওয়ার আদব ও অপচয় এড়ানো|5–7 · Table manners and avoiding waste|5–7 · खाने का अदब|۵–۷ · کھانے کے آداب|٥–٧ · آداب الطعام|5–7 · Adab makan|5–7 · Adab makan|5–7 · Sofra adabı|5–7 · À table",
    "7:31 bukhari:5376",
  ),
  Reading(
    "kids",
    "৮–১০ · ইউসুফ (আ.) কীভাবে ক্ষমা করলেন?|8–10 · How did Yusuf forgive?|8–10 · यूसुफ़ ने कैसे माफ़ किया?|۸–۱۰ · یوسف نے کیسے معاف کیا؟|٨–١٠ · كيف عفا يوسف؟|8–10 · Bagaimana Yusuf memaafkan?|8–10 · Bagaimana Yusuf memaafkan?|8–10 · Yusuf nasıl affetti?|8–10 · Comment Joseph a-t-il pardonné ?",
    "12:89 12:90 12:91 12:92",
  ),
  Reading(
    "kids",
    "৮–১০ · মুসা (আ.) কাদের সাহায্য করেছিলেন?|8–10 · Who did Musa help?|8–10 · मूसा ने किसकी मदद की?|۸–۱۰ · موسیٰ نے کس کی مدد کی؟|٨–١٠ · من ساعد موسى؟|8–10 · Siapa yang dibantu Musa?|8–10 · Siapa yang Musa bantu?|8–10 · Musa kime yardım etti?|8–10 · Qui Moïse a-t-il aidé ?",
    "28:23 28:24",
  ),
  Reading(
    "kids",
    "১১+ · খবর যাচাই ও পরনিন্দা থেকে বাঁচা|11+ · Check news and avoid backbiting|11+ · ख़बर जाँचें|۱۱+ · خبر کی تحقیق|١١+ · التثبت وتجنب الغيبة|11+ · Periksa berita dan hindari gibah|11+ · Semak berita dan elak mengumpat|11+ · Haber ve gıybet|11+ · Vérifier les nouvelles et éviter la médisance",
    "49:6 49:12 49:13",
  ),
  Reading(
    "start",
    "বিশ্বাস ও ইসলামের পাঁচ স্তম্ভ|Faith and the five pillars|ईमान और पाँच स्तंभ|ایمان اور پانچ ارکان|الإيمان والأركان الخمسة|Iman dan lima rukun|Iman dan lima rukun|İman ve beş şart|Foi et cinq piliers",
    "2:177 2:285 bukhari:8",
  ),
  Reading(
    "start",
    "আল্লাহর কাছে কীভাবে চাইব?|How can I call upon Allah?|अल्लाह से कैसे माँगें?|اللہ سے کیسے مانگوں؟|كيف أدعو الله؟|Bagaimana berdoa?|Bagaimana berdoa?|Nasıl dua ederim?|Comment invoquer Allah ?",
    "2:186 40:60 2:201",
  ),
  Reading(
    "start",
    "ভুলের পর তওবা|Repentance after mistakes|ग़लती के बाद तौबा|غلطی کے بعد توبہ|التوبة بعد الخطأ|Bertobat setelah salah|Taubat selepas kesilapan|Hatadan sonra tövbe|Se repentir après une erreur",
    "39:53 39:54 66:8",
  ),
  Reading(
    "start",
    "দৈনন্দিন আচরণ ও ভ্রাতৃত্ব|Everyday conduct and brotherhood|व्यवहार और भाईचारा|اخلاق اور بھائی چارہ|الخلق والأخوة|Akhlak dan persaudaraan|Akhlak dan persaudaraan|Ahlâk ve kardeşlik|Conduite et fraternité",
    "16:90 49:10 49:13 bukhari:13",
  ),
  Reading(
    "funeral",
    "শোকের সময়ে ধৈর্য, জানাজা ও মৃতের জন্য দোয়া|Patience in grief, funeral and prayers for the deceased|शोक और जनाज़े की दुआ|صبر اور میت کی دعا|الصبر والدعاء للميت|Sabar dan doa untuk jenazah|Sabar dan doa jenazah|Sabır ve cenaze duası|Patience et prière pour le défunt",
    "2:155 2:156 2:157 muslim:963a bukhari:1325",
  ),
];
