import '../../../core/services/first_run_language.dart';
import '../../../core/localization/app_strings.dart';
import '../../home/models/prayer_labels.dart';
import '../../home/models/prayer_location_preferences.dart';
import '../../home/services/prayer_calculator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../shared/widgets/islamic_logo_widget.dart';
import '../../home/widgets/prayer_location_screen.dart';
import '../providers/settings_provider.dart';

class FirstRunLanguageGate extends ConsumerStatefulWidget {
  const FirstRunLanguageGate({
    required this.enabled,
    required this.child,
    super.key,
  });

  final bool enabled;
  final Widget child;

  @override
  ConsumerState<FirstRunLanguageGate> createState() =>
      _FirstRunLanguageGateState();
}

class _FirstRunLanguageGateState extends ConsumerState<FirstRunLanguageGate> {
  bool _finished = false;
  bool _saving = false;
  bool _committing = false;
  bool _showError = false;

  Future<void> _choose(String lang) async {
    if (_saving || _finished) return;
    setState(() {
      _saving = true;
      _showError = false;
    });
    InitialPrayerOptions? selected;
    final location = await pickPrayerLocation(
      context,
      language: lang,
      beforeConfirm: (ctx, city, next) async {
        final country = city.countryCode;
        final strings = AppStrings(lang);
        var method = suggestedPrayerCalculation(country);
        NoorMadhhab? school =
            suggestedHanafi(country) ? NoorMadhhab.hanafi : null;
        final accepted = await Navigator.of(ctx).push<bool>(
          MaterialPageRoute(
            builder:
                (page) => Directionality(
                  textDirection: TextDirection.ltr,
                  child: StatefulBuilder(
                    builder:
                        (context, update) => Scaffold(
                          appBar: AppBar(
                            title: NooriText(strings.t('prayer_times')),
                          ),
                          body: SafeArea(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  NooriText(
                                    city.name(lang),
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 24),
                                  NooriText(
                                    strings.t('calculation_method'),
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButton<PrayerCalculation>(
                                    key: const Key('setup_method'),
                                    isExpanded: true,
                                    itemHeight: null,
                                    value: method,
                                    items: [
                                      for (final item
                                          in PrayerCalculation.values)
                                        DropdownMenuItem(
                                          value: item,
                                          child: NooriText(
                                            strings.methodName(item),
                                          ),
                                        ),
                                    ],
                                    onChanged: (item) {
                                      if (item != null) {
                                        update(() => method = item);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 24),
                                  NooriText(
                                    strings.schoolTitle,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      for (final item in NoorMadhhab.values)
                                        ChoiceChip(
                                          key: Key('setup_school_${item.name}'),
                                          label: NooriText(
                                            strings.school(item),
                                          ),
                                          selected: school == item,
                                          onSelected:
                                              (_) =>
                                                  update(() => school = item),
                                        ),
                                      ChoiceChip(
                                        label: NooriText(strings.localDefault),
                                        selected: school == null,
                                        onSelected:
                                            (_) => update(() => school = null),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  NooriText(strings.laterHint),
                                  const SizedBox(height: 24),
                                  FilledButton(
                                    key: const Key('setup_prayer_confirm'),
                                    onPressed: () => Navigator.pop(page, true),
                                    child: NooriText(next),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ),
                ),
          ),
        );
        if (accepted != true) return false;
        selected = (country: country, method: method, school: school);
        return true;
      },
    );
    if (!mounted) return;
    if (location == null) {
      setState(() => _saving = false);
      return;
    }
    setState(() => _committing = true);
    var saved = false;
    try {
      saved = await ref
          .read(settingsProvider.notifier)
          .finishFirstRun(lang, location.id, options: selected);
    } on Exception {
      // Still allow choosing again if local storage is temporarily unavailable.
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _committing = false;
      _showError = !saved;
      _finished = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || _finished) return widget.child;

    if (_committing) return const ColoredBox(color: Color(0xff092c22));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xff092c22),
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff104432), Color(0xff061f18)],
            ),
          ),
          child: SafeArea(
            child: SizedBox.expand(
              child: LayoutBuilder(
                builder:
                    (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                      child: Align(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 360,
                            minHeight:
                                (constraints.maxHeight - 48)
                                    .clamp(0.0, double.infinity)
                                    .toDouble(),
                          ),
                          child: CustomPaint(
                            painter: const _LanguageArch(),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 24),
                                const Center(child: IslamicAppLogo(size: 72)),
                                const SizedBox(height: 10),
                                const NooriText(
                                  'Noori',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xfff1d294),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const NooriText(
                                  '◆',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xffc0984d)),
                                ),
                                const SizedBox(height: 24),
                                const NooriText(
                                  'ভাষা বেছে নাও',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 29,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xfff8ebcb),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const NooriText(
                                  'Choose your language',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17,
                                    color: Color(0xffc8d9ca),
                                  ),
                                ),
                                const SizedBox(height: 26),
                                _LanguageCard(
                                  key: const Key('first_run_bn'),
                                  glyph: 'অ',
                                  label: 'বাংলা',
                                  subtitle: 'Bangla',
                                  onTap: _saving ? null : () => _choose('bn'),
                                ),
                                const SizedBox(height: 12),
                                _LanguageCard(
                                  key: const Key('first_run_en'),
                                  glyph: 'A',
                                  label: 'English',
                                  subtitle: 'ইংরেজি',
                                  onTap: _saving ? null : () => _choose('en'),
                                ),
                                const SizedBox(height: 12),
                                _LanguageCard(
                                  key: const Key('first_run_ur'),
                                  glyph: 'ا',
                                  label: 'اردو',
                                  subtitle: 'Urdu',
                                  onTap: _saving ? null : () => _choose('ur'),
                                ),
                                const SizedBox(height: 12),
                                _LanguageCard(
                                  key: const Key('first_run_hi'),
                                  glyph: 'ह',
                                  label: 'हिन्दी',
                                  subtitle: 'Hindi',
                                  onTap: _saving ? null : () => _choose('hi'),
                                ),
                                const SizedBox(height: 12),
                                _LanguageCard(
                                  key: const Key('first_run_ar'),
                                  glyph: 'ع',
                                  label: 'العربية',
                                  subtitle: 'Arabic',
                                  onTap: _saving ? null : () => _choose('ar'),
                                ),
                                for (final (code, name, note) in const [
                                  ('id', 'Bahasa Indonesia', 'Indonesian'),
                                  ('ms', 'Bahasa Melayu', 'Malay'),
                                  ('tr', 'Türkçe', 'Turkish'),
                                  ('fr', 'Français', 'French'),
                                ]) ...[
                                  const SizedBox(height: 12),
                                  _LanguageCard(
                                    key: Key('first_run_$code'),
                                    glyph: name[0],
                                    label: name,
                                    subtitle: '$note · Beta',
                                    onTap: _saving ? null : () => _choose(code),
                                  ),
                                ],
                                const SizedBox(height: 24),
                                if (_showError) ...[
                                  const NooriText(
                                    'ভাষা সেভ হয়নি। আবার চেষ্টা করো।\n'
                                    'Language not saved. Please try again.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Color(0xffffbe9f)),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                const NooriText(
                                  'পরে সেটিংস থেকে বদলানো যাবে।',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Color(0xffdae6d9),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const NooriText(
                                  'You can change this later in Settings.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xffacc7b9),
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.glyph,
    required this.label,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final String glyph;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(19),
      side: const BorderSide(color: Color(0xff527663)),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: '$label, $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: const Color(0xff1b4535),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 49,
                  height: 49,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xff305442),
                    border: Border.all(color: const Color(0xff637956)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: NooriText(
                    glyph,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: Color(0xfffadea0),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiCaption(
                        label,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Color(0xfffff1cc),
                        ),
                      ),
                      UiCaption(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xffc8d9ca),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xffe8c677),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageArch extends CustomPainter {
  const _LanguageArch();

  @override
  void paint(Canvas canvas, Size size) {
    for (final inset in [2.0, 12.0]) {
      final w = size.width;
      final h = 228.0 - inset;
      final path =
          Path()
            ..moveTo(inset, h)
            ..lineTo(inset, 125)
            ..quadraticBezierTo(inset, 95, w * .19, 72)
            ..quadraticBezierTo(w * .32, 53, w / 2, inset + 15)
            ..quadraticBezierTo(w * .68, 53, w * .81, 72)
            ..quadraticBezierTo(w - inset, 95, w - inset, 125)
            ..lineTo(w - inset, h);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x29e7c272)
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_LanguageArch oldDelegate) => false;
}
