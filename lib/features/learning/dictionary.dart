// Glossary adapted from Takiuddin Ahmed's Muslim Names Dataset (CC0 1.0).
// https://huggingface.co/datasets/takiuddinahmed/muslim-names-dataset
// These are reported name meanings, not scriptural attributions.
const glossary = <String, String>{
  'সম্মান|honour|सम्मान|عزت|شرف|kehormatan|kehormatan|onur|honneur':
      'Aabroo Iftikhar Izaz Izzet Sharafat',
  'অনুগত|obedient|आज्ञाकारी|فرمانبردار|مطيع|patuh|taat|itaatkâr|obéissant':
      'Aadheen Izum Mufiah Mutee Mutia Raameen Sakhan Taai Zalool Zaray',
  'বুদ্ধিমান|intelligent|बुद्धिमान|ذہین|ذكي|cerdas|bijak|zeki|intelligent':
      'Aafiq Aakil Aqlimah Batrisyia Beenish Dhakiy Dhakwan Faahima Fahama Faheem Faheemah Fahemah Fahim Fahmedah Fahmeeda Famida Faqeeha Fatan Hamiz Hawla Haziq Labeeq Labiba Maqil Nabighah Nabihah Nuhaa Oraiba Oraibi Oraibia Saqeef Yasharah Zameena Zharif',
  'নেতা|leader|नेता|رہنما|قائد|pemimpin|pemimpin|önder|dirigeant':
      'Aahga Aariz Ameed Amiri Ammam Arfeen Azfer Khan Khwaja Naqeeb Naqeebah Nazhir Qaayed Quaid Raaida Raeesa Raeesah Rahbar Raheesh Raidah Salar Zababa Zaim Zaima Zultana',
  'বন্ধুসুলভ|friendly|मिलनसार|ملنسار|ودود|ramah|mesra|arkadaşça|amical':
      'Aalif Aleef Amsah Anasi Awdaq Ermina',
  'সদয়|kind|दयालु|مہربان|لطيف|baik|baik|nazik|bienveillant':
      'Aalifa Alman Awadi Hanan Kaarim Kaarima Latif Lutfana Maeena Mehriban Mehrin Mehrnia Mushfiq Omaimiya Rahima Shafeeq Shifan',
  'আশা|hope|आशा|امید|أمل|harapan|harapan|umut|espoir':
      'Aamal Aamla Hila Ijabo Nadesh Omniati Rajaa Rajiya',
  'নিরাপদ|safe|सुरक्षित|محفوظ|آمن|aman|selamat|güvenli|sauf':
      'Aamina Amnian Asima Najiyah Saalim Saalima Saleemuz',
  'প্রজ্ঞাবান|wise|ज्ञानी|دانا|حكيم|bijaksana|bijaksana|bilge|sage':
      'Aaqilah Akeem Faekah Farzanah Hakeem Hakeema Hakimah Hazeerah Hoshmand Hoshyar Ijada Kaysan',
  'সুদর্শন|handsome|सुंदर|خوبصورت|وسيم|tampan|kacak|yakışıklı|beau':
      'Aarib Furayah Nazanina Nazo Shakeel',
  'জ্ঞানী|knowledgeable|ज्ञानी|عالم|عالم|berilmu|berilmu|bilgili|savant':
      'Aarifah Alima Areef Arif',
  'অনুরাগী|lover|प्रेमी|عاشق|محب|pencinta|pencinta|âşık|amoureux':
      'Aashik Bakeet Shaidaa Wadeedah Wamaq',
  'উদার|generous|उदार|سخی|كريم|dermawan|pemurah|cömert|généreux':
      'Aatikah Aiyaz Fayyadh Hafi Hatima Hicham Hichem Iyaaz Jawwaad Kareem Kareema Karimah Khayyir Sakhiya Tamman',
  'শক্তিশালী|strong|मज़बूत|طاقتور|قوي|kuat|kuat|güçlü|fort':
      'Abbaar Adira Ahab Ahkam Arshan Erol Jasmir Kadira Kharqa Makeen Mani Mareer Matina Mevish Mukthadir Munahid Salabat Salit Saqeel Taseel Zabar Zafrat Zuber',
  'সাহসী|brave|बहादुर|بہادر|شجاع|berani|berani|cesur|courageux':
      'Abda Anoud Ashaar Ayham Bajes Basel Basilah Batal Batoor Daler Ghusharib Jasoor Jassar Jergees Jumlish Mahbeer Mairanay Najida Purdil Sahjeeah Sameed Subaytah Syuja Turan Turialai Zarhawar',
  'মহান|great|महान|عظیم|عظيم|agung|agung|büyük|grand':
      'Abia Azeemah Azima Ghaylan Jaleel Kabira Mifzal Rinaaz',
  'ভোরের|early|आरंभिक|ابتدائی|مبكر|awal|awal|erken|matinal':
      'Abkar Baakir Bakir Ghadi Ghadiya',
  'আলো|light|प्रकाश|روشنی|نور|cahaya|cahaya|ışık|lumière':
      'Abraq Alamafruz Alwaz Anarat Anwaar Ashal Dhiyaa Farisha Iftin Isbah Maanah Mashel Mounir Nazmin Noori Nooriya Nora Norhan Nur Orah Raushani Roshini Ruxana Sanayah Shalan Zahian Zaufishan Zeeya Zoha Zoreza',
  'সুখ|happiness|ख़ुशी|خوشی|سعادة|kebahagiaan|kebahagiaan|mutluluk|bonheur':
      'Adaan Ansharah Bahja Falisha Farhad Farheen Farhina Huboor Inbihaj Inbisat Jazlaan Khurmi Marah Masarrat Mobsim Mussaret Nazaara Rafa Raima Raweeha Sadah Saroor Warizah Yumn',
  'বিরল|rare|दुर्लभ|نایاب|نادر|langka|jarang|nadir|rare':
      'Adeema Nadira Nadirah Nayab Tareefa',
  'ধর্মপরায়ণ|pious|धर्मनिष्ठ|پرہیزگار|تقي|saleh|soleh|dindar|pieux':
      'Adeena Bareerah Hairum Raashidah Saalihah Takiyah',
  'মনোরম|pleasant|सुखद|خوشگوار|لطيف|menyenangkan|menyenangkan|hoş|agréable':
      'Adeeva Chawki Raghad Raghador Raghidah Shunnar',
  'অভিজাত|noble|कुलीन|معزز|نبيل|mulia|mulia|asil|noble':
      'Adena Ajiad Aseel Coman Hasib Maali Mahibah Masira Mehniya Naabih Nabeelah Nabil Nojood Rakan Sanaya Saree Shareefa Shurafa Wajih',
  'ন্যায়পরায়ণ|just|न्यायप्रिय|منصف|عادل|adil|adil|adil|juste':
      'Adla Kaykaus Munsif Muqsit Nasifah',
  'চমৎকার|excellent|उत्कृष्ट|عمدہ|ممتاز|unggul|cemerlang|mükemmel|excellent':
      'Afdal Arjumand Faiqa Fakhir Fakhira Farjad',
  'পবিত্র|pure|पवित्र|پاک|نقي|murni|suci|saf|pur':
      'Afeefah Asfia Nakia Nameer Naqi Nazeef Nazeeha Pakeezah Pakiza Raiq Raiqa Rayna Sabooha Safia Taahira Tayyaba Zakiyaa',
  'স্নেহশীল|loving|स्नेही|شفیق|محب|penyayang|penyayang|sevecen|affectueux':
      'Afham Hayyam Muhibbah Raoom Syafiq',
  'মুকুট|crown|मुकुट|تاج|تاج|mahkota|mahkota|taç|couronne': 'Afsar Iklil Taj',
  'দয়া|kindness|दया|مہربانی|لطف|kebaikan|kebaikan|iyilik|bonté':
      'Afzaal Altaaf Atf Minnah Rifqa',
  'শ্রেষ্ঠ|superior|श्रेष्ठ|برتر|فائق|unggul|unggul|üstün|supérieur':
      'Aghlab Faaiq Ishat Mawara Rajiha',
  'স্বপ্ন|dream|सपना|خواب|حلم|mimpi|impian|rüya|rêve':
      'Ahlaam Hayal Roya Ruya Ruyaa Sapna',
  'বন্ধু|friend|मित्र|دوست|صديق|teman|sahabat|dost|ami':
      'Aimal Dost Hameem Kadeen Nadim Nadimah Rafeeqah Rayah Saahib Saahibah Sadeeq Sadeeqa Sanina',
  'বুদ্ধিমান|clever|चतुर|ہوشیار|فطن|pintar|pandai|zeki|habile':
      'Akhram Azhmeer Azmeer Bazilah Binesh Fateen Fatin Fatina Tehmina Zarang',
  'উত্তম|good|अच्छा|اچھا|طيب|baik|baik|iyi|bon':
      'Akhyar Aneen Khairah Mustatab Saihah Shanika Taanish Thayyib',
  'প্রজ্ঞা|wisdom|विवेक|حکمت|حكمة|kebijaksanaan|kebijaksanaan|hikmet|sagesse':
      'Akili Shaoor Sophia',
  'রাজকুমারী|princess|राजकुमारी|شہزادی|أميرة|putri|puteri|prenses|princesse':
      'Alayna Ameera Daneen Jina Khanam Shanzay Shazana Shehrbano Shehzadi',
  'আনন্দ|joy|आनंद|مسرت|فرح|sukacita|kegembiraan|sevinç|joie':
      'Aleesa Aleeza Ibthaj Rane Renana Shadmani Shahalad',
  'ভালোবাসা|love|प्रेम|محبت|حب|cinta|cinta|sevgi|amour':
      'Alika Ashika Jabrayah Mahabbah Mahabbat Mawadda Wadad',
  'রাজপুত্র|prince|राजकुमार|شہزادہ|أمير|pangeran|putera|prens|prince':
      'Almir Mir Shahzada Shazad',
  'স্পষ্ট|clear|स्पष्ट|واضح|واضح|jelas|jelas|açık|clair':
      'Alsafi Basiq Bayyan Mubin Naase Nasia Raiqah',
  'সুশ্রী|graceful|सुंदर|نفیس|رشيق|anggun|anggun|zarif|gracieux':
      'Althaf Rashaqa Rashiq Rashiqa Senada',
  'আন্তরিক|sincere|सच्चा|مخلص|مخلص|tulus|ikhlas|samimi|sincère':
      'Altthea Khalisah Nasuh Sadegh Samim Waafy',
  'সুন্দর|beautiful|सुंदर|خوبصورت|جميل|indah|indah|güzel|beau':
      'Ammuri Baheej Bahiyaa Bahiyah Bahraa Bahuj Dornaz Gamil Ghadah Gulalai Hassaan Huriaa Hurvash Husniyah Jahanzeb Jamala Jameela Jameelah Khaista Mahafrin Mahgul Mahjabin Mailiha Maleeh Maysam Mazna Nazneen Rukhsana Ruksana Sabiha Sarrinah Shaina Shameena Tajammal Zahra Zaib Zain',
  'কোমল|gentle|कोमल|نرم|رفيق|lembut|lembut|nazik|doux':
      'Amrah Haleemah Hilmi Huwaidah Latifah Layan Mulan Ruaydah',
  'সঙ্গী|companion|साथी|ساتھی|رفيق|teman|teman|yoldaş|compagnon':
      'Aneesh Jalis Sameer Sameera Zamil',
  'সৌন্দর্য|beauty|सुंदरता|خوبصورتی|جمال|keindahan|kecantikan|güzellik|beauté':
      'Anja Azeen Baha Djamel Malaha Sabaahat Sabahat Wasama Zabrij Zahwah Zarifah Zinah',
  'প্রশংসনীয়|praiseworthy|प्रशंसनीय|قابلِ‌تعریف|محمود|terpuji|terpuji|övülen|louable':
      'Anjab Madiha Shaline Wasifi',
  'আনন্দিত|happy|खुश|خوش|سعيد|bahagia|gembira|mutlu|heureux':
      'Anooshah Baheeja Buhthah Fareeha Farhiya Hanyah Jazool Khushal Khushnood Masrur Mastana Masudah Muhanna Naushad Rahla Saadi Sadun Saeeda Saidah Samen Shadan Wajdii Wajee Wajna',
  'ঈগল|eagle|उकाब|عقاب|عقاب|elang|helang|kartal|aigle':
      'Arbaaz Arbaz Jasham Shaqr Syaahiin Uqaab',
  'শান্ত|calm|शांत|پرسکون|هادئ|tenang|tenang|sakin|calme':
      'Arhaa Raseen Rasina Wadi Wadiah',
  'দয়ালু|merciful|दयालु|رحم‌دل|رحيم|penyayang|penyayang|merhametli|miséricordieux':
      'Arham Raahima Raheeb Raheemah Rahimah Rauf',
  'উজ্জ্বল|bright|उज्ज्वल|روشن|مشرق|cerah|cerah|parlak|brillant':
      'Arissa Lamee Mahreen Myreen Naairah Rukhshana Sheedah Tabinda Waddah Wadha Zaland Zalanda Zavian',
  'উপহার|gift|उपहार|تحفہ|هدية|hadiah|hadiah|hediye|cadeau':
      'Armaghn Ata Ataa Atia Atiyah Bakhsh Ehab Jada Jadwa Matana Mawhiba Nawal Nazraana Shahra',
  'সিংহ|lion|सिंह|شیر|أسد|singa|singa|aslan|lion':
      'Arsalaan Dirgham Ghazanfar Haydar Laith Osama Ozaafar Qabbaab Sab Zaigham',
  'মুক্তা|pearl|मोती|موتی|لؤلؤة|mutiara|mutiara|inci|perle':
      'Ashbah Dar Darra Durra Durrdana Inci Jammana Juman Lula Luluah Lulwa Murvareed',
  'রক্ষক|protector|रक्षक|محافظ|حامٍ|pelindung|pelindung|koruyucu|protecteur':
      'Asimah Asla Atabuk Hameesi Hami Mujir',
  'সম্মানিত|honoured|सम्मानित|معزز|مكرم|terhormat|dihormati|saygın|honoré':
      'Asira Bajala Mukarram Mukarrama Musharrafa',
  'সোনা|gold|सोना|سونا|ذهب|emas|emas|altın|or':
      'Asjad Dahab Lalee Nudar Nudhar Zahab Zarak Zarbaha',
  'সমৃদ্ধ|prosperous|समृद्ध|خوشحال|مزدهر|makmur|makmur|müreffeh|prospère':
      'Asooda Musir Wadaana',
  'জীবন|life|जीवन|زندگی|حياة|kehidupan|kehidupan|hayat|vie':
      'Awamiri Hayaat Hayah Hayet Jaan Jian Mahia Yamar Zoeya Zwandun',
  'সাহায্যকারী|helper|सहायक|مددگار|معين|penolong|penolong|yardımcı|aide':
      'Awani Awni Dastiaar Ghaiyyas Lahifa Munasir Munjid Musaid Naseer Naseerah Nashiir Nasra Nassar Zami Zhahiir',
  'অনন্য|unique|अनोखा|منفرد|فريد|unik|unik|eşsiz|unique':
      'Awhad Bita Fareedah Farid Farida Yakta',
  'ভাগ্যবান|lucky|भाग्यशाली|خوش‌نصیب|محظوظ|beruntung|bertuah|şanslı|chanceux':
      'Ayana Bakhtawara Jamaima Sadia Taaliah',
  'উজ্জ্বল|brilliant|चमकदार|درخشاں|ساطع|cemerlang|cemerlang|parlak|brillant':
      'Aydin Lamia Mustaneer Sani Tamazur Zahia',
  'স্বাধীন|free|स्वतंत्र|آزاد|حر|bebas|bebas|özgür|libre':
      'Azad Baree Fani Muthlaq',
  'দীপ্তিমান|shining|चमकदार|چمکدار|لامع|bersinar|bersinar|parlak|lumineux':
      'Baariq Durriyah Laamih Rakhshanda Sati Shariqah Zahirah',
  'হাস্যোজ্জ্বল|smiling|मुस्कुराता|مسکراتا|مبتسم|tersenyum|tersenyum|gülerüzlü|souriant':
      'Baasim Baasima Baseema Basemah Bassam Khandan Mubtasim Mutabassim Tabassum',
  'সৎ|virtuous|सदाचारी|نیک|فاضل|saleh|soleh|erdemli|vertueux':
      'Badeen Batula Budool Diaudin Efah Faazila Faizee Mabrura Muhsinin Muttaqin Saafia Saaih Saalih',
  'বসন্ত|spring|वसंत|بہار|ربيع|semi|bunga|ilkbahar|printemps': 'Bahaar Rabiya',
  'সমুন্নত|exalted|उच्च|بلند|رفيع|luhur|tinggi|yüce|élevé':
      'Baheen Basaud Korina Muazzama Munaf Samya',
  'সৌভাগ্যবান|fortunate|भाग्यशाली|خوش‌نصیب|محظوظ|beruntung|bertuah|talihli|chanceux':
      'Bakhtiyar Kambiz Khushbakht Mahzuz Masud Maymun Musad Muyassar Parvaiz Roozbah Sadi Saeedah Saud Taalea Yamna',
  'চিরস্থায়ী|eternal|शाश्वत|دائمی|دائم|abadi|kekal|ebedî|éternel':
      'Baqiya Javed Khalidin Khalidun Sarmadi',
  'আশীর্বাদ|blessing|आशीर्वाद|برکت|بركة|berkah|berkat|bereket|bénédiction':
      'Barakah Iniat Mubaraq Nofal',
  'তরুণ|young|युवा|جوان|شاب|muda|muda|genç|jeune':
      'Barni Ghaida Ghaydaa Sagheera Shabb',
  'সফল|successful|सफल|کامیاب|ناجح|sukses|berjaya|başarılı|prospère':
      'Baryal Faizia Kamyar Mufliha Muwaffaqa Najih Najiha Wafeeq Wafeeqa Wafeeqah Wafiqa Zaahii',
  'লুকানো|hidden|छिपा|پوشیدہ|مخفي|tersembunyi|tersembunyi|gizli|caché':
      'Batina Batinah Khani Mahjoob Mahjooba Maknoonah Rameesah',
  'সৎ|honest|ईमानदार|ایماندار|صادق|jujur|jujur|dürüst|honnête':
      'Behzad Nazihah Sadooq Saduq Shadiq Shaharun Zafrul',
  'সুবাস|fragrance|सुगंध|خوشبو|عطر|keharuman|keharuman|koku|parfum':
      'Bismal Mahek Sakeeza Shamama Shamamah Shameem',
  'বাগান|garden|बाग़|باغ|حديقة|taman|taman|bahçe|jardin':
      'Bostan Faihaa Jalsaan Jinan Rawda Rawdah',
  'সহানুভূতিশীল|compassionate|दयावान|شفیق|رحيم|penyayang|penyayang|şefkatli|compatissant':
      'Chanan Hanoon Hanoona Shafiqa',
  'প্রদীপ|lamp|दीपक|چراغ|مصباح|lampu|pelita|kandil|lampe':
      'Charagh Jhiraagh Misbaah Siraj',
  'মিষ্টি|sweet|मीठा|میٹھا|حلو|manis|manis|tatlı|doux':
      'Chasheen Hulwah Khog Nausheen Noshin Shereen Taabah',
  'হৃদয়|heart|हृदय|دل|قلب|hati|hati|kalp|cœur':
      'Dameer Dil Fouad Fuad Fuada Fuwad Wateeb',
  'প্রিয়|beloved|प्रिय|محبوب|محبوب|tercinta|tersayang|sevgili|aimé':
      'Dilara Mahbub Mahbuba Shimaz Zane',
  'উপকার|benefit|लाभ|فائدہ|نفع|manfaat|manfaat|fayda|bienfait':
      'Faid Faida Fayad Munaam Muniym Taneem',
  'ভোর|dawn|भोर|سحر|فجر|fajar|fajar|şafak|aube':
      'Fajer Falaq Nihar Sabawoon Sapeedah Sawera Zoharin Zorah Zoran',
  'ফেরেশতা|angel|फ़रिश्ता|فرشتہ|مَلَك|malaikat|malaikat|melek|ange':
      'Farishta Malaeka Malaikah Malak Malayeka',
  'বরকতময়|blessed|धन्य|بابرکت|مبارك|diberkahi|diberkati|mübarek|béni':
      'Farkhanda Mabruk Mabrukah Shaquita Yaameen',
  'সকাল|morning|सुबह|صبح|صباح|pagi|pagi|sabah|matin':
      'Gahez Ghadia Sabah Sabaha Sarish Savaira Shubhi Subh',
  'বৃষ্টি|rain|वर्षा|بارش|مطر|hujan|hujan|yağmur|pluie':
      'Ghais Ghaits Mehul Musn Musnah Raviv',
  'অভিভাবক|guardian|संरक्षक|نگہبان|حارس|penjaga|penjaga|koruyucu|gardien':
      'Hafeez Hafiz Harisah Mustahfiz Mutakaffil Rai Raqeebah Raqiba Rayia',
  'কৃতজ্ঞ|thankful|आभारी|شکرگزار|شاكر|bersyukur|bersyukur|şükreden|reconnaissant':
      'Hameda Shakira Shakoor Shakur Shakura Syakir',
  'সুন্দর|pretty|सुंदर|خوبصورت|جميل|cantik|cantik|güzel|joli':
      'Hasina Hasna Ruqa Sabha Shakeela Sonia Washma',
  'তলোয়ার|sword|तलवार|تلوار|سيف|pedang|pedang|kılıç|épée':
      'Hassam Saif Samsaam Sayf Shamsher Shamshera',
  'ক্ষমতাবান|powerful|शक्तिशाली|طاقتور|قوي|kuat|kuat|güçlü|puissant':
      'Inga Jari Qadira Qawee Sherafgan',
  'শক্তি|power|शक्ति|طاقت|قوة|kekuatan|kekuatan|güç|puissance':
      'Iqtidar Qudrat Satwat Zaamat',
  'ফুল|flower|फूल|پھول|زهرة|bunga|bunga|çiçek|fleur':
      'Ishaml Jessenia Kanval Nadyne Nawar Rowel Ubah Zahara Zenia',
  'উদারতা|generosity|उदारता|سخاوت|كرم|kedermawanan|kemurahan|cömertlik|générosité':
      'Jude Karam Sakha Sakhawat Samah',
  'চাঁদ|moon|चाँद|چاند|قمر|bulan|bulan|ay|lune':
      'Kamra Luna Mah Mahsheed Mahtab Maira Nilabh Shahraan',
  'মূল্যবান|precious|अनमोल|قیمتی|ثمين|berharga|berharga|değerli|précieux':
      'Kehara Nafeesah Nafis Sameena',
  'সবুজ|green|हरा|سبز|أخضر|hijau|hijau|yeşil|vert':
      'Khadra Shadaab Zagheefat Zarghuna',
  'কোমল|soft|मुलायम|نرم|لين|lembut|lembut|yumuşak|doux':
      'Lotfi Luthfi Magda Rakhas Yalina',
  'ইচ্ছা|wish|इच्छा|خواہش|أمنية|keinginan|hasrat|dilek|souhait':
      'Lubana Lubanah Marab Mashia Munia Tamanni',
  'কোমল|delicate|नाज़ुक|نازک|رقيق|lembut|halus|narin|délicat':
      'Lutfiyah Nazuk Rahaf Raqiqa',
  'প্রশংসা|praise|प्रशंसा|تعریف|ثناء|pujian|pujian|övgü|éloge':
      'Madhat Midha Sana Sarahna Sataish Taafeef Tareef',
  'সুরক্ষিত|protected|सुरक्षित|محفوظ|محفوظ|terlindungi|dilindungi|korunan|protégé':
      'Mahfooza Mahfoud Mahrus Masyunah Muaath Muadh Muaz',
  'সম্পদ|wealth|धन|دولت|ثروة|kekayaan|kekayaan|servet|richesse':
      'Maisarah Sarwat Sarwath Thara Tharaa Tharwah Tharwat Zareesh',
  'রানি|queen|रानी|ملکہ|ملكة|ratu|ratu|kraliçe|reine':
      'Malika Shahana Shaju Sultaanah Sultana Sulthana',
  'বিশ্বস্ত|trustworthy|भरोसेमंद|قابلِ‌اعتماد|أمين|tepercaya|amanah|güvenilir|fiable':
      'Mamoon Mamoona Mamun',
  'বিজয়ী|victorious|विजयी|فاتح|منتصر|menang|menang|muzaffer|victorieux':
      'Mansoor Muzaffar Zaafira Zafir Zafreen',
  'অনুগত|loyal|वफ़ादार|وفادار|وفي|setia|setia|sadık|fidèle': 'Masduq Mawfaa',
  'বিখ্যাত|famous|प्रसिद्ध|مشہور|مشهور|terkenal|terkenal|ünlü|célèbre':
      'Mashhur Masyhur Namvar Syahiir',
  'দৃঢ়|firm|दृढ़|مضبوط|ثابت|teguh|teguh|sağlam|ferme':
      'Mateenah Rakina Rukanah Thaabit Thabi',
  'গোলাপ|rose|गुलाब|گلاب|وردة|mawar|mawar|gül|rose':
      'Mawar Rozina Varda Vardah Wareesha',
  'রাজা|king|राजा|بادشاہ|ملك|raja|raja|kral|roi':
      'Mohtashim Shah Shaharyar Sheryar Tajwar Yardan',
  'তৃপ্ত|satisfied|संतुष्ट|مطمئن|راض|puas|puas|memnun|satisfait':
      'Muktafi Qaaniah Razia',
  'শান্ত|peaceful|शांत|پرسکون|مسالم|damai|damai|huzurlu|paisible':
      'Najhat Raha Salama Selma',
  'তারা|star|तारा|ستارہ|نجم|bintang|bintang|yıldız|étoile':
      'Najm Najma Najmii Najmiyyah Nedjma Souhayla Tara Thoraya Thuraya',
  'উচ্চ|high|ऊँचा|بلند|عال|tinggi|tinggi|yüksek|élevé':
      'Nawaf Rafee Rafiah Ramah Shahiq Ulwaan Yafiah',
  'বিজয়ী|winner|विजेता|فاتح|فائز|pemenang|pemenang|kazanan|gagnant':
      'Nuwaylah Rabiha Zhafir',
  'ধৈর্যশীল|patient|धैर्यवान|صابر|صبور|sabar|sabar|sabırlı|patient':
      'Saabira Sabir Saboor Shabuur',
};
