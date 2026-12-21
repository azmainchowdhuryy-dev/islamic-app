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
  return result.isEmpty ? children : result;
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
  Future<void> save() async {
    await p.setStringList('home_order', order);
    await p.setStringList('home_hidden', hidden.toList());
    if (mounted) ref.read(layoutRevision.notifier).state++;
  }

  void move(int i, int step) {
    setState(() {
      final item = order.removeAt(i);
      order.insert(i + step, item);
    });
    save();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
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
            subtitle: NooriText(
              trN(
                c,
                'বড় লেখা ও প্রতি সারিতে একটি বড় বাটন',
                'Larger text and one large shortcut per row',
              ),
            ),
            value: ref.watch(easyProvider),
            onChanged: (v) async {
              ref.read(easyProvider.notifier).state = v;
              await p.setBool('home_easy', v);
            },
          ),
        ),
        NooriText(
          trN(
            c,
            'টপ ফিচারের ক্রম বদলান। টিক সরিয়ে লুকান।',
            'Use arrows to reorder. Uncheck to hide a shortcut.',
          ),
        ),
        for (final (i, key) in order.indexed)
          Builder(
            builder: (c) {
              final labels = featureTitles[featureKeys.indexOf(key)];
              return Card(
                key: ValueKey('custom_$key'),
                child: Row(
                  children: [
                    Checkbox(
                      value: !hidden.contains(key),
                      onChanged: (show) {
                        if (show != true && hidden.length >= order.length - 1) {
                          messageN(
                            c,
                            trN(
                              c,
                              'অন্তত একটি রাখুন',
                              'Keep at least one shortcut',
                            ),
                          );
                          return;
                        }
                        setState(() {
                          if (show == true) {
                            hidden.remove(key);
                          } else {
                            hidden.add(key);
                          }
                        });
                        save();
                      },
                    ),
                    Expanded(
                      child: NooriText(
                        trN(
                          c,
                          labels[0],
                          labels[1],
                          labels[2],
                          labels[3],
                          labels[4],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: trN(c, 'উপরে', 'Move up'),
                      icon: const Icon(Icons.arrow_upward),
                      onPressed: i > 0 ? () => move(i, -1) : null,
                    ),
                    IconButton(
                      tooltip: trN(c, 'নিচে', 'Move down'),
                      icon: const Icon(Icons.arrow_downward),
                      onPressed: i < order.length - 1 ? () => move(i, 1) : null,
                    ),
                  ],
                ),
              );
            },
          ),
        OutlinedButton(
          onPressed: () {
            setState(() {
              order = homeOrder(null);
              hidden.clear();
            });
            save();
          },
          child: NooriText(
            trN(c, 'আগের বিন্যাসে ফিরুন', 'Restore original order'),
          ),
        ),
      ],
    ),
  );
}
