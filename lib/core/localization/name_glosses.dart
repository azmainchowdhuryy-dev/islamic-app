import 'noori_labels.dart';

// Short editorial glosses based on the existing Noori names, in extensionLocales order.
// These are not Quran or hadith translations. Keep the two Al-Majid entries distinct.
const nameGlosses = <int, List<String>>{
  1: ["Allah", "Allah", "Allah", "Allah"], // Allah
  2: [
    "Yang Maha Pengasih",
    "Yang Maha Pemurah",
    "Rahmeti sonsuz olan",
    "Le Tout Miséricordieux",
  ], // Ar-Rahman
  3: [
    "Yang Maha Penyayang",
    "Yang Maha Mengasihani",
    "Çok merhametli olan",
    "Le Très Miséricordieux",
  ], // Ar-Raheem
  4: [
    "Yang Maha Merajai",
    "Yang Maha Merajai",
    "Mülkün sahibi",
    "Le Roi",
  ], // Al-Malik
  5: [
    "Yang Maha Suci",
    "Yang Maha Suci",
    "Her türlü eksiklikten uzak olan",
    "Le Très Saint",
  ], // Al-Quddus
  6: [
    "Yang Maha Memberi Keselamatan",
    "Yang Maha Sejahtera",
    "Esenlik veren",
    "La Source de paix",
  ], // As-Salam
  7: [
    "Yang Maha Memberi Keamanan",
    "Yang Maha Memberi Keamanan",
    "Güven veren",
    "Celui qui accorde la sécurité",
  ], // Al-Mumin
  8: [
    "Yang Maha Memelihara",
    "Yang Maha Memelihara",
    "Gözetip koruyan",
    "Le Protecteur",
  ], // Al-Muhaymin
  9: [
    "Yang Maha Perkasa",
    "Yang Maha Perkasa",
    "Mutlak güç sahibi",
    "Le Tout-Puissant",
  ], // Al-Aziz
  10: [
    "Yang Maha Kuasa atas segala sesuatu",
    "Yang Maha Berkuasa atas segala sesuatu",
    "Dilediğini yaptıran",
    "Celui qui impose Sa volonté",
  ], // Al-Jabbar
  11: [
    "Yang Maha Megah",
    "Yang Maha Megah",
    "Büyüklükte eşsiz olan",
    "Le Suprême",
  ], // Al-Mutakabbir
  12: [
    "Yang Maha Pencipta",
    "Yang Maha Pencipta",
    "Yaratan",
    "Le Créateur",
  ], // Al-Khaliq
  13: [
    "Yang mengadakan dari ketiadaan",
    "Yang mengadakan daripada tiada",
    "Yoktan var eden",
    "Celui qui donne l’existence",
  ], // Al-Bari
  14: [
    "Yang Maha Membentuk Rupa",
    "Yang Maha Membentuk Rupa",
    "Şekil veren",
    "Celui qui donne forme",
  ], // Al-Musawwir
  15: [
    "Yang Maha Pengampun",
    "Yang Maha Pengampun",
    "Çok bağışlayan",
    "Celui qui ne cesse de pardonner",
  ], // Al-Ghaffar
  16: [
    "Yang Maha Menundukkan",
    "Yang Maha Menundukkan",
    "Her şeye galip gelen",
    "Le Dominateur",
  ], // Al-Qahhar
  17: [
    "Yang Maha Pemberi Karunia",
    "Yang Maha Mengurniakan",
    "Karşılıksız veren",
    "Le Grand Donateur",
  ], // Al-Wahhab
  18: [
    "Yang Maha Pemberi Rezeki",
    "Yang Maha Pemberi Rezeki",
    "Rızık veren",
    "Celui qui pourvoit aux besoins",
  ], // Ar-Razzaq
  19: [
    "Yang Maha Pembuka",
    "Yang Maha Pembuka",
    "Hayır kapılarını açan",
    "Celui qui ouvre les portes",
  ], // Al-Fattah
  20: [
    "Yang Maha Mengetahui",
    "Yang Maha Mengetahui",
    "Her şeyi bilen",
    "L’Omniscient",
  ], // Al-Alim
  21: [
    "Yang Maha Menyempitkan",
    "Yang Maha Menyempitkan",
    "Daraltan",
    "Celui qui restreint",
  ], // Al-Qabid
  22: [
    "Yang Maha Melapangkan",
    "Yang Maha Melapangkan",
    "Genişleten",
    "Celui qui accorde l’abondance",
  ], // Al-Basit
  23: [
    "Yang Maha Merendahkan",
    "Yang Maha Merendahkan",
    "Alçaltan",
    "Celui qui abaisse",
  ], // Al-Khafid
  24: [
    "Yang Maha Meninggikan",
    "Yang Maha Meninggikan",
    "Yükselten",
    "Celui qui élève",
  ], // Ar-Rafi
  25: [
    "Yang Maha Memuliakan",
    "Yang Maha Memuliakan",
    "İzzet veren",
    "Celui qui honore",
  ], // Al-Muizz
  26: [
    "Yang Maha Menghinakan",
    "Yang Maha Menghinakan",
    "Zillete düşüren",
    "Celui qui humilie",
  ], // Al-Mudhill
  27: [
    "Yang Maha Mendengar",
    "Yang Maha Mendengar",
    "Her şeyi işiten",
    "Celui qui entend tout",
  ], // As-Sami
  28: [
    "Yang Maha Melihat",
    "Yang Maha Melihat",
    "Her şeyi gören",
    "Celui qui voit tout",
  ], // Al-Basir
  29: [
    "Yang Maha Menetapkan Hukum",
    "Yang Maha Menghukum",
    "Hüküm veren",
    "Le Juge",
  ], // Al-Hakam
  30: [
    "Yang Maha Adil",
    "Yang Maha Adil",
    "Mutlak adalet sahibi",
    "Le Juste",
  ], // Al-Adl
  31: [
    "Yang Maha Lembut",
    "Yang Maha Halus",
    "Lütfu ince olan",
    "Le Subtil",
  ], // Al-Latif
  32: [
    "Yang Maha Mengetahui segala rahasia",
    "Yang Maha Mengetahui segala rahsia",
    "Her şeyden haberdar olan",
    "Celui qui connaît toute chose",
  ], // Al-Khabir
  33: [
    "Yang Maha Penyantun",
    "Yang Maha Penyantun",
    "Ceza vermekte acele etmeyen",
    "Le Longanime",
  ], // Al-Halim
  34: [
    "Yang Maha Agung",
    "Yang Maha Agung",
    "Azamet sahibi",
    "L’Immense",
  ], // Al-Azim
  35: [
    "Yang Maha Mengampuni",
    "Yang Maha Mengampuni",
    "Bağışlayan",
    "Le Pardonneur",
  ], // Al-Ghafur
  36: [
    "Yang Maha Menghargai kebaikan",
    "Yang Maha Menghargai kebaikan",
    "İyiliğe bol karşılık veren",
    "Celui qui récompense les bonnes actions",
  ], // Ash-Shakur
  37: [
    "Yang Maha Tinggi",
    "Yang Maha Tinggi",
    "Çok yüce olan",
    "Le Très-Haut",
  ], // Al-Ali
  38: [
    "Yang Maha Besar",
    "Yang Maha Besar",
    "Çok büyük olan",
    "Le Très Grand",
  ], // Al-Kabir
  39: [
    "Yang Maha Menjaga",
    "Yang Maha Menjaga",
    "Koruyup saklayan",
    "Le Gardien",
  ], // Al-Hafiz
  40: [
    "Yang Maha Pemberi Kecukupan",
    "Yang Maha Pemberi Kecukupan",
    "Azık veren",
    "Celui qui nourrit",
  ], // Al-Muqit
  41: [
    "Yang Maha Membuat Perhitungan",
    "Yang Maha Menghitung",
    "Hesaba çeken",
    "Celui qui demande des comptes",
  ], // Al-Hasib
  42: [
    "Yang Maha Luhur",
    "Yang Maha Mulia",
    "Celâl sahibi",
    "Le Majestueux",
  ], // Al-Jalil
  43: [
    "Yang Maha Pemurah",
    "Yang Maha Pemurah",
    "Çok cömert olan",
    "Le Généreux",
  ], // Al-Karim
  44: [
    "Yang Maha Mengawasi",
    "Yang Maha Mengawasi",
    "Her şeyi gözeten",
    "Le Vigilant",
  ], // Ar-Raqib
  45: [
    "Yang Maha Mengabulkan doa",
    "Yang Maha Memperkenankan doa",
    "Duaları kabul eden",
    "Celui qui exauce",
  ], // Al-Mujib
  46: [
    "Yang Maha Luas",
    "Yang Maha Luas",
    "Her şeyi kuşatan",
    "Celui qui embrasse toute chose",
  ], // Al-Wasi
  47: [
    "Yang Maha Bijaksana",
    "Yang Maha Bijaksana",
    "Hikmet sahibi",
    "Le Sage",
  ], // Al-Hakim
  48: [
    "Yang Maha Mencintai",
    "Yang Maha Mengasihi",
    "Çok seven",
    "Le Très Aimant",
  ], // Al-Wadud
  49: [
    "Yang Maha Agung dan Mulia",
    "Yang Maha Agung dan Mulia",
    "Şanı yüce olan",
    "Le Glorieux",
  ], // Al-Majid
  50: [
    "Yang Maha Membangkitkan",
    "Yang Maha Membangkitkan",
    "Diriltip kaldıran",
    "Celui qui ressuscite",
  ], // Al-Baith
  51: [
    "Yang Maha Menyaksikan",
    "Yang Maha Menyaksikan",
    "Her şeye şahit olan",
    "Le Témoin",
  ], // Ash-Shahid
  52: [
    "Yang Maha Benar",
    "Yang Maha Benar",
    "Mutlak gerçek",
    "La Vérité",
  ], // Al-Haqq
  53: [
    "Yang Maha Mengurus",
    "Yang Maha Mengurus",
    "Kendisine güvenilip dayanılan",
    "Le Garant",
  ], // Al-Wakil
  54: [
    "Yang Maha Kuat",
    "Yang Maha Kuat",
    "Mutlak kuvvet sahibi",
    "Le Très Fort",
  ], // Al-Qawiyy
  55: [
    "Yang Maha Kokoh",
    "Yang Maha Teguh",
    "Kudreti sarsılmaz olan",
    "L’Inébranlable",
  ], // Al-Matin
  56: [
    "Yang Maha Melindungi",
    "Yang Maha Melindungi",
    "Dost ve yardımcı olan",
    "L’Ami protecteur",
  ], // Al-Waliyy
  57: [
    "Yang Maha Terpuji",
    "Yang Maha Terpuji",
    "Övgüye layık olan",
    "Le Digne de louange",
  ], // Al-Hamid
  58: [
    "Yang Maha Menghitung",
    "Yang Maha Menghitung",
    "Her şeyi tek tek sayan",
    "Celui qui dénombre toute chose",
  ], // Al-Muhsi
  59: [
    "Yang Maha Memulai penciptaan",
    "Yang Maha Memulakan penciptaan",
    "İlk defa yaratan",
    "Celui qui commence la création",
  ], // Al-Mubdi
  60: [
    "Yang Maha Mengembalikan",
    "Yang Maha Mengembalikan",
    "Yeniden yaratan",
    "Celui qui renouvelle la création",
  ], // Al-Muid
  61: [
    "Yang Maha Menghidupkan",
    "Yang Maha Menghidupkan",
    "Hayat veren",
    "Celui qui donne la vie",
  ], // Al-Muhyi
  62: [
    "Yang Maha Mematikan",
    "Yang Maha Mematikan",
    "Ölümü veren",
    "Celui qui donne la mort",
  ], // Al-Mumit
  63: [
    "Yang Maha Hidup",
    "Yang Maha Hidup",
    "Daima diri olan",
    "Le Vivant",
  ], // Al-Hayy
  64: [
    "Yang Maha Berdiri Sendiri",
    "Yang Maha Berdiri Sendiri",
    "Varlığı kendinden olan",
    "Celui qui subsiste par Lui-même",
  ], // Al-Qayyum
  65: [
    "Yang Maha Menemukan",
    "Yang Maha Menemui",
    "Dilediğini bulan",
    "Celui qui trouve toute chose",
  ], // Al-Wajid
  66: [
    "Yang Maha Mulia",
    "Yang Maha Mulia",
    "Şeref ve kerem sahibi",
    "Le Noble",
  ], // Al-Majid
  67: ["Yang Maha Esa", "Yang Maha Esa", "Bir olan", "L’Unique"], // Al-Wahid
  68: [
    "Tempat bergantung segala sesuatu",
    "Tempat bergantung segala makhluk",
    "Her şeyin kendisine muhtaç olduğu",
    "Le Refuge éternel",
  ], // As-Samad
  69: [
    "Yang Maha Kuasa",
    "Yang Maha Berkuasa",
    "Her şeye gücü yeten",
    "Le Puissant",
  ], // Al-Qadir
  70: [
    "Yang Maha Berkuasa mutlak",
    "Yang Maha Berkuasa mutlak",
    "Kudreti sınırsız olan",
    "L’Omnipotent",
  ], // Al-Muqtadir
  71: [
    "Yang Maha Mendahulukan",
    "Yang Maha Mendahulukan",
    "Öne alan",
    "Celui qui fait avancer",
  ], // Al-Muqaddim
  72: [
    "Yang Maha Mengakhirkan",
    "Yang Maha Mengakhirkan",
    "Geri bırakan",
    "Celui qui retarde",
  ], // Al-Muakhkhir
  73: [
    "Yang Maha Awal",
    "Yang Maha Awal",
    "İlk olan",
    "Le Premier",
  ], // Al-Awwal
  74: [
    "Yang Maha Akhir",
    "Yang Maha Akhir",
    "Son olan",
    "Le Dernier",
  ], // Al-Akhir
  75: [
    "Yang Maha Nyata",
    "Yang Maha Nyata",
    "Varlığı açık olan",
    "L’Apparent",
  ], // Az-Zahir
  76: [
    "Yang Maha Tersembunyi",
    "Yang Maha Tersembunyi",
    "Gizli olan",
    "Le Caché",
  ], // Al-Batin
  77: [
    "Yang Maha Memerintah",
    "Yang Maha Mentadbir",
    "Kâinatı yöneten",
    "Celui qui gouverne",
  ], // Al-Wali
  78: [
    "Yang Maha Luhur",
    "Yang Maha Tinggi",
    "Her şeyden yüce olan",
    "Le Très Élevé",
  ], // Al-Mutaali
  79: [
    "Yang Maha Melimpahkan Kebaikan",
    "Yang Maha Melimpahkan Kebaikan",
    "İyiliği bol olan",
    "La Source de bonté",
  ], // Al-Barr
  80: [
    "Yang Maha Penerima Tobat",
    "Yang Maha Penerima Taubat",
    "Tövbeleri kabul eden",
    "Celui qui accepte le repentir",
  ], // At-Tawwab
  81: [
    "Yang Maha Memberi Balasan",
    "Yang Maha Membalas",
    "Haksızlığın cezasını veren",
    "Celui qui rétribue les injustices",
  ], // Al-Muntaqim
  82: [
    "Yang Maha Pemaaf",
    "Yang Maha Pemaaf",
    "Çok affeden",
    "Celui qui efface les fautes",
  ], // Al-Afuww
  83: [
    "Yang Maha Pengasih",
    "Yang Maha Belas Kasihan",
    "Çok şefkatli olan",
    "Le Très Compatissant",
  ], // Ar-Rauf
  84: [
    "Pemilik seluruh kerajaan",
    "Pemilik seluruh kerajaan",
    "Mülkün mutlak sahibi",
    "Le Maître de la souveraineté",
  ], // Malik-ul-Mulk
  85: [
    "Pemilik keagungan dan kemuliaan",
    "Pemilik keagungan dan kemuliaan",
    "Celâl ve ikram sahibi",
    "Le Seigneur de majesté et de générosité",
  ], // Dhul-Jalali wal-Ikram
  86: [
    "Yang Maha Menegakkan Keadilan",
    "Yang Maha Menegakkan Keadilan",
    "Adaletle hükmeden",
    "L’Équitable",
  ], // Al-Muqsit
  87: [
    "Yang Maha Mengumpulkan",
    "Yang Maha Menghimpunkan",
    "Bir araya toplayan",
    "Celui qui rassemble",
  ], // Al-Jami
  88: [
    "Yang Maha Kaya",
    "Yang Maha Kaya",
    "Hiçbir şeye muhtaç olmayan",
    "Celui qui se suffit à Lui-même",
  ], // Al-Ghani
  89: [
    "Yang Maha Memberi Kekayaan",
    "Yang Maha Mengurniakan Kekayaan",
    "Zenginlik veren",
    "Celui qui enrichit",
  ], // Al-Mughni
  90: [
    "Yang Maha Mencegah",
    "Yang Maha Menghalang",
    "Engelleyen",
    "Celui qui empêche",
  ], // Al-Mani
  91: [
    "Yang Maha Kuasa menimpakan mudarat",
    "Yang Maha Berkuasa mendatangkan mudarat",
    "Zarar vermeye gücü yeten",
    "Celui qui peut éprouver par le mal",
  ], // Ad-Darr
  92: [
    "Yang Maha Memberi Manfaat",
    "Yang Maha Memberi Manfaat",
    "Fayda veren",
    "Celui qui accorde le bien",
  ], // An-Nafi
  93: [
    "Yang Maha Bercahaya",
    "Yang Maha Bercahaya",
    "Nur olan",
    "La Lumière",
  ], // An-Nur
  94: [
    "Yang Maha Memberi Petunjuk",
    "Yang Maha Memberi Petunjuk",
    "Hidayet veren",
    "Le Guide",
  ], // Al-Hadi
  95: [
    "Yang Maha Mencipta tanpa contoh",
    "Yang Maha Mencipta tanpa contoh",
    "Örneksiz yaratan",
    "Le Créateur sans modèle",
  ], // Al-Badi
  96: [
    "Yang Maha Kekal",
    "Yang Maha Kekal",
    "Sonsuz olan",
    "L’Éternel",
  ], // Al-Baqi
  97: [
    "Yang Maha Mewarisi",
    "Yang Maha Mewarisi",
    "Her şeyin vârisi",
    "L’Héritier",
  ], // Al-Warith
  98: [
    "Yang Maha Membimbing ke jalan benar",
    "Yang Maha Membimbing ke jalan yang benar",
    "Doğru yolu gösteren",
    "Celui qui guide vers la voie droite",
  ], // Ar-Rashid
  99: [
    "Yang Maha Sabar",
    "Yang Maha Sabar",
    "Sabrı sonsuz olan",
    "Le Patient",
  ], // As-Sabur
};
String? nameGloss(int number, String language) {
  final index = extensionLocales.indexOf(language);
  return index < 0 ? null : nameGlosses[number]?[index];
}
