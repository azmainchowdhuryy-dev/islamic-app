import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/navigation_provider.dart';

import 'package:share_plus/share_plus.dart';

import '../../../core/services/prefs.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../home/services/daily_hadith_index.dart';
import '../models/hadith.dart';
import '../providers/hadith_provider.dart';

final verifiedDuasProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final raw = await rootBundle.loadString('assets/data/dua.json');
  final decoded = jsonDecode(raw) as List<dynamic>;
  return decoded
      .map((item) => item as Map<String, dynamic>)
      .where((item) => item['verified'] == true)
      .toList()
    ..sort((a, b) => (a['order'] as int).compareTo(b['order'] as int));
});

enum HadithDuaSection { all, hadith, dua, morningEveningDua, dailyDua }

class HadithDuaScreen extends ConsumerStatefulWidget {
  final HadithDuaSection section;

  // Disabled for an offstage tab in MainShell; standalone routes stay active.
  final bool backActive;
  final VoidCallback? onRootBack;

  const HadithDuaScreen({
    super.key,
    this.section = HadithDuaSection.all,
    this.backActive = true,
    this.onRootBack,
  });

  @override
  ConsumerState<HadithDuaScreen> createState() => _HadithDuaScreenState();
}

class _HadithDuaScreenState extends ConsumerState<HadithDuaScreen> {
  String? _hadithCategory;
  String? _duaCategory;

  Widget _hadithCard(BuildContext context, Hadith hadith, String lang) {
    final strings = ref.read(stringsProvider);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: noorPanel(selected: true),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    lang == 'bn' ? hadith.category : hadith.categoryEn,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: noorGold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (hadith.grade.isNotEmpty)
                  Text(
                    hadith.grade,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: noorIvory.withValues(alpha: .8),
                    ),
                  ),
              ],
            ),
            if (hadith.arabicText.isNotEmpty) ...[
              const SizedBox(height: 14),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  hadith.arabicText,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    height: 1.8,
                    color: noorIvory,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              hadith.translationSource.startsWith('Noor-এর নিজস্ব')
                  ? (lang == 'bn'
                      ? 'সংক্ষিপ্ত বাংলা ভাবার্থ'
                      : 'Concise meaning')
                  : (lang == 'bn' ? 'বাংলা অর্থ' : 'English meaning'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: noorGold,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              lang == 'bn'
                  ? hadith.banglaTranslation
                  : hadith.englishTranslation,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.6,
                color: noorIvory,
              ),
            ),
            if (hadith.narrator.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                hadith.narrator,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: noorIvory.withValues(alpha: .8),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              '${strings.t('source')}: ${hadith.source}  •  '
              '${strings.t('reference')}: ${hadith.reference}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: noorIvory.withValues(alpha: .8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _duaCard(BuildContext context, Map<String, dynamic> dua, String lang) {
    final strings = ref.read(stringsProvider);
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: noorPanel(selected: true),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if ((dua['title_bn'] as String? ?? '').isNotEmpty) ...[
              Text(
                lang == 'bn'
                    ? dua['title_bn'] as String
                    : dua['category_en'] as String,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: noorGold,
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                dua['arabic_text'] as String,
                textAlign: TextAlign.right,
                style: theme.textTheme.headlineSmall?.copyWith(
                  height: 1.9,
                  color: noorIvory,
                ),
              ),
            ),
            if ((dua['transliteration_bn'] as String? ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                lang == 'bn' ? 'বাংলা উচ্চারণ' : 'Bengali pronunciation guide',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: noorGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                dua['transliteration_bn'] as String,
                style: theme.textTheme.bodyLarge?.copyWith(
                  height: 1.7,
                  color: noorIvory,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                lang == 'bn'
                    ? 'বাংলা উচ্চারণটি সহায়ক নির্দেশনা। শুদ্ধ উচ্চারণের জন্য আরবি পাঠ ও মাখরাজ অনুসরণ করুন।'
                    : 'This Bengali spelling is a reading aid. Follow the Arabic text and proper articulation.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: noorIvory.withValues(alpha: .8),
                ),
              ),
            ],
            if (dua['recitation_count'] != null ||
                (dua['recitation_note'] as String? ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              if (dua['recitation_count'] != null)
                Text(
                  lang == 'bn'
                      ? 'পাঠসংখ্যা: ${dua['recitation_count']} বার'
                      : 'Recitation count: ${dua['recitation_count']}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: noorGold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if ((dua['recitation_note'] as String? ?? '').isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  dua['recitation_note'] as String,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: noorIvory,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 14),
            Text(
              lang == 'bn' ||
                      (dua['english_translation'] as String? ?? '').isEmpty
                  ? dua['bangla_translation'] as String
                  : dua['english_translation'] as String,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.6,
                color: noorIvory,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${strings.t('source')}: ${dua['source']}  •  '
              '${strings.t('reference')}: ${dua['reference']}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: noorIvory.withValues(alpha: .8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _showDua = false;
  bool _onlySaved = false;
  bool _browseAllHadith = false;
  bool _onlySavedDuas = false;
  String _query = '';
  final _duaScroll = ScrollController();
  final _hadithScroll = ScrollController();
  final _search = TextEditingController();
  double _topicOffset = 0;
  double _hadithTopicOffset = 0;

  @override
  void dispose() {
    _duaScroll.dispose();
    _hadithScroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _selectDuaFolder(String category) {
    _topicOffset = _duaScroll.hasClients ? _duaScroll.offset : 0;
    setState(() => _duaCategory = category);
    _jumpList(_duaScroll, 0);
  }

  void _leaveDuaFolder() {
    FocusManager.instance.primaryFocus?.unfocus();
    _search.clear();
    setState(() {
      _duaCategory = null;
      _onlySavedDuas = false;
      _query = '';
    });
    _jumpList(_duaScroll, _topicOffset);
  }

  void _jumpList(ScrollController scroll, double offset) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.jumpTo(offset.clamp(0.0, scroll.position.maxScrollExtent));
      }
    });
  }

  Widget _withLibraryBack(Widget screen, {required bool dua}) {
    final hasSubView =
        _query.trim().isNotEmpty ||
        (dua
            ? _duaCategory != null || _onlySavedDuas
            : _hadithCategory != null || _onlySaved || _browseAllHadith);
    final intercept =
        widget.backActive && (hasSubView || widget.onRootBack != null);
    return PopScope<Object?>(
      canPop: !intercept,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !intercept) return;
        if (!hasSubView) {
          widget.onRootBack?.call();
        } else if (dua) {
          _leaveDuaFolder();
        } else {
          _leaveHadithSubView();
        }
      },
      child: screen,
    );
  }

  void _selectHadithTopic(String category) {
    _hadithTopicOffset = _hadithScroll.hasClients ? _hadithScroll.offset : 0;
    setState(() => _hadithCategory = category);
    _jumpList(_hadithScroll, 0);
  }

  void _leaveHadithSubView() {
    final offset = _hadithCategory == null ? 0.0 : _hadithTopicOffset;
    FocusManager.instance.primaryFocus?.unfocus();
    _search.clear();
    setState(() {
      _hadithCategory = null;
      _onlySaved = false;
      _browseAllHadith = false;
      _query = '';
    });
    _jumpList(_hadithScroll, offset);
  }

  Widget _duaFolderBody(String lang, bool inFolder, Widget list) {
    return Column(
      children: [
        if (inFolder)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
              child: FilledButton.icon(
                key: const Key('dua_back_to_folders'),
                onPressed: _leaveDuaFolder,
                style: FilledButton.styleFrom(
                  foregroundColor: noorEmerald,
                  backgroundColor: noorGold,
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(_local(lang, 'সব দোয়া', 'All duas')),
              ),
            ),
          ),
        Expanded(child: list),
      ],
    );
  }

  static const _savedKey = 'noor_saved_hadith_ids';
  static const _savedDuaKey = 'noor_saved_dua_ids';

  String _local(String lang, String bn, String en) => lang == 'bn' ? bn : en;

  Future<void> _toggleSaved(String id, {String key = _savedKey}) async {
    final prefs = ref.read(sharedPrefsProvider);
    final ids = (prefs.getStringList(key) ?? []).toSet();
    if (!ids.add(id)) ids.remove(id);
    final succeeded = await prefs.setStringList(key, ids.toList());
    if (mounted && succeeded) setState(() {});
  }

  void _openHadith(Hadith item, String lang) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder:
            (context) => Scaffold(
              appBar: noorAppBar(title: _local(lang, 'হাদিস', 'Hadith')),
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [_hadithCard(context, item, lang)],
              ),
            ),
      ),
    );
  }

  static const _mosqueArt = 'assets/images/noor_emerald_mosque.webp';

  IconData _topicIcon(String category) {
    final normalized = category.toLowerCase();
    if (normalized.contains('তাওবা') || normalized.contains('repentance')) {
      return Icons.wb_twilight_outlined;
    }
    if (normalized.contains('বিপদ') || normalized.contains('protection')) {
      return Icons.shield_outlined;
    }
    if (normalized.contains('ভ্রমণ') || normalized.contains('travel')) {
      return Icons.explore_outlined;
    }
    if (normalized.contains('রিজিক') || normalized.contains('provision')) {
      return Icons.spa_outlined;
    }
    if (normalized.contains('হিদায়াত') || normalized.contains('guidance')) {
      return Icons.light_mode_outlined;
    }
    if (normalized.contains('অজু') || normalized.contains('purification')) {
      return Icons.water_drop_outlined;
    }
    if (normalized.contains('আকিদা') || normalized.contains('faith')) {
      return Icons.auto_awesome_outlined;
    }
    if (normalized.contains('সালাত') || normalized.contains('prayer')) {
      return Icons.mosque_outlined;
    }
    if (normalized.contains('জ্ঞান') || normalized.contains('knowledge')) {
      return Icons.menu_book_outlined;
    }
    if (normalized.contains('পরিবার') || normalized.contains('family')) {
      return Icons.people_outline;
    }
    if (normalized.contains('চরিত্র') || normalized.contains('manners')) {
      return Icons.volunteer_activism_outlined;
    }
    if (normalized.contains('উমরা') || normalized.contains('pilgrimage')) {
      return Icons.location_on_outlined;
    }
    if (normalized.contains('যিকির') || normalized.contains('remembrance')) {
      return Icons.grain_rounded;
    }
    if (normalized.contains('সন্ধ্যা') || normalized.contains('evening')) {
      return Icons.nights_stay_outlined;
    }
    return Icons.favorite_border;
  }

  PreferredSizeWidget _libraryHeader(String lang) => noorMasthead(
    key: const Key('noor_library_header'),
    actions: [
      IconButton(
        tooltip: _local(lang, 'নোটিফিকেশন সেটিংস', 'Notification settings'),
        onPressed: () {
          ref.read(mainNavigationIndexProvider.notifier).state = 4;
          ref.read(moreNotificationJumpProvider.notifier).state++;
        },
        icon: const Icon(Icons.notifications_none_outlined),
      ),
      IconButton(
        tooltip: _local(lang, 'সেটিংস', 'Settings'),
        onPressed:
            () => ref.read(mainNavigationIndexProvider.notifier).state = 4,
        icon: const Icon(Icons.settings_outlined),
      ),
      const SizedBox(width: 4),
    ],
  );

  Widget _libraryHeading(String title, TextStyle style) => Row(
    children: [
      const Expanded(child: Divider(color: Color(0x66FFDA81))),
      Flexible(
        flex: 5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Text(title, style: style, textAlign: TextAlign.center),
        ),
      ),
      const Expanded(child: Divider(color: Color(0x66FFDA81))),
    ],
  );

  Widget _referenceBadge(Hadith item) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xA9042E24),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0x80FFDA81)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      child: Text(
        item.reference,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: noorGold,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  Widget _dailyHadithHero(Hadith item, String lang, String title) => Material(
    color: noorEmerald,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: noorGold),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Ink(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(_mosqueArt),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
        ),
      ),
      child: InkWell(
        key: const Key('noor_library_daily_hadith'),
        onTap: () => _openHadith(item, lang),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              stops: [0.0, 0.25, 0.73, 1.0],
              colors: [
                Color(0xDD073A2D),
                Color(0xF2063026),
                Color(0xED063026),
                Color(0x54063026),
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                bottom: 0,
                width: 86,
                height: 105,
                child: Image.asset(
                  'assets/images/noor_hadith_lantern.webp',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.menu_book, size: 23, color: noorGold),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: noorGold,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          _local(lang, 'দেখুন', 'Read'),
                          style: const TextStyle(color: noorGold),
                        ),
                        const Icon(Icons.arrow_right_alt, color: noorGold),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.only(left: 50, right: 18),
                      child: Column(
                        children: [
                          if (item.arabicText.trim().isNotEmpty) ...[
                            Text(
                              item.arabicText,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: noorIvory,
                                fontSize: 18,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 3),
                          ],
                          Text(
                            lang == 'bn'
                                ? item.banglaTranslation
                                : item.englishTranslation,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: noorIvory,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _referenceBadge(item),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  static const _popularArtwork = {
    'bukhari-1': 'intention',
    'bukhari-6018': 'speech',
    'muslim-2699a': 'character',
  };

  Widget _topicThumbnail(Hadith item) {
    final artwork = _popularArtwork[item.id];
    return ExcludeSemantics(
      child: Container(
        width: 52,
        height: 58,
        margin: const EdgeInsets.only(left: 8),
        decoration: BoxDecoration(
          color: noorEmerald,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xB3FFDA81)),
          image: DecorationImage(
            image: AssetImage(
              artwork == null
                  ? _mosqueArt
                  : 'assets/images/noor_hadith_$artwork.webp',
            ),
            fit: BoxFit.cover,
            opacity: artwork == null ? 0.55 : 1,
          ),
        ),
        alignment: Alignment.center,
        child:
            artwork == null
                ? Icon(_topicIcon(item.category), size: 22, color: noorGold)
                : null,
      ),
    );
  }

  Widget _topicTiles<T extends Object>(
    List<T> topics,
    String Function(T) label,
    void Function(T) onOpen,
  ) => GridView.builder(
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisExtent: 50,
      mainAxisSpacing: 6,
      crossAxisSpacing: 8,
    ),
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: topics.length,
    itemBuilder:
        (context, i) => Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF3B876C)),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF175641),
                  Color(0xFF0B3E2E),
                  Color(0xFF072F25),
                ],
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onOpen(topics[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const Align(
                      alignment: Alignment.centerRight,
                      child: CustomPaint(
                        size: Size(48, 51),
                        painter: _TopicArchOutline(),
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          _topicIcon(topics[i].toString()),
                          color: noorGold,
                          size: 26,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            label(topics[i]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: noorIvory,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
  );

  Widget _shortHadith(Hadith item, String lang, Set<String> saved) {
    final meaning =
        lang == 'bn' ? item.banglaTranslation : item.englishTranslation;
    final current = saved.contains(item.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: noorPanel(radius: 15, selected: true),
        child: Row(
          children: [
            _topicThumbnail(item),
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                onPressed: () => _openHadith(item, lang),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meaning,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _referenceBadge(item),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip:
                  current
                      ? _local(lang, 'বুকমার্ক সরান', 'Remove bookmark')
                      : _local(lang, 'বুকমার্ক', 'Bookmark'),
              onPressed: () => _toggleSaved(item.id),
              icon: Icon(
                current ? Icons.bookmark : Icons.bookmark_border,
                color: noorGold,
              ),
            ),
            IconButton(
              tooltip: _local(lang, 'শেয়ার', 'Share'),
              onPressed:
                  () => SharePlus.instance.share(
                    ShareParams(
                      text: '$meaning\n${item.source} · ${item.reference}',
                    ),
                  ),
              icon: const Icon(Icons.share_outlined, color: noorIvory),
            ),
          ],
        ),
      ),
    );
  }

  Widget _collectionHeading(String label, String count, TextStyle heading) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(label, style: heading),
            Text(
              count,
              style: TextStyle(
                color: noorIvory.withValues(alpha: .76),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );

  Widget _browseButton(String label, VoidCallback onPressed) =>
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_forward_rounded),
        style: OutlinedButton.styleFrom(
          foregroundColor: noorGold,
          side: const BorderSide(color: Color(0xFF4B9276)),
        ),
        label: Text(label),
      );

  String _duaTitle(Map<String, dynamic> dua, String lang) =>
      (lang == 'bn' ? dua['title_bn'] : dua['title_en']) as String? ??
      dua[lang == 'bn' ? 'category_bn' : 'category_en'] as String;

  void _openDua(Map<String, dynamic> dua, String lang) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder:
            (context) => Scaffold(
              backgroundColor: noorEmerald,
              appBar: noorMasthead(title: _local(lang, 'দোয়া', 'Dua')),
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [_duaCard(context, dua, lang)],
              ),
            ),
      ),
    );
  }

  Widget _dailyDuaHero(Map<String, dynamic> dua, String lang) => Material(
    color: noorEmerald,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: noorGold),
    ),
    child: Ink(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(_mosqueArt),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
        ),
      ),
      child: InkWell(
        key: const Key('noor_top_daily_dua'),
        onTap: () => _openDua(dua, lang),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              stops: [0, .65, 1],
              colors: [Color(0xFF062E24), Color(0xE9062E24), Color(0x66062E24)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 14, 12, 14),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFF175641),
                  child: Icon(
                    Icons.volunteer_activism_outlined,
                    color: noorGold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _local(lang, 'আজকের পাঠ', 'Today’s reading'),
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _duaTitle(dua, lang),
                        style: const TextStyle(
                          color: noorIvory,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dua['reference'] as String,
                        style: const TextStyle(color: noorGold, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: noorGold),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _dedicatedDuas(
    List<Map<String, dynamic>> items,
    String lang,
    String query,
    TextStyle heading,
  ) {
    final saved =
        (ref.watch(sharedPrefsProvider).getStringList(_savedDuaKey) ??
                const <String>[])
            .toSet();
    final browsing = _duaCategory != null || query.isNotEmpty || _onlySavedDuas;
    final topics = <String, List<Map<String, dynamic>>>{};
    for (final item in items) {
      (topics[item['category_bn'] as String] ??= []).add(item);
    }
    final topicKeys = topics.keys.toList()..sort();
    final daily =
        items.isEmpty
            ? null
            : items[dailyHadithIndex(
              bangladeshWallClock(ref.watch(appClockProvider)()),
              items.length,
            )];
    final results =
        items.where((item) {
          if (_onlySavedDuas && !saved.contains(item['id'])) return false;
          if (_duaCategory != null && item['category_bn'] != _duaCategory) {
            return false;
          }
          return [
            item['title_bn'],
            item['title_en'],
            item['category_bn'],
            item['category_en'],
            item['bangla_translation'],
            item['english_translation'],
            item['arabic_text'],
            item['reference'],
          ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
        }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!browsing) ...[
          if (daily != null) _dailyDuaHero(daily, lang),
          _collectionHeading(
            _local(lang, 'দোয়ার বিষয়সমূহ', 'Dua Topics'),
            _local(lang, '${items.length}টি দোয়া', '${items.length} duas'),
            heading,
          ),
          for (final topic in topicKeys)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: DecoratedBox(
                decoration: noorPanel(radius: 13),
                child: ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  leading: Icon(_topicIcon(topic), color: noorGold),
                  title: Text(
                    lang == 'bn'
                        ? topic
                        : topics[topic]!.first['category_en'] as String,
                    style: const TextStyle(
                      color: noorIvory,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    _local(
                      lang,
                      '${topics[topic]!.length}টি দোয়া',
                      '${topics[topic]!.length} duas',
                    ),
                    style: const TextStyle(color: noorGold, fontSize: 11),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: noorGold,
                  ),
                  onTap: () => _selectDuaFolder(topic),
                ),
              ),
            ),
        ] else ...[
          if (_duaCategory == null && _onlySavedDuas)
            TextButton.icon(
              onPressed:
                  () => setState(() {
                    _onlySavedDuas = false;
                  }),
              icon: const Icon(Icons.arrow_back_rounded, color: noorGold),
              label: Text(
                _local(lang, 'সব বিষয়', 'All topics'),
                style: heading,
              ),
            ),
          _collectionHeading(
            _duaCategory != null
                ? (lang == 'bn'
                    ? _duaCategory!
                    : topics[_duaCategory]?.first['category_en'] as String? ??
                        'Dua folder')
                : _onlySavedDuas
                ? _local(lang, 'সেভ করা দোয়া', 'Saved duas')
                : _local(lang, 'দোয়ার তালিকা', 'Dua results'),
            _local(lang, '${results.length}টি দোয়া', '${results.length} duas'),
            heading,
          ),
          for (final item in results)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DecoratedBox(
                decoration: noorPanel(radius: 13, selected: true),
                child: ListTile(
                  leading: const Icon(
                    Icons.auto_stories_outlined,
                    color: noorGold,
                  ),
                  title: Text(
                    _duaTitle(item, lang),
                    style: const TextStyle(
                      color: noorIvory,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    item['reference'] as String,
                    style: const TextStyle(color: noorGold, fontSize: 11),
                  ),
                  onTap: () => _openDua(item, lang),
                  trailing: IconButton(
                    tooltip:
                        saved.contains(item['id'])
                            ? _local(lang, 'বুকমার্ক সরান', 'Remove bookmark')
                            : _local(lang, 'বুকমার্ক', 'Bookmark'),
                    icon: Icon(
                      saved.contains(item['id'])
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: noorGold,
                    ),
                    onPressed:
                        () => _toggleSaved(
                          item['id'] as String,
                          key: _savedDuaKey,
                        ),
                  ),
                ),
              ),
            ),
          if (results.isEmpty)
            Text(
              _local(lang, 'কোনো দোয়া পাওয়া যায়নি।', 'No dua found.'),
              style: const TextStyle(color: noorIvory),
            ),
        ],
      ],
    );
  }

  Widget _approvedLibrary(BuildContext context, AppStrings strings) {
    final lang = strings.lang;
    final combined = widget.section == HadithDuaSection.all;
    final dua = combined ? _showDua : widget.section == HadithDuaSection.dua;
    final dedicated = !combined;
    final query = _query.trim().toLowerCase();
    final hadiths = dua ? null : ref.watch(hadithListProvider);
    final duas = dua ? ref.watch(verifiedDuasProvider) : null;
    final saved =
        (ref.watch(sharedPrefsProvider).getStringList(_savedKey) ?? []).toSet();
    final title = dua ? strings.t('dua') : strings.t('hadith');
    const heading = TextStyle(
      color: noorGold,
      fontSize: 19,
      fontWeight: FontWeight.w800,
    );
    final screen = Scaffold(
      backgroundColor: noorEmerald,
      appBar:
          dedicated
              ? noorMasthead(
                key: ValueKey(dua ? 'noor_top_dua' : 'noor_top_hadith'),
                title: title,
                actions: [
                  IconButton(
                    tooltip:
                        dua
                            ? _local(lang, 'সেভ করা দোয়া', 'Saved duas')
                            : _local(lang, 'সেভ করা হাদিস', 'Saved hadith'),
                    onPressed:
                        () => setState(() {
                          if (dua) {
                            _onlySavedDuas = !_onlySavedDuas;
                          } else {
                            _onlySaved = !_onlySaved;
                          }
                        }),
                    icon: Icon(
                      (dua ? _onlySavedDuas : _onlySaved)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline,
                      color: noorGold,
                    ),
                  ),
                ],
              )
              : _libraryHeader(lang),
      body: _duaFolderBody(
        lang,
        dua && _duaCategory != null,
        ListView(
          controller: dua ? _duaScroll : _hadithScroll,
          padding: const EdgeInsets.fromLTRB(12, 5, 12, 18),
          children: [
            if (combined) ...[
              Text(title, style: heading.copyWith(fontSize: 24)),
              const SizedBox(height: 6),
            ],
            TextField(
              key: const Key('noor_library_search'),
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              style: const TextStyle(color: noorIvory),
              decoration: InputDecoration(
                hintText:
                    dua
                        ? _local(lang, 'দোয়া খুঁজুন', 'Search duas')
                        : _local(lang, 'হাদিস খুঁজুন', 'Search hadith'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                isDense: true,
                filled: true,
                fillColor: const Color(0xFF073928),
                hintStyle: const TextStyle(color: noorIvory),
                prefixIcon: const Icon(Icons.search, color: noorGold),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: const BorderSide(color: noorGold),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: const BorderSide(color: noorGold, width: 2),
                ),
              ),
            ),
            if (combined) ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  for (final isDua in [false, true])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: OutlinedButton.icon(
                          key: ValueKey(
                            isDua ? 'noor_dua_tab' : 'noor_hadith_tab',
                          ),
                          onPressed: () => setState(() => _showDua = isDua),
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                isDua == dua ? noorGold : noorIvory,
                            backgroundColor:
                                isDua == dua
                                    ? const Color(0xFF185842)
                                    : noorEmerald,
                            side: BorderSide(
                              color:
                                  isDua == dua
                                      ? noorGold
                                      : const Color(0xFF4B9276),
                            ),
                          ),
                          icon: Icon(
                            isDua
                                ? Icons.volunteer_activism_outlined
                                : Icons.menu_book_outlined,
                          ),
                          label: Text(strings.t(isDua ? 'dua' : 'hadith')),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (!dua)
              hadiths!.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error:
                    (error, stack) =>
                        Text(strings.t('daily_hadith_empty'), style: heading),
                data: (items) {
                  final published =
                      items.where((item) => item.verified).toList();
                  final topics = <String, String>{
                    for (final item in published)
                      item.category:
                          lang == 'bn' ? item.category : item.categoryEn,
                  };
                  final short =
                      published
                          .where(
                            (item) =>
                                item.dailyEligible &&
                                item.banglaTranslation.runes.length <= 125 &&
                                item.englishTranslation.runes.length <= 135,
                          )
                          .toList();
                  final today =
                      short.isEmpty
                          ? null
                          : short[dailyHadithIndex(
                            bangladeshWallClock(ref.watch(appClockProvider)()),
                            short.length,
                          )];
                  final focused =
                      _hadithCategory != null ||
                      _onlySaved ||
                      _browseAllHadith ||
                      query.isNotEmpty;
                  final displayed =
                      published
                          .where(
                            (item) =>
                                (!_onlySaved || saved.contains(item.id)) &&
                                (_hadithCategory == null ||
                                    item.category == _hadithCategory) &&
                                ('${item.banglaTranslation} ${item.englishTranslation} ${item.arabicText} ${item.reference} ${item.category} ${item.categoryEn}'
                                    .toLowerCase()
                                    .contains(query)),
                          )
                          .toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!focused && today != null) ...[
                        _dailyHadithHero(
                          today,
                          lang,
                          strings.t('daily_hadith'),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (dedicated && !focused)
                        _collectionHeading(
                          _local(lang, 'হাদিসের বিষয়সমূহ', 'Hadith Topics'),
                          _local(
                            lang,
                            '${published.length}টি হাদিস',
                            '${published.length} hadith',
                          ),
                          heading,
                        )
                      else if (combined)
                        Row(
                          children: [
                            Expanded(
                              child: _libraryHeading(
                                _local(
                                  lang,
                                  'হাদিসের বিষয়সমূহ',
                                  'Hadith Topics',
                                ),
                                heading,
                              ),
                            ),
                            IconButton(
                              tooltip: _local(
                                lang,
                                'সেভ করা হাদিস',
                                'Saved hadith',
                              ),
                              onPressed:
                                  () =>
                                      setState(() => _onlySaved = !_onlySaved),
                              icon: Icon(
                                _onlySaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                color: noorGold,
                              ),
                            ),
                          ],
                        ),
                      if (!focused)
                        _topicTiles(
                          topics.keys.toList(),
                          (key) => topics[key]!,
                          _selectHadithTopic,
                        ),
                      if (_hadithCategory != null ||
                          _onlySaved ||
                          _browseAllHadith)
                        TextButton.icon(
                          onPressed: _leaveHadithSubView,
                          icon: const Icon(Icons.arrow_back, color: noorGold),
                          label: Text(
                            _local(lang, 'সব বিষয়', 'All topics'),
                            style: heading,
                          ),
                        ),
                      const SizedBox(height: 8),
                      _libraryHeading(
                        focused
                            ? _local(
                              lang,
                              '${displayed.length}টি হাদিস',
                              '${displayed.length} hadith',
                            )
                            : _local(lang, 'জনপ্রিয় হাদিস', 'Popular Hadith'),
                        heading,
                      ),
                      const SizedBox(height: 7),
                      for (final item
                          in focused ? displayed : displayed.take(3))
                        _shortHadith(item, lang, saved),
                      if (dedicated && !focused)
                        _browseButton(
                          _local(lang, 'সব হাদিস দেখুন', 'Browse all hadith'),
                          () => setState(() => _browseAllHadith = true),
                        ),
                      if (focused && displayed.isEmpty)
                        Text(
                          _local(
                            lang,
                            'কোনো হাদিস পাওয়া যায়নি।',
                            'No hadith found.',
                          ),
                          style: const TextStyle(color: noorIvory),
                        ),
                    ],
                  );
                },
              )
            else
              duas!.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error:
                    (error, stack) => Text(
                      _local(
                        lang,
                        'দোয়া লোড করা যায়নি।',
                        'Could not load duas.',
                      ),
                      style: heading,
                    ),
                data: (items) {
                  if (dedicated) {
                    return _dedicatedDuas(items, lang, query, heading);
                  }
                  final topics = <String, String>{
                    for (final item in items)
                      item['category_bn'] as String:
                          (lang == 'bn'
                                  ? item['category_bn']
                                  : item['category_en'])
                              as String,
                  };
                  final matching =
                      items
                          .where(
                            (item) =>
                                (_duaCategory == null ||
                                    item['category_bn'] == _duaCategory) &&
                                ('${item['title_bn']} ${item['category_en']} ${item['bangla_translation']} ${item['english_translation']} ${item['arabic_text']}'
                                    .toLowerCase()
                                    .contains(query)),
                          )
                          .toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _local(lang, 'দোয়ার বিষয়সমূহ', 'Dua Topics'),
                        style: heading,
                      ),
                      const SizedBox(height: 8),
                      if (_duaCategory == null && query.isEmpty)
                        _topicTiles(
                          topics.keys.toList(),
                          (key) => topics[key]!,
                          _selectDuaFolder,
                        )
                      else ...[
                        if (_duaCategory != null)
                          Text(topics[_duaCategory] ?? '', style: heading),
                        for (final item in matching)
                          _duaCard(context, item, lang),
                        if (matching.isEmpty)
                          Text(
                            _local(
                              lang,
                              'কোনো দোয়া পাওয়া যায়নি।',
                              'No dua found.',
                            ),
                            style: const TextStyle(color: noorIvory),
                          ),
                      ],
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
    return _withLibraryBack(screen, dua: dua);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final lang = strings.lang;
    if (widget.section == HadithDuaSection.all ||
        widget.section == HadithDuaSection.hadith ||
        widget.section == HadithDuaSection.dua) {
      return _approvedLibrary(context, strings);
    }
    final duaAsync = ref.watch(verifiedDuasProvider);
    final theme = Theme.of(context);

    final screen = Scaffold(
      appBar: AppBar(
        title: Text(
          widget.section == HadithDuaSection.morningEveningDua
              ? _local(lang, 'সকাল-সন্ধ্যার দোয়া', 'Morning & Evening Duas')
              : _local(lang, 'দৈনন্দিন ব্যবহার', 'Daily Use'),
        ),
      ),
      body: _duaFolderBody(
        lang,
        _duaCategory != null,
        ListView(
          controller: _duaScroll,
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 18),
            Text(
              widget.section == HadithDuaSection.morningEveningDua
                  ? (lang == 'bn' ? 'সকাল-সন্ধ্যা' : 'Morning & Evening')
                  : _local(lang, 'দোয়ার বিষয়সমূহ', 'Dua Topics'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            duaAsync.when(
              loading:
                  () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              error:
                  (error, stack) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      lang == 'bn'
                          ? 'দোয়া লোড করা যায়নি।'
                          : 'Could not load duas.',
                    ),
                  ),
              data: (allDuas) {
                final duas =
                    allDuas.where((item) {
                      final usage =
                          item['usage_category'] as String? ??
                          (item['id'] == 'hisn-78'
                              ? 'morning_evening'
                              : 'daily');
                      if (widget.section ==
                          HadithDuaSection.morningEveningDua) {
                        return usage == 'morning_evening';
                      }
                      if (widget.section == HadithDuaSection.dailyDua) {
                        return usage == 'daily' || usage == 'after_salah';
                      }
                      return true;
                    }).toList();
                final categories =
                    duas
                        .map((item) => item['category_bn'] as String)
                        .toSet()
                        .toList()
                      ..sort();
                final selectedBn = _duaCategory;
                final filtered =
                    selectedBn == null
                        ? <Map<String, dynamic>>[]
                        : duas
                            .where((item) => item['category_bn'] == selectedBn)
                            .toList();
                if (selectedBn == null &&
                    widget.section != HadithDuaSection.morningEveningDua) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        lang == 'bn'
                            ? '${duas.length}টি দোয়া'
                            : '${duas.length} duas',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      for (final category in categories) ...[
                        Builder(
                          builder: (context) {
                            final categoryDuas =
                                duas
                                    .where(
                                      (item) => item['category_bn'] == category,
                                    )
                                    .toList();
                            final englishName =
                                categoryDuas.first['category_en'] as String;
                            return Card(
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      theme.colorScheme.primaryContainer,
                                  foregroundColor:
                                      theme.colorScheme.onPrimaryContainer,
                                  child: const Icon(Icons.folder_open_rounded),
                                ),
                                title: Text(
                                  lang == 'bn' ? category : englishName,
                                ),
                                subtitle: Text(
                                  lang == 'bn'
                                      ? '${categoryDuas.length}টি দোয়া'
                                      : '${categoryDuas.length} duas',
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () => _selectDuaFolder(category),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  );
                }
                final visibleDuas =
                    widget.section == HadithDuaSection.morningEveningDua
                        ? duas
                        : filtered;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (selectedBn != null && visibleDuas.isNotEmpty)
                      Text(
                        lang == 'bn'
                            ? selectedBn
                            : visibleDuas.first['category_en'] as String,
                        style: const TextStyle(
                          color: noorGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    Text(
                      lang == 'bn'
                          ? '${visibleDuas.length}টি দোয়া'
                          : '${visibleDuas.length} duas',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    for (final dua in visibleDuas) ...[
                      _duaCard(context, dua, lang),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
    return _withLibraryBack(screen, dua: true);
  }
}

/// Fine decorative ogee arch, intentionally faint behind the topic label.
class _TopicArchOutline extends CustomPainter {
  const _TopicArchOutline();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline =
        Path()
          ..moveTo(w * .1, h)
          ..lineTo(w * .1, h * .67)
          ..cubicTo(w * .1, h * .38, w * .38, h * .42, w * .55, h * .18)
          ..cubicTo(w * .69, h * .42, w * .95, h * .38, w * .95, h * .67)
          ..lineTo(w * .95, h);
    canvas.drawPath(
      outline,
      Paint()
        ..color = const Color(0x356FBA97)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_TopicArchOutline oldDelegate) => false;
}
