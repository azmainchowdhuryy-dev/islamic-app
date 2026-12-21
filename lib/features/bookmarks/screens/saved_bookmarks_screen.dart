import 'package:material_ui/material_ui.dart';
import 'collections.dart';
import '../../../shared/widgets/companion.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/database/app_database.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../quran/screens/short_surahs_screen.dart';

class SavedBookmarksScreen extends StatefulWidget {
  const SavedBookmarksScreen({super.key});

  @override
  State<SavedBookmarksScreen> createState() => _SavedBookmarksScreenState();
}

class _SavedBookmarksScreenState extends State<SavedBookmarksScreen> {
  late Future<List<Map<String, Object?>>> _bookmarksFuture;

  @override
  void initState() {
    super.initState();
    _bookmarksFuture = AppDatabase.instance.getBookmarks();
  }

  void _reload() {
    setState(() {
      _bookmarksFuture = AppDatabase.instance.getBookmarks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final bn = lang == 'bn';
    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: AppBar(
        backgroundColor: noorEmerald,
        foregroundColor: noorIvory,
        actions: [
          IconButton(
            tooltip: collectionTitle(context),
            icon: const Icon(Icons.folder_open),
            onPressed: () async {
              await openN(context, const Collections());
              if (mounted) _reload();
            },
          ),
        ],
        title: NooriText(bn ? 'সংরক্ষিত বুকমার্ক' : 'Saved Bookmarks'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _bookmarksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _message(
              context,
              icon: Icons.error_outline_rounded,
              text:
                  bn
                      ? 'বুকমার্ক লোড করা যায়নি। আবার চেষ্টা করুন।'
                      : 'Could not load bookmarks. Please try again.',
              action: TextButton(
                onPressed: _reload,
                child: NooriText(bn ? 'আবার চেষ্টা করুন' : 'Try again'),
              ),
            );
          }

          final bookmarks = snapshot.data ?? const [];
          if (bookmarks.isEmpty) {
            return _message(
              context,
              icon: Icons.bookmark_border_rounded,
              text:
                  bn
                      ? 'এখনো কোনো বুকমার্ক সংরক্ষণ করা হয়নি। কুরআনের আয়াতের পাশে বুকমার্ক আইকনে চাপ দিলে এখানে পাওয়া যাবে।'
                      : 'You have no saved bookmarks yet. Bookmark a Quran ayah to see it here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: bookmarks.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == 0)
                return ListTile(
                  tileColor: const Color(0xFF16483A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  textColor: noorIvory,
                  iconColor: noorGold,
                  leading: const Icon(Icons.bookmarks_rounded),
                  title: NooriText(bn ? 'আমার সংরক্ষণ' : 'My collection'),
                );
              final item = bookmarks[index - 1];
              final type = item['item_type'] as String? ?? '';
              final id = item['item_id'] as String? ?? '';
              if (type == 'quran_ayah') {
                final parts = id.split(':');
                final surahNumber =
                    parts.isNotEmpty ? int.tryParse(parts[0]) : null;
                final ayahNumber =
                    parts.length > 1 ? int.tryParse(parts[1]) : null;
                if (surahNumber == null || ayahNumber == null) {
                  return _unsupportedBookmark(context, id, bn);
                }
                return _QuranBookmarkTile(
                  surahNumber: surahNumber,
                  ayahNumber: ayahNumber,
                  bengali: bn,
                  onRemoved: _reload,
                );
              }
              return _unsupportedBookmark(context, id, bn);
            },
          );
        },
      ),
    );
  }

  Widget _message(
    BuildContext context, {
    required IconData icon,
    required String text,
    Widget? action,
  }) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DecoratedBox(
          decoration: noorPanel(radius: 22, selected: true),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 54, color: noorGold),
                const SizedBox(height: 16),
                NooriText(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    height: 1.6,
                    color: noorIvory,
                  ),
                ),
                if (action != null) ...[const SizedBox(height: 12), action],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _unsupportedBookmark(BuildContext context, String id, bool bn) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.bookmark_outline_rounded),
        title: NooriText(bn ? 'সংরক্ষিত আইটেম' : 'Saved item'),
        subtitle: NooriText(id),
      ),
    );
  }
}

class _QuranBookmarkTile extends StatelessWidget {
  const _QuranBookmarkTile({
    required this.surahNumber,
    required this.ayahNumber,
    required this.bengali,
    required this.onRemoved,
  });

  final int surahNumber;
  final int ayahNumber;
  final bool bengali;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<ShortSurah>(
      future: loadSurahByNumber(surahNumber),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError ||
            !snapshot.hasData ||
            ayahNumber < 1 ||
            ayahNumber > (snapshot.data?.verses.length ?? 0)) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: NooriText(
                bengali
                    ? 'সূরা $surahNumber, আয়াত $ayahNumber'
                    : 'Surah $surahNumber, Ayah $ayahNumber',
              ),
              subtitle: NooriText(
                bengali
                    ? 'আয়াতের তথ্য লোড করা যায়নি। ইন্টারনেট সংযোগ দিয়ে আবার খুলুন।'
                    : 'Could not load this ayah. Check your connection and try again.',
              ),
              trailing: IconButton(
                tooltip: bengali ? 'বুকমার্ক সরান' : 'Remove bookmark',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  await AppDatabase.instance.setBookmarked(
                    itemType: 'quran_ayah',
                    itemId: '$surahNumber:$ayahNumber',
                    bookmarked: false,
                  );
                  onRemoved();
                },
              ),
            ),
          );
        }

        final surah = snapshot.data!;
        final verse = surah.verses[ayahNumber - 1];
        return Card(
          color: const Color(0xFF16483A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0x80D9B260)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap:
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder:
                        (_) => ShortSurahDetailScreen(
                          surah: surah,
                          initialAyah: ayahNumber,
                        ),
                  ),
                ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: NooriText(
                          'Surah ${surah.nameBn}  •  ${bengali ? 'আয়াত' : 'Ayah'} $ayahNumber',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: noorGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: bengali ? 'বুকমার্ক সরান' : 'Remove bookmark',
                        icon: const Icon(Icons.bookmark_remove_outlined),
                        onPressed: () async {
                          await AppDatabase.instance.setBookmarked(
                            itemType: 'quran_ayah',
                            itemId: '$surahNumber:$ayahNumber',
                            bookmarked: false,
                          );
                          onRemoved();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: NooriText(
                      verse.arabic,
                      textAlign: TextAlign.right,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        height: 1.8,
                        color: noorIvory,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  NooriText(
                    verse.translation,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.6,
                      color: noorIvory,
                    ),
                  ),
                  const SizedBox(height: 6),
                  NooriText(
                    bengali
                        ? 'সম্পূর্ণ আয়াত দেখতে চাপ দিন'
                        : 'Tap to open the full ayah',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFBED7C7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
