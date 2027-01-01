// Original reading summaries. The referenced Arabic and translations are
// rendered separately by the same offline reader used for other lessons.
typedef Episode = ({String range, String bn, String en, List<String> verses});
const biographies = <String, List<Episode>>{
  'prophets/Adam': [
    (
      range: "2:30-33",
      bn:
          "আল্লাহ ফেরেশতাদের জানালেন, তিনি পৃথিবীতে খলিফা স্থাপন করবেন। তিনি আদমকে বিভিন্ন জিনিসের নাম শেখালেন। ফেরেশতারা নিজেদের জ্ঞানের সীমা স্বীকার করলে আদম তাঁদের সেই নামগুলো জানালেন।",
      en:
          "Allah announced that He would place a successor on earth. He taught Adam the names, and Adam told them to the angels after they acknowledged the limits of their knowledge.",
      verses: ["2:30", "2:31", "2:32", "2:33"],
    ),
    (
      range: "2:34-36",
      bn:
          "আল্লাহর আদেশে ফেরেশতারা আদমকে সিজদা করলেন। ইবলিস অহংকার করে অস্বীকার করল। জান্নাতে আদম ও তাঁর স্ত্রীকে একটি গাছের কাছে যেতে নিষেধ করা হয়েছিল। শয়তানের প্ররোচনায় তাঁরা ভুল করলেন।",
      en:
          "The angels prostrated at Allah’s command. Iblis refused out of pride. In the Garden, Adam and his wife were warned to avoid one tree, but Satan caused them to slip.",
      verses: ["2:34", "2:35", "2:36"],
    ),
    (
      range: "7:23 2:37",
      bn:
          "দুজনেই নিজেদের অন্যায় স্বীকার করে ক্ষমা ও দয়া চাইলেন। আদম তাঁর রবের কাছ থেকে কিছু বাণী শিখলেন। আল্লাহ তাঁর তওবা কবুল করলেন।",
      en:
          "Both acknowledged their wrong and asked for forgiveness and mercy. Adam received words from his Lord, who accepted his repentance.",
      verses: ["7:23", "2:37"],
    ),
  ],
  'prophets/Idris': [
    (
      range: "19:56-57",
      bn:
          "সূরা মারইয়ামে ইদরিসকে সত্যনিষ্ঠ নবী হিসেবে স্মরণ করা হয়েছে। আল্লাহ তাঁকে উচ্চ মর্যাদায় উন্নীত করেন।",
      en:
          "Surah Maryam remembers Idris as a man of truth and a prophet. Allah raised him to a high station.",
      verses: ["19:56", "19:57"],
    ),
    (
      range: "21:85-86",
      bn:
          "ইসমাইল ও যুলকিফলের সঙ্গে তাঁর ধৈর্যের কথাও এসেছে। আল্লাহ তাঁদের সৎকর্মশীল বলে উল্লেখ করে নিজের রহমতে অন্তর্ভুক্ত করেন।",
      en:
          "Alongside Ismail and Dhul-Kifl, he is remembered for patience. Allah counted them among the righteous and admitted them into His mercy.",
      verses: ["21:85", "21:86"],
    ),
  ],
  'prophets/Nuh': [
    (
      range: "71:1-12",
      bn:
          "নূহ তাঁর জাতিকে শাস্তি আসার আগে সতর্ক করলেন। দিনরাত, প্রকাশ্যে ও গোপনে তিনি তাদের আল্লাহর ইবাদত ও ক্ষমা প্রার্থনার আহ্বান জানালেন। অনেকেই কানে আঙুল দিয়ে মুখ ফিরিয়ে নিল।",
      en:
          "Nuh warned his people before punishment came. Day and night, publicly and privately, he called them to worship Allah and seek forgiveness. Many stopped their ears.",
      verses: [
        "71:1",
        "71:2",
        "71:3",
        "71:4",
        "71:5",
        "71:6",
        "71:7",
        "71:8",
        "71:9",
        "71:10",
        "71:11",
        "71:12",
      ],
    ),
    (
      range: "11:36-41",
      bn:
          "আল্লাহ জানালেন, যারা ইতিমধ্যে ঈমান এনেছে তাদের বাইরে আর কেউ ঈমান আনবে না। লোকদের উপহাসের মধ্যেও নূহ ওহির নির্দেশে নৌকা বানালেন। পানি উঠলে তিনি মুমিনদের নিয়ে তাতে উঠলেন।",
      en:
          "Allah told Nuh that no more of his people would believe. Despite ridicule, he built the ark under divine direction and boarded with the believers when the flood came.",
      verses: ["11:36", "11:37", "11:38", "11:39", "11:40", "11:41"],
    ),
    (
      range: "11:42-44",
      bn:
          "ঢেউয়ের মধ্যে নূহ তাঁর ছেলেকে নৌকায় ডাকলেন। ছেলে পাহাড়ে আশ্রয় নিতে চাইল। একটি ঢেউ তাদের আলাদা করে দিল। পরে পানি নেমে গেলে নৌকা জুদি পাহাড়ে স্থির হলো।",
      en:
          "Nuh called his son aboard. His son sought refuge on a mountain, but a wave separated them and he drowned. When the waters subsided, the ark rested on Judi.",
      verses: ["11:42", "11:43", "11:44"],
    ),
  ],
  'prophets/Hud': [
    (
      range: "7:65-69",
      bn:
          "আদ জাতির কাছে তাদেরই একজন হুদকে পাঠানো হয়েছিল। নেতারা তাঁকে মিথ্যাবাদী বললে তিনি নিজেকে বিশ্বস্ত উপদেশদাতা হিসেবে পরিচয় দিলেন। নূহের জাতির পর তারা যে শক্তি ও সুযোগ পেয়েছিল, তা স্মরণ করালেন।",
      en:
          "Hud was sent to his own people, Ad. When their leaders accused him of lying, he described himself as a trustworthy adviser and recalled the strength they had been given after the people of Nuh.",
      verses: ["7:65", "7:66", "7:67", "7:68", "7:69"],
    ),
    (
      range: "7:70-72",
      bn:
          "লোকেরা পূর্বপুরুষের উপাস্য ত্যাগে আপত্তি জানিয়ে শাস্তি দেখতে চাইল। আল্লাহ নিজের দয়ায় হুদ ও তাঁর সঙ্গীদের রক্ষা করলেন। যারা নিদর্শন অস্বীকার করেছিল তারা ধ্বংস হলো।",
      en:
          "His people insisted on their ancestral gods and challenged him to bring the punishment. Allah saved Hud and his companions by His mercy and destroyed those who denied His signs.",
      verses: ["7:70", "7:71", "7:72"],
    ),
  ],
  'prophets/Salih': [
    (
      range: "7:73-76",
      bn:
          "সামুদ জাতিকে সালিহ এক আল্লাহর ইবাদতের আহ্বান জানালেন। তারা সমতলে প্রাসাদ বানাত আর পাহাড় কেটে ঘর তৈরি করত। নিদর্শন হিসেবে আসা উটনীকে অবাধে চরতে দিতে বললেন তিনি।",
      en:
          "Salih called Thamud to worship Allah alone. They built palaces on the plains and carved homes in the mountains. He asked them to leave the she-camel, a divine sign, free to graze.",
      verses: ["7:73", "7:74", "7:75", "7:76"],
    ),
    (
      range: "7:77-79",
      bn:
          "সতর্কতা অমান্য করে তারা উটনীটিকে হত্যা করল এবং শাস্তি দাবি করল। ভূমিকম্পে তাদের মৃত্যু হলো। বিদায়ের সময় সালিহ স্মরণ করলেন, তিনি তাদের কাছে তাঁর রবের বার্তা পৌঁছে দিয়েছিলেন।",
      en:
          "They killed the she-camel and demanded punishment. An earthquake overtook them. As he turned away, Salih recalled having conveyed his Lord’s message to them.",
      verses: ["7:77", "7:78", "7:79"],
    ),
  ],
  'prophets/Ibrahim': [
    (
      range: "6:75-79",
      bn:
          "একটি নক্ষত্র, চাঁদ ও সূর্য একে একে অস্ত গেল। ইবরাহিম তাঁর জাতির সামনে বোঝালেন কেন অস্ত যায় এমন কিছু তাঁর উপাস্য হতে পারে না। তিনি আকাশ ও পৃথিবীর স্রষ্টার দিকে মুখ ফেরালেন।",
      en:
          "A star, the moon and the sun each set. Ibrahim showed his people why he would not worship what disappears and turned to the Creator of the heavens and earth.",
      verses: ["6:75", "6:76", "6:77", "6:78", "6:79"],
    ),
    (
      range: "21:51-70",
      bn:
          "ইবরাহিম তাঁর পিতা ও জাতিকে মূর্তিপূজা নিয়ে প্রশ্ন করলেন। বড় মূর্তিটি রেখে বাকিগুলো ভাঙার পর তিনি লোকদের মূর্তিগুলোকেই জিজ্ঞেস করতে বললেন। তারা তাঁকে আগুনে পোড়াতে চাইলে আল্লাহ আগুনকে তাঁর জন্য শীতল ও নিরাপদ করলেন।",
      en:
          "Ibrahim questioned his father and people about their idols. After breaking all but the largest, he challenged them to ask the idols themselves. When they tried to burn him, Allah made the fire cool and safe.",
      verses: [
        "21:51",
        "21:52",
        "21:53",
        "21:54",
        "21:55",
        "21:56",
        "21:57",
        "21:58",
        "21:59",
        "21:60",
        "21:61",
        "21:62",
        "21:63",
        "21:64",
        "21:65",
        "21:66",
        "21:67",
        "21:68",
        "21:69",
        "21:70",
      ],
    ),
    (
      range: "2:127-129",
      bn:
          "ইসমাইলের সঙ্গে কাবার ভিত্তি তোলার সময় দুজনে কাজটি কবুল করার দোয়া করলেন। নিজেদের বংশধরদের মধ্য থেকে এমন একজন রাসুল চাইলেন যিনি তাদের কিতাব ও প্রজ্ঞা শেখাবেন।",
      en:
          "As Ibrahim and Ismail raised the foundations of the House, they prayed for acceptance and for a messenger among their descendants to teach the Book and wisdom.",
      verses: ["2:127", "2:128", "2:129"],
    ),
  ],
  'prophets/Lut': [
    (
      range: "11:77-80",
      bn:
          "ফেরেশতারা অতিথি হয়ে এলে লুত তাঁদের নিরাপত্তা নিয়ে উদ্বিগ্ন হলেন। তাঁর জাতির লোকেরা ছুটে এলে তিনি তাদের আল্লাহকে ভয় করতে এবং অতিথিদের সামনে তাঁকে অপমান না করতে অনুরোধ করলেন।",
      en:
          "Lut was distressed for his guests’ safety. As his people rushed to his home, he appealed to them to fear Allah and spare him humiliation before his guests.",
      verses: ["11:77", "11:78", "11:79", "11:80"],
    ),
    (
      range: "11:81-83",
      bn:
          "অতিথিরা নিজেদের আল্লাহর দূত বলে পরিচয় দিলেন। তাঁরা লুতকে রাতেই পরিবার নিয়ে বেরিয়ে যেতে বললেন। তাঁর স্ত্রী শাস্তি থেকে রেহাই পাননি। ভোরে জনপদের ওপর শাস্তি এল।",
      en:
          "The guests identified themselves as messengers of Allah and directed Lut to leave with his family at night. His wife shared the fate of the town when punishment came at dawn.",
      verses: ["11:81", "11:82", "11:83"],
    ),
  ],
  'prophets/Ismail': [
    (
      range: "2:127-129",
      bn:
          "পিতা ইবরাহিমের সঙ্গে ইসমাইল কাবার ভিত্তি তুলেছিলেন। তাঁরা আল্লাহর কাছে কাজটি কবুল করার আবেদন করলেন এবং ইবাদতের পদ্ধতি শিখিয়ে দিতে বললেন।",
      en:
          "Ismail helped his father Ibrahim raise the foundations of the House. Together they asked Allah to accept their work and show them the rites of worship.",
      verses: ["2:127", "2:128", "2:129"],
    ),
    (
      range: "19:54-55",
      bn:
          "কুরআন ইসমাইলকে প্রতিশ্রুতি রক্ষাকারী রাসুল ও নবী বলে পরিচয় দেয়। তিনি পরিবারকে সালাত ও যাকাতের নির্দেশ দিতেন। তাঁর রব তাঁর ওপর সন্তুষ্ট ছিলেন।",
      en:
          "The Quran describes Ismail as a messenger and prophet true to his promises. He urged his family to pray and give zakat, and his Lord was pleased with him.",
      verses: ["19:54", "19:55"],
    ),
  ],
  'prophets/Ishaq': [
    (
      range: "11:71-73",
      bn:
          "ইবরাহিমের স্ত্রীকে ফেরেশতারা ইসহাকের জন্মের এবং তাঁর পরে ইয়াকুবের সুসংবাদ দিলেন। বৃদ্ধ বয়সে সন্তান হওয়ার সংবাদে তিনি বিস্মিত হলে তাঁরা আল্লাহর রহমত ও বরকতের কথা স্মরণ করালেন।",
      en:
          "Angels gave Ibrahim’s wife news of Ishaq and, after him, Yaqub. Surprised at the prospect of a child in old age, she was reminded of Allah’s mercy and blessings.",
      verses: ["11:71", "11:72", "11:73"],
    ),
    (
      range: "37:112-113",
      bn:
          "ইসহাককে সৎকর্মশীলদের অন্তর্ভুক্ত একজন নবী বলা হয়েছে। আল্লাহ ইবরাহিম ও ইসহাককে বরকত দেন। তাঁদের বংশধরদের মধ্যে সৎকর্মশীল এবং নিজের প্রতি অন্যায়কারী উভয়ের কথাই এসেছে।",
      en:
          "Ishaq was announced as a prophet among the righteous. Allah blessed him and Ibrahim, while distinguishing between descendants who did good and those who wronged themselves.",
      verses: ["37:112", "37:113"],
    ),
  ],
  'prophets/Yaqub': [
    (
      range: "12:16-18",
      bn:
          "ছেলেরা রাতে কাঁদতে কাঁদতে ইউসুফের জামায় মিথ্যা রক্ত লাগিয়ে আনল। তারা বলল নেকড়ে তাঁকে খেয়েছে। ইয়াকুব তাদের কথায় ভরসা করলেন না। তিনি ধৈর্য ধরলেন এবং আল্লাহর সাহায্য চাইলেন।",
      en:
          "His sons returned at night with false blood on Yusuf’s shirt, claiming a wolf had eaten him. Yaqub doubted their story, chose patience and sought Allah’s help.",
      verses: ["12:16", "12:17", "12:18"],
    ),
    (
      range: "12:83-87 12:93-96",
      bn:
          "শোকে তাঁর দৃষ্টিশক্তি ক্ষীণ হয়ে গেলেও ইয়াকুব আশা ছাড়েননি। ছেলেদের ইউসুফ ও তাঁর ভাইয়ের সন্ধানে পাঠালেন। পরে ইউসুফের জামা মুখে রাখলে তাঁর দৃষ্টি ফিরে এল।",
      en:
          "Grief cost Yaqub his sight, but he sent his sons to seek Yusuf and his brother without despairing of Allah’s mercy. His sight returned when Yusuf’s shirt was laid over his face.",
      verses: [
        "12:83",
        "12:84",
        "12:85",
        "12:86",
        "12:87",
        "12:93",
        "12:94",
        "12:95",
        "12:96",
      ],
    ),
    (
      range: "2:133",
      bn:
          "মৃত্যুর সময় ইয়াকুব সন্তানদের জিজ্ঞেস করলেন তাঁর পরে তারা কার ইবাদত করবে। তারা এক আল্লাহর ইবাদতে অটল থাকার কথা জানাল।",
      en:
          "As death approached, Yaqub asked his children whom they would worship after him. They affirmed their devotion to the one God.",
      verses: ["2:133"],
    ),
  ],
  'prophets/Yusuf': [
    (
      range: "12:4-6 12:15-19",
      bn:
          "ইউসুফ স্বপ্নে এগারোটি নক্ষত্র, সূর্য ও চাঁদকে তাঁর সামনে সিজদা করতে দেখলেন। পিতা তাঁকে স্বপ্নটি ভাইদের কাছে না বলতে বললেন। পরে ভাইয়েরা তাঁকে কূপে ফেলে দিলে এক কাফেলার পানি সংগ্রহকারী তাঁকে খুঁজে পেল।",
      en:
          "Yusuf saw eleven stars, the sun and the moon prostrating before him in a dream. His father cautioned him against telling his brothers. Later they left him in a well, where a caravan’s water carrier found him.",
      verses: [
        "12:4",
        "12:5",
        "12:6",
        "12:15",
        "12:16",
        "12:17",
        "12:18",
        "12:19",
      ],
    ),
    (
      range: "12:32-35 12:54-56",
      bn:
          "অন্যায়ের আহ্বানে সাড়া দেওয়ার চেয়ে ইউসুফ কারাগারকে পছন্দ করলেন। পরে রাজা তাঁর সঙ্গে কথা বলে তাঁকে আস্থাভাজন বলে স্বীকার করলেন। ইউসুফ দেশের ভাণ্ডারের দায়িত্ব চাইলেন।",
      en:
          "Yusuf preferred prison to giving in to wrongdoing. Later the king spoke with him and declared him trustworthy. Yusuf asked to manage the storehouses of the land.",
      verses: ["12:32", "12:33", "12:34", "12:35", "12:54", "12:55", "12:56"],
    ),
    (
      range: "12:89-101",
      bn:
          "পরিচয় প্রকাশের পর ভাইয়েরা নিজেদের ভুল স্বীকার করল। ইউসুফ তাদের ভর্ৎসনা করলেন না। পরিবার আবার একত্র হলে শৈশবের স্বপ্নের অর্থ বুঝতে পারলেন। তিনি আল্লাহর অনুগ্রহ স্মরণ করে সৎকর্মশীলদের সঙ্গ চাইলেন।",
      en:
          "When Yusuf disclosed his identity, his brothers admitted their wrong and he spared them reproach. Reunited with his family, he recognised the fulfilment of his dream and prayed to join the righteous.",
      verses: [
        "12:89",
        "12:90",
        "12:91",
        "12:92",
        "12:93",
        "12:94",
        "12:95",
        "12:96",
        "12:97",
        "12:98",
        "12:99",
        "12:100",
        "12:101",
      ],
    ),
  ],
  'prophets/Ayyub': [
    (
      range: "21:83-84",
      bn:
          "দীর্ঘ কষ্টের মধ্যে আইয়ুব তাঁর রবের কাছে নিজের অসহায়তার কথা জানালেন এবং তাঁর দয়ার কথা স্মরণ করলেন। আল্লাহ তাঁর ডাকে সাড়া দিয়ে কষ্ট দূর করলেন এবং তাঁকে তাঁর পরিবার ও আরও সমপরিমাণ দান করলেন।",
      en:
          "In distress Ayyub called out to his Lord, appealing to His mercy. Allah relieved his suffering and restored his family to him, giving him as many more.",
      verses: ["21:83", "21:84"],
    ),
    (
      range: "38:41-44",
      bn:
          "সূরা সাদে এসেছে, তাঁকে পা দিয়ে মাটিতে আঘাত করতে বলা হয়েছিল। তিনি গোসল ও পানের জন্য শীতল পানি পেলেন। আল্লাহ তাঁর ধৈর্য ও বারবার তাঁর কাছে ফিরে আসার প্রশংসা করেছেন।",
      en:
          "Surah Sad describes how he was told to strike the ground with his foot and was given cool water to wash and drink. Allah praised his patience and constant return to Him.",
      verses: ["38:41", "38:42", "38:43", "38:44"],
    ),
  ],
  'prophets/Shuayb': [
    (
      range: "11:84-88",
      bn:
          "মাদইয়ানের লোকদের শুয়াইব এক আল্লাহর ইবাদত করতে বললেন। মাপে ও ওজনে কম দিয়ে মানুষের অধিকার নষ্ট করতে নিষেধ করলেন। তিনি বললেন, যে কাজ থেকে অন্যদের বিরত রাখছেন তা তিনি নিজেও করতে চান না।",
      en:
          "Shuayb called Madyan to worship Allah alone and give full measure and weight. He made clear that he did not wish to practise what he forbade others to do.",
      verses: ["11:84", "11:85", "11:86", "11:87", "11:88"],
    ),
    (
      range: "11:89-95",
      bn:
          "তিনি অতীতের জাতিগুলোর পরিণতি স্মরণ করিয়ে ক্ষমা চাইতে বললেন। লোকেরা তাঁকে পাথর মারার হুমকি দিল। শাস্তি এলে আল্লাহ শুয়াইব ও তাঁর সঙ্গে ঈমান আনা লোকদের রক্ষা করলেন।",
      en:
          "He recalled the fate of earlier peoples and urged repentance. His people threatened to stone him. When punishment came, Allah rescued Shuayb and those who believed with him.",
      verses: ["11:89", "11:90", "11:91", "11:92", "11:93", "11:94", "11:95"],
    ),
  ],
  'prophets/Musa': [
    (
      range: "28:7-14",
      bn:
          "শিশু মুসার নিরাপত্তা নিয়ে ভয় পেলে তাঁর মাকে তাঁকে নদীতে ভাসিয়ে দিতে বলা হয়। ফিরআউনের লোকেরা তাঁকে তুলে নেয়। বোনের উদ্যোগে মুসা দুধ খাওয়ার জন্য মায়ের কাছেই ফিরে আসেন।",
      en:
          "When Musa’s mother feared for him, she was directed to put him in the river. Pharaoh’s household took him in. Through his sister’s intervention, he was returned to his mother to be nursed.",
      verses: [
        "28:7",
        "28:8",
        "28:9",
        "28:10",
        "28:11",
        "28:12",
        "28:13",
        "28:14",
      ],
    ),
    (
      range: "28:22-28",
      bn:
          "মাদইয়ানের কাছে পানির উৎসে মুসা দুই নারীকে তাদের পশুগুলোকে পানি পান করাতে সাহায্য করলেন। পরে তাঁদের পিতা তাঁকে ডেকে পাঠালেন এবং নির্দিষ্ট সময় কাজ করার শর্তে এক মেয়ের সঙ্গে বিয়ের প্রস্তাব দিলেন।",
      en:
          "At a well in Madyan, Musa watered the flocks of two women. Their father invited him home and offered him marriage to one of his daughters in return for a term of service.",
      verses: ["28:22", "28:23", "28:24", "28:25", "28:26", "28:27", "28:28"],
    ),
    (
      range: "20:9-24",
      bn:
          "আগুন দেখে মুসা তার কাছে গেলেন। তুয়া উপত্যকায় আল্লাহ তাঁকে ডাকলেন, নিজের ইবাদত ও সালাতের নির্দেশ দিলেন এবং লাঠি ও হাতের নিদর্শন দেখিয়ে ফিরআউনের কাছে পাঠালেন।",
      en:
          "Musa approached a fire and heard Allah call him in the valley of Tuwa. He was commanded to worship and pray, shown signs involving his staff and hand, and sent to Pharaoh.",
      verses: [
        "20:9",
        "20:10",
        "20:11",
        "20:12",
        "20:13",
        "20:14",
        "20:15",
        "20:16",
        "20:17",
        "20:18",
        "20:19",
        "20:20",
        "20:21",
        "20:22",
        "20:23",
        "20:24",
      ],
    ),
    (
      range: "26:60-68",
      bn:
          "ফিরআউনের বাহিনী কাছে এসে পড়লে সঙ্গীরা ধরা পড়ার ভয় পেলেন। মুসা তাঁর রবের পথনির্দেশের ওপর ভরসা রাখলেন। আল্লাহর নির্দেশে লাঠি দিয়ে আঘাত করলে সমুদ্র ভাগ হলো। মুসা ও তাঁর সঙ্গীরা রক্ষা পেলেন।",
      en:
          "As the pursuing army approached, Musa trusted his Lord to guide him. At Allah’s command he struck the sea with his staff. It parted, and Musa and his companions escaped.",
      verses: [
        "26:60",
        "26:61",
        "26:62",
        "26:63",
        "26:64",
        "26:65",
        "26:66",
        "26:67",
        "26:68",
      ],
    ),
  ],
  'prophets/Harun': [
    (
      range: "20:29-36 19:53",
      bn:
          "মুসা তাঁর ভাই হারুনকে সহযোগী করার দোয়া করলেন, যেন দুজনে মিলে বেশি করে আল্লাহকে স্মরণ করতে পারেন। আল্লাহ তাঁর আবেদন কবুল করলেন। সূরা মারইয়ামে হারুনকে নবী বলা হয়েছে।",
      en:
          "Musa asked for his brother Harun to share his task so they could remember Allah often. His request was granted. Surah Maryam identifies Harun as a prophet.",
      verses: [
        "20:29",
        "20:30",
        "20:31",
        "20:32",
        "20:33",
        "20:34",
        "20:35",
        "20:36",
        "19:53",
      ],
    ),
    (
      range: "20:90-94",
      bn:
          "বাছুরকে কেন্দ্র করে বিভ্রান্তি দেখা দিলে হারুন আগেই লোকদের সতর্ক করেছিলেন। মুসা ফিরে এলে তিনি জানালেন, বনি ইসরাইলের মধ্যে বিভেদ সৃষ্টি হওয়ার আশঙ্কা করেছিলেন তিনি।",
      en:
          "Harun warned his people when they were tested by the calf. On Musa’s return he explained that he had feared dividing the Children of Israel.",
      verses: ["20:90", "20:91", "20:92", "20:93", "20:94"],
    ),
  ],
  'prophets/Dhul-Kifl': [
    (
      range: "21:85-86",
      bn:
          "যুলকিফলের নাম ইসমাইল ও ইদরিসের সঙ্গে এসেছে। কুরআন তাঁদের ধৈর্যশীল ও সৎকর্মশীল বলে উল্লেখ করেছে। আল্লাহ তাঁদের নিজের রহমতে অন্তর্ভুক্ত করেছেন।",
      en:
          "Dhul-Kifl is named alongside Ismail and Idris. The Quran describes their patience and righteousness and says that Allah admitted them into His mercy.",
      verses: ["21:85", "21:86"],
    ),
    (
      range: "38:48",
      bn:
          "সূরা সাদে ইসমাইল ও আল-ইয়াসার সঙ্গে তাঁকে উত্তমদের অন্তর্ভুক্ত বলা হয়েছে। এই আয়াতগুলোতে তাঁর জন্মস্থান বা জীবনের নির্দিষ্ট ঘটনার বিবরণ নেই।",
      en:
          "Surah Sad counts him among the excellent alongside Ismail and Al-Yasa. These passages do not specify his birthplace or narrate individual events from his life.",
      verses: ["38:48"],
    ),
  ],
  'prophets/Dawud': [
    (
      range: "2:251",
      bn:
          "তালুতের বাহিনীর সঙ্গে জালুতের বাহিনীর যুদ্ধে দাউদ জালুতকে হত্যা করেন। আল্লাহ তাঁকে রাজত্ব ও প্রজ্ঞা দান করেন এবং নিজের ইচ্ছামতো জ্ঞান শেখান।",
      en:
          "Dawud killed Jalut in the battle fought by Talut’s forces. Allah granted Dawud kingship and wisdom and taught him what He willed.",
      verses: ["2:251"],
    ),
    (
      range: "34:10-11 38:26",
      bn:
          "পাহাড় ও পাখিদের তাঁর সঙ্গে আল্লাহর মহিমা ঘোষণা করতে বলা হয়। তাঁর জন্য লোহা নরম করা হয় এবং তাঁকে বর্ম তৈরির নির্দেশ দেওয়া হয়। শাসনের দায়িত্বে তাঁকে ন্যায়বিচার করতে ও খেয়ালখুশি থেকে দূরে থাকতে বলা হয়েছিল।",
      en:
          "Mountains and birds were called to join him in praise. Iron was softened for him to make armour. As a ruler he was commanded to judge fairly and resist personal desire.",
      verses: ["34:10", "34:11", "38:26"],
    ),
  ],
  'prophets/Sulayman': [
    (
      range: "27:16-19",
      bn:
          "দাউদের উত্তরাধিকারী সুলাইমানকে পাখির ভাষা শেখানো হয়েছিল। এক পিঁপড়া তার সঙ্গীদের সৈন্যদের পায়ের নিচে পড়া থেকে বাঁচতে বাসায় ঢুকতে বলল। কথাটি শুনে সুলাইমান হাসলেন এবং কৃতজ্ঞ থাকার তাওফিক চাইলেন।",
      en:
          "Sulayman succeeded Dawud and was taught the language of birds. Hearing an ant warn others to take shelter from his army, he smiled and prayed for the ability to remain grateful.",
      verses: ["27:16", "27:17", "27:18", "27:19"],
    ),
    (
      range: "27:38-44",
      bn:
          "রানির সিংহাসন নিজের সামনে দেখে তিনি একে কৃতজ্ঞতার পরীক্ষা হিসেবে নিলেন। পরে রানি কাচের মেঝেকে পানি ভেবেছিলেন। সত্য বুঝতে পেরে তিনি সুলাইমানের সঙ্গে বিশ্বজগতের রবের কাছে আত্মসমর্পণ করলেন।",
      en:
          "When the queen’s throne appeared before him, he saw a test of gratitude. The queen later mistook a glass floor for water and declared her submission with Sulayman to the Lord of the worlds.",
      verses: ["27:38", "27:39", "27:40", "27:41", "27:42", "27:43", "27:44"],
    ),
  ],
  'prophets/Ilyas': [
    (
      range: "37:123-126",
      bn:
          "ইলিয়াস ছিলেন আল্লাহর প্রেরিত রাসুলদের একজন। তাঁর জাতি বা‘লকে ডাকত। তিনি প্রশ্ন করলেন, কীভাবে তারা নিজেদের ও পূর্বপুরুষদের রবকে ছেড়ে বা‘লকে ডাকে।",
      en:
          "Ilyas was one of Allah’s messengers. He challenged his people for calling on Baal while forsaking the Lord of their ancestors and themselves.",
      verses: ["37:123", "37:124", "37:125", "37:126"],
    ),
    (
      range: "37:127-132",
      bn:
          "তাঁর জাতি তাঁকে অস্বীকার করেছিল। কুরআন আল্লাহর একনিষ্ঠ বান্দাদের আলাদা করে উল্লেখ করেছে। পরবর্তী প্রজন্মে ইলিয়াসের সুনাম রয়ে গেল। তাঁকে মুমিন বান্দাদের একজন বলা হয়েছে।",
      en:
          "His people rejected him. The passage distinguishes Allah’s devoted servants and preserves the good name of Ilyas among later generations, counting him among the believers.",
      verses: ["37:127", "37:128", "37:129", "37:130", "37:131", "37:132"],
    ),
  ],
  'prophets/Al-Yasa': [
    (
      range: "6:86",
      bn:
          "সূরা আনআমে ইসমাইল, ইউনুস ও লুতের সঙ্গে আল-ইয়াসার নাম এসেছে। আল্লাহ তাঁদের বিশেষ মর্যাদা দিয়েছিলেন।",
      en:
          "Surah Al-Anam names Al-Yasa alongside Ismail, Yunus and Lut. Allah gave each of them special favour.",
      verses: ["6:86"],
    ),
    (
      range: "38:48",
      bn:
          "সূরা সাদে তাঁকে ইসমাইল ও যুলকিফলের সঙ্গে স্মরণ করতে বলা হয়েছে। তিনজনকেই উত্তমদের অন্তর্ভুক্ত বলা হয়েছে। এই দুই আয়াতে তাঁর পরিবার বা সফরের বিস্তারিত বিবরণ নেই।",
      en:
          "Surah Sad asks that he be remembered with Ismail and Dhul-Kifl, all counted among the excellent. Neither passage gives details about his family or travels.",
      verses: ["38:48"],
    ),
  ],
  'prophets/Yunus': [
    (
      range: "37:139-144 21:87-88",
      bn:
          "ইউনুস যাত্রীবোঝাই নৌকায় উঠলেন। লটারিতে তাঁর নাম উঠল এবং একটি বড় মাছ তাঁকে গিলে ফেলল। অন্ধকারে তিনি আল্লাহর একত্ব ও পবিত্রতা ঘোষণা করে নিজের ভুল স্বীকার করলেন। আল্লাহ তাঁর দোয়া কবুল করলেন।",
      en:
          "Yunus boarded a laden ship. The lot fell to him and a great fish swallowed him. In the darkness he affirmed Allah’s oneness, glorified Him and admitted his wrong. Allah answered him.",
      verses: [
        "37:139",
        "37:140",
        "37:141",
        "37:142",
        "37:143",
        "37:144",
        "21:87",
        "21:88",
      ],
    ),
    (
      range: "37:145-148",
      bn:
          "অসুস্থ অবস্থায় তাঁকে উন্মুক্ত তীরে তুলে দেওয়া হলো। আল্লাহ তাঁর জন্য লাউজাতীয় গাছ জন্মালেন। এক লাখ বা তার বেশি মানুষের কাছে তাঁকে পাঠানোর কথা এসেছে। তারা ঈমান আনলে কিছু সময় তাদের জীবন উপভোগের সুযোগ দেওয়া হয়।",
      en:
          "He was cast ashore ill, and Allah caused a gourd plant to grow over him. The passage describes his mission to a hundred thousand people or more. They believed and were allowed to prosper for a time.",
      verses: ["37:145", "37:146", "37:147", "37:148"],
    ),
  ],
  'prophets/Zakariya': [
    (
      range: "19:2-11",
      bn:
          "বার্ধক্যে হাড় দুর্বল হয়ে গিয়েছিল, চুল সাদা হয়ে গিয়েছিল। জাকারিয়া নিভৃতে তাঁর রবের কাছে একজন উত্তরসূরি চাইলেন। আল্লাহ তাঁকে ইয়াহইয়ার সুসংবাদ দিলেন। নিদর্শন হিসেবে সুস্থ থেকেও তিনি তিন রাত মানুষের সঙ্গে কথা বলতে পারলেন না।",
      en:
          "With weakened bones and white hair, Zakariya privately asked his Lord for an heir. He was given news of Yahya. As a sign, he could not speak to people for three nights despite being well.",
      verses: [
        "19:2",
        "19:3",
        "19:4",
        "19:5",
        "19:6",
        "19:7",
        "19:8",
        "19:9",
        "19:10",
        "19:11",
      ],
    ),
    (
      range: "21:89-90",
      bn:
          "তিনি একা থেকে না যাওয়ার দোয়া করেছিলেন। আল্লাহ তাঁর স্ত্রীকে সন্তান ধারণের উপযুক্ত করে দিলেন এবং ইয়াহইয়াকে দান করলেন। এই পরিবার সৎকাজে এগিয়ে যেত এবং আশা ও ভয় নিয়ে আল্লাহকে ডাকত।",
      en:
          "He prayed not to be left alone. Allah enabled his wife to bear a child and granted them Yahya. They hastened to do good and prayed with hope and fear.",
      verses: ["21:89", "21:90"],
    ),
  ],
  'prophets/Yahya': [
    (
      range: "19:7 19:12-13",
      bn:
          "জাকারিয়াকে তাঁর ছেলের জন্মের সংবাদ দেওয়ার সময়ই ইয়াহইয়া নামটি জানানো হয়েছিল। ইয়াহইয়াকে কিতাব দৃঢ়ভাবে ধারণ করতে বলা হয়। ছোটবেলাতেই আল্লাহ তাঁকে প্রজ্ঞা, কোমলতা ও পবিত্রতা দান করেন।",
      en:
          "Zakariya was told the name Yahya when his son’s birth was announced. Yahya was asked to hold firmly to the Scripture and was granted wisdom, tenderness and purity in childhood.",
      verses: ["19:7", "19:12", "19:13"],
    ),
    (
      range: "19:14-15",
      bn:
          "তিনি মা-বাবার প্রতি সদয় ছিলেন। তাঁর স্বভাবে অহংকার বা অবাধ্যতা ছিল না। তাঁর জন্ম, মৃত্যু ও পুনরুত্থানের দিনের জন্য শান্তির কথা এসেছে।",
      en:
          "He was kind to his parents and neither arrogant nor disobedient. The passage speaks of peace upon him at birth, death and resurrection.",
      verses: ["19:14", "19:15"],
    ),
  ],
  'prophets/Isa': [
    (
      range: "3:45-47 19:30-33",
      bn:
          "ফেরেশতারা মারইয়ামকে ঈসার সুসংবাদ দিলেন। তিনি বিস্মিত হলে জানানো হলো, আল্লাহ যা ইচ্ছা সৃষ্টি করেন। ঈসা নিজেকে আল্লাহর বান্দা ও নবী বলে পরিচয় দিলেন এবং মায়ের প্রতি সদয় থাকার কথা বললেন।",
      en:
          "Angels announced Isa to Maryam. In response to her wonder, she was told that Allah creates what He wills. Isa identified himself as Allah’s servant and prophet and spoke of kindness to his mother.",
      verses: ["3:45", "3:46", "3:47", "19:30", "19:31", "19:32", "19:33"],
    ),
    (
      range: "3:48-51",
      bn:
          "আল্লাহ তাঁকে তাওরাত ও ইনজিল শেখালেন। বনি ইসরাইলের কাছে প্রেরিত ঈসা আল্লাহর অনুমতিতে জন্মান্ধ ও কুষ্ঠরোগীকে সুস্থ করতেন এবং মৃতকে জীবিত করতেন। তিনি নিজের ও তাদের রব আল্লাহর ইবাদত করতে বললেন।",
      en:
          "Allah taught him the Torah and the Gospel. Sent to the Children of Israel, Isa healed the blind and lepers and raised the dead by Allah’s permission. He called them to worship Allah, his Lord and theirs.",
      verses: ["3:48", "3:49", "3:50", "3:51"],
    ),
    (
      range: "4:157-158",
      bn:
          "কুরআন ঈসাকে হত্যা ও ক্রুশবিদ্ধ করার দাবি প্রত্যাখ্যান করেছে। আল্লাহ তাঁকে নিজের কাছে তুলে নিয়েছেন।",
      en:
          "The Quran rejects the claim that Isa was killed or crucified and states that Allah raised him to Himself.",
      verses: ["4:157", "4:158"],
    ),
  ],
  'prophets/Muhammad': [
    (
      range: "93:6-11",
      bn:
          "আল্লাহ মুহাম্মদ ﷺ-কে স্মরণ করিয়ে দিলেন, এতিম অবস্থায় তিনি আশ্রয় পেয়েছিলেন এবং অভাবের পর সচ্ছলতা পেয়েছিলেন। তাঁকে এতিমের প্রতি কঠোর হতে ও সাহায্যপ্রার্থীকে ধমক দিতে নিষেধ করা হলো।",
      en:
          "Allah reminded Muhammad ﷺ of shelter in orphanhood and relief from need. He was told not to oppress the orphan or rebuke the petitioner.",
      verses: ["93:6", "93:7", "93:8", "93:9", "93:10", "93:11"],
    ),
    (
      range: "9:40",
      bn:
          "হিজরতের পথে গুহায় তিনি ও তাঁর সঙ্গী ছিলেন দুজন। সঙ্গীকে তিনি দুঃখ না করতে বললেন এবং আল্লাহ তাঁদের সঙ্গে আছেন বলে আশ্বস্ত করলেন।",
      en:
          "In the cave during migration, he reassured his companion that Allah was with them and told him not to grieve.",
      verses: ["9:40"],
    ),
    (
      range: "48:29 33:21 68:4",
      bn:
          "তাঁর সঙ্গীদের পারস্পরিক দয়া, রুকু ও সিজদার কথা সূরা ফাতহে এসেছে। আল্লাহ তাঁর মহান চরিত্রের প্রশংসা করেছেন এবং তাঁকে বিশ্বাসীদের জন্য সুন্দর আদর্শ হিসেবে তুলে ধরেছেন।",
      en:
          "Surah Al-Fath describes his companions’ mutual kindness, bowing and prostration. Allah praised his character and presented him as an excellent example.",
      verses: ["48:29", "33:21", "68:4"],
    ),
    (
      range: "33:40 21:107",
      bn:
          "সূরা আহজাবে তাঁকে আল্লাহর রাসুল ও শেষ নবী হিসেবে পরিচয় দেওয়া হয়েছে। সূরা আম্বিয়ায় তাঁর প্রেরণকে বিশ্বজগতের জন্য রহমত বলা হয়েছে।",
      en:
          "Surah Al-Ahzab identifies him as Allah’s Messenger and the seal of the prophets. Surah Al-Anbiya describes his mission as a mercy to the worlds.",
      verses: ["33:40", "21:107"],
    ),
  ],
};
