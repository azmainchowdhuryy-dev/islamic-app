import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/prefs.dart';
import '../../../shared/widgets/companion.dart';
import '../../../shared/widgets/noori_text.dart';

final easyProvider = StateProvider<bool>(
  (ref) => ref.watch(sharedPrefsProvider).getBool('home_easy') ?? false,
);
final layoutRevision = StateProvider<int>((ref) => 0);
const featureKeys = [
  'quran',
  'prayer',
  'names',
  'hadith',
  'sins',
  'dua',
  'tahajjud',
  'calendar',
  'bookmarks',
];
const featureTitles = [
  ['কুরআন', 'Quran', 'क़ुरआन', 'قرآن', 'القرآن'],
  ['নামাজ', 'Prayer', 'नमाज़', 'نماز', 'الصلاة'],
  ['আল্লাহর ৯৯ নাম', '99 names', '९९ नाम', '۹۹ نام', 'الأسماء الحسنى'],
  ['হাদিস', 'Hadith', 'हदीस', 'حدیث', 'الحديث'],
  ['গুনাহসমূহ', 'Sins', 'गुनाह', 'گناہ', 'الذنوب'],
  ['দোয়া', 'Dua', 'दुआ', 'دعا', 'الدعاء'],
  ['তাহাজ্জুদ', 'Tahajjud', 'तहज्जुद', 'تہجد', 'التهجد'],
  ['ক্যালেন্ডার', 'Calendar', 'कैलेंडर', 'کیلنڈر', 'التقويم'],
  ['বুকমার্ক', 'Bookmarks', 'बुकमार्क', 'محفوظ', 'المحفوظات'],
];
List<String> homeOrder(List<String>? saved) =>
    {...?saved?.where(featureKeys.contains), ...featureKeys}.toList();
List<Widget> arrangeHome(
  List<Widget> children,
  List<String>? order,
  List<String>? hidden,
) {
  final byName = {
    for (final item in children)
      (item.key as ValueKey<String>).value.substring('home_feature_'.length):
          item,
  };
  final result = [
    for (final key in homeOrder(order))
      if (byName.containsKey(key) && !(hidden?.contains(key) ?? false))
        byName[key]!,
  ];
  return result;
}

String layoutTitle(BuildContext c) => trN(
  c,
  'হোম সাজান ও সহজ মোড',
  'Customize Home & Easy mode',
  'होम और सरल मोड',
  'ہوم اور آسان موڈ',
  'الرئيسية والوضع السهل',
);

class HomePreferences extends ConsumerStatefulWidget {
  const HomePreferences({super.key});
  @override
  ConsumerState<HomePreferences> createState() => _LayoutState();
}

class _LayoutState extends ConsumerState<HomePreferences> {
  late final p = ref.read(sharedPrefsProvider);
  late List<String> order = homeOrder(p.getStringList('home_order'));
  late Set<String> hidden =
      (p.getStringList('home_hidden') ?? [])
          .where(featureKeys.contains)
          .toSet();
  List<String> get visible =>
      order.where((key) => !hidden.contains(key)).toList();
  List<String> get removed => order.where(hidden.contains).toList();

  String label(BuildContext c, String key) {
    final labels = featureTitles[featureKeys.indexOf(key)];
    return trN(c, labels[0], labels[1], labels[2], labels[3], labels[4]);
  }

  Future<void> save() async {
    final writes = [
      p.setStringList('home_order', List.of(order)),
      p.setStringList('home_hidden', hidden.toList()),
    ];
    ref.read(layoutRevision.notifier).state++;
    await Future.wait(writes);
  }

  void move(String key, int step) {
    final active = visible;
    final i = active.indexOf(key);
    if (i < 0 || i + step < 0 || i + step >= active.length) return;
    setState(() {
      active.removeAt(i);
      active.insert(i + step, key);
      order = [...active, ...removed];
    });
    save();
  }

  void remove(String key) {
    setState(() => hidden.add(key));
    save();
  }

  void restore(String key) {
    setState(() {
      hidden.remove(key);
      order.remove(key);
      order.add(key);
    });
    save();
  }

  String removeLabel(BuildContext c) =>
      trN(c, 'সরান', 'Remove', 'हटाएँ', 'ہٹائیں', 'إزالة');
  String restoreLabel(BuildContext c) => trN(
    c,
    'আবার যোগ করুন',
    'Add back',
    'फिर जोड़ें',
    'دوبارہ شامل کریں',
    'إضافة مجددًا',
  );

  Widget section(BuildContext c, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 14, 10, 5),
    child: UiCaption(title, style: Theme.of(c).textTheme.titleMedium),
  );

  @override
  Widget build(BuildContext c) {
    final active = visible;
    final inactive = removed;
    return Scaffold(
      appBar: AppBar(title: companionTitle(layoutTitle(c))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: SwitchListTile(
              key: const Key('easy_mode'),
              title: NooriText(
                trN(
                  c,
                  'সহজ মোড',
                  'Easy mode',
                  'सरल मोड',
                  'آسان موڈ',
                  'الوضع السهل',
                ),
              ),
              subtitle: UiCaption(
                trN(
                  c,
                  'বড় লেখা ও বড় বাটন। প্রতি সারিতে ৩টি ফিচার।',
                  'Larger text and buttons, three shortcuts per row.',
                  'बड़े अक्षर और बटन। हर पंक्ति में तीन शॉर्टकट।',
                  'بڑے حروف اور بٹن، ہر قطار میں تین شارٹ کٹ۔',
                  'نص وأزرار أكبر، ثلاثة اختصارات في كل صف.',
                ),
              ),
              value: ref.watch(easyProvider),
              onChanged: (v) async {
                ref.read(easyProvider.notifier).state = v;
                await p.setBool('home_easy', v);
              },
            ),
          ),
          SwitchListTile(
            title: UiCaption(
              trN(
                c,
                'কম শর্টকাট',
                'Minimal shortcuts',
                'कम शॉर्टकट',
                'کم شارٹ کٹس',
                'اختصارات أقل',
              ),
            ),
            subtitle: NooriText(
              [
                'quran',
                'prayer',
                'dua',
              ].map((key) => label(c, key)).join(' · '),
            ),
            value: p.containsKey('minimal_previous_hidden'),
            onChanged: (on) async {
              if (on) {
                await p.setStringList(
                  'minimal_previous_hidden',
                  hidden.toList(),
                );
                hidden =
                    featureKeys
                        .where((k) => !['quran', 'prayer', 'dua'].contains(k))
                        .toSet();
              } else {
                hidden =
                    (p.getStringList('minimal_previous_hidden') ?? []).toSet();
                await p.remove('minimal_previous_hidden');
              }
              if (!mounted) return;
              setState(() {});
              await save();
            },
          ),
          section(
            c,
            trN(c, 'হোমে আছে', 'On Home', 'होम पर', 'ہوم پر', 'على الرئيسية'),
          ),
          for (final (i, key) in active.indexed)
            Card(
              key: ValueKey('custom_$key'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NooriText(
                      label(c, key),
                      style: Theme.of(c).textTheme.titleSmall,
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        IconButton(
                          tooltip: trN(
                            c,
                            'উপরে',
                            'Move up',
                            'ऊपर',
                            'اوپر',
                            'أعلى',
                          ),
                          icon: const Icon(Icons.arrow_upward),
                          onPressed: i > 0 ? () => move(key, -1) : null,
                        ),
                        IconButton(
                          tooltip: trN(
                            c,
                            'নিচে',
                            'Move down',
                            'नीचे',
                            'نیچے',
                            'أسفل',
                          ),
                          icon: const Icon(Icons.arrow_downward),
                          onPressed:
                              i < active.length - 1 ? () => move(key, 1) : null,
                        ),
                        TextButton.icon(
                          key: ValueKey('remove_$key'),
                          onPressed: () => remove(key),
                          icon: const Icon(Icons.remove_circle_outline),
                          label: NooriText(removeLabel(c)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (inactive.isNotEmpty)
            section(
              c,
              trN(
                c,
                'সরানো ফিচার',
                'Removed shortcuts',
                'हटाए गए शॉर्टकट',
                'ہٹائے گئے شارٹ کٹس',
                'الاختصارات المزالة',
              ),
            ),
          for (final key in inactive)
            Card(
              key: ValueKey('removed_$key'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NooriText(label(c, key)),
                    TextButton.icon(
                      key: ValueKey('restore_$key'),
                      onPressed: () => restore(key),
                      icon: const Icon(Icons.add_circle_outline),
                      label: NooriText(restoreLabel(c)),
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton(
            key: const Key('restore_all_home'),
            onPressed: () {
              setState(() {
                order = homeOrder(null);
                hidden.clear();
              });
              save();
            },
            child: NooriText(
              trN(
                c,
                'আগের বিন্যাসে ফিরুন',
                'Restore original order',
                'मूल क्रम लौटाएँ',
                'اصل ترتیب بحال کریں',
                'استعادة الترتيب الأصلي',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
