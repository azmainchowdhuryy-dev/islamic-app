import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/feedback_service.dart';
import '../models/tasbih_preset.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../models/tasbih_state.dart';
import '../providers/tasbih_provider.dart';

class TasbihScreen extends ConsumerWidget {
  const TasbihScreen({super.key});

  void _onTap(BuildContext context, WidgetRef ref) {
    final strings = ref.read(stringsProvider);
    final reached = ref.read(tasbihProvider.notifier).increment();
    final state = ref.read(tasbihProvider);
    unawaited(
      FeedbackService.tap(
        vibration: state.vibration,
        sound: state.sound,
        strong: reached,
      ),
    );
    if (reached) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: NooriText(strings.t('target_completed'))));
    }
  }

  void _confirmReset(BuildContext context, WidgetRef ref, AppStrings strings) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: NooriText(strings.t('reset_title')),
        content: NooriText(strings.t('reset_body')),
        actions: [
          TextButton(
            key: const Key('cancel_reset'),
            onPressed: () => Navigator.pop(dialogContext),
            child: NooriText(strings.t('cancel')),
          ),
          FilledButton(
            key: const Key('confirm_reset'),
            onPressed: () {
              ref.read(tasbihProvider.notifier).resetSession();
              Navigator.pop(dialogContext);
            },
            child: NooriText(strings.t('reset')),
          ),
        ],
      ),
    );
  }

  void _openTasbihSelector(
    BuildContext context,
    WidgetRef ref,
    String activeKey,
    AppStrings strings,
  ) {
    final scheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final sheetHeight = MediaQuery.of(sheetContext).size.height * 0.78;
        return SizedBox(
          height: sheetHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: NooriText(
                          strings.t('choose_tasbih'),
                          key: const Key('tasbih_selection_title'),
                          style: Theme.of(sheetContext).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        key: const Key('close_tasbih_selector'),
                        tooltip: strings.t('close'),
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                    itemCount: tasbihPresets.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (itemContext, index) {
                      final preset = tasbihPresets[index];
                      final selected = preset.key == activeKey;
                      return Material(
                        color: selected
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: selected
                                ? scheme.primary
                                : scheme.outlineVariant,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: Key('tasbih_option_' + preset.key),
                          onTap: () {
                            ref
                                .read(tasbihProvider.notifier)
                                .selectDhikr(preset.key);
                            Navigator.pop(sheetContext);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _presetIcon(preset.iconName),
                                    color: scheme.primary,
                                    size: 23,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      NooriText(
                                        preset.title(strings.lang),
                                        style: Theme.of(itemContext)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              color: scheme.onSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      if (preset.arabic.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Directionality(
                                          textDirection: TextDirection.rtl,
                                          child: NooriText(
                                            preset.arabic,
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              color: scheme.onSurfaceVariant,
                                              fontSize: 17,
                                              height: 1.6,
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 3),
                                      NooriText(
                                        strings.t('target') +
                                            ' ' +
                                            strings.digits(preset.target),
                                        style: Theme.of(itemContext)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: selected
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                  size: 23,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static IconData _presetIcon(String name) {
    switch (name) {
      case 'fingerprint':
        return Icons.fingerprint;
      case 'sparkles':
        return Icons.auto_awesome;
      case 'favorite':
        return Icons.favorite_outline;
      case 'star':
        return Icons.star_outline;
      case 'mosque':
        return Icons.account_balance_outlined;
      case 'self_improvement':
        return Icons.self_improvement;
      case 'spa':
        return Icons.spa_outlined;
      case 'all_inclusive':
        return Icons.all_inclusive;
      case 'volunteer_activism':
        return Icons.volunteer_activism_outlined;
      default:
        return Icons.auto_awesome_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final state = ref.watch(tasbihProvider);
    final counter = state.active;
    final notifier = ref.read(tasbihProvider.notifier);
    final preset = tasbihPresetForKey(state.activeKey);
    final colors = Theme.of(context).colorScheme.copyWith(
      primary: noorGold, onPrimary: noorEmerald,
      secondary: noorGold, onSurface: noorIvory,
      onSurfaceVariant: noorIvory, outline: const Color(0xFF5B9280),
    );

    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: noorAppBar(
        title: strings.t('tasbih'),
        actions: [
          IconButton(
            key: const Key('reset_button'),
            tooltip: strings.t('reset'),
            onPressed: state.isLoading ? null : () => _confirmReset(context, ref, strings),
            icon: const Icon(Icons.restart_alt),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator(color: noorGold))
          : Theme(
              data: Theme.of(context).copyWith(colorScheme: colors),
              child: LayoutBuilder(builder: (context, constraints) {
                final ringSize = math.min(
                  constraints.maxWidth - 38,
                  (constraints.maxHeight * .56).clamp(170.0, 289.0).toDouble(),
                ).clamp(80.0, 289.0).toDouble();
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 265),
                              child: Material(
                                color: Colors.transparent,
                                child: Ink(
                                  decoration: noorPanel(radius: 28, selected: true),
                                  child: InkWell(
                                    key: const Key('select_tasbih_button'),
                                    borderRadius: BorderRadius.circular(28),
                                    onTap: () => _openTasbihSelector(context, ref, state.activeKey, strings),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      child: Row(
                                        children: [
                                          Icon(_presetIcon(preset.iconName), color: noorGold, size: 22),
                                          const SizedBox(width: 8),
                                          Expanded(child: Column(children: [
                                            NooriText(preset.title(strings.lang),
                                              key: const Key('active_tasbih_title'),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(color: noorIvory, fontSize: 18, fontWeight: FontWeight.w800)),
                                            if (preset.arabic.isNotEmpty)
                                              NooriText(preset.arabic, textDirection: TextDirection.rtl,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(color: noorIvory, fontSize: 13)),
                                          ])),
                                          const SizedBox(width: 6),
                                          const Icon(Icons.expand_more, color: noorGold),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Semantics(
                            label: '${strings.t('session_count')}: ${strings.digits(counter.session)} / ${strings.digits(counter.target)}',
                            excludeSemantics: true,
                            child: SizedBox.square(
                              key: const Key('tasbih_progress_ring'),
                              dimension: ringSize,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: counter.progress),
                                duration: MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero : const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                builder: (context, progress, child) =>
                                    CustomPaint(painter: _NoorTasbihRing(progress), child: child),
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: ringSize * .13),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          NooriText(
                                            strings.digits(counter.session),
                                            key: const Key('session_count'),
                                            style: TextStyle(color: const Color(0xFFFFE4A4), fontSize: ringSize * .151,
                                              fontWeight: FontWeight.w900, shadows: const [
                                                Shadow(color: Color(0x8C041E12), offset: Offset(0, 3), blurRadius: 6),
                                              ]),
                                          ),
                                          const SizedBox(width: 7),
                                          NooriText(
                                            '/ ${strings.digits(counter.target)}',
                                            key: const Key('session_of_target'),
                                            style: TextStyle(color: const Color(0xFFFFE4A4), fontSize: ringSize * .14,
                                              fontWeight: FontWeight.w800, shadows: const [
                                                Shadow(color: Color(0x8C041E12), offset: Offset(0, 3), blurRadius: 6),
                                              ]),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 13),
                          SizedBox(
                            width: double.infinity,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                  colors: [Color(0xFFFFF2B5), Color(0xFFFFCC48), Color(0xFFDA8E0C)],
                                  stops: [0, .45, 1],
                                ),
                                border: Border.all(color: noorGold),
                                boxShadow: const [BoxShadow(color: Color(0x44F1BB55), blurRadius: 8)],
                              ),
                              child: TextButton(
                                key: const Key('tap_button'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF08261B),
                                  minimumSize: const Size(44, 50),
                                  shape: const StadiumBorder(),
                                  textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w900),
                                ),
                                onPressed: () => _onTap(context, ref),
                                child: NooriText(strings.lang == 'bn' ? 'গণনা করুন' : 'Count'),
                              ),
                            ),
                          ),
                          if (counter.completed)
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  NooriText(
                                    strings.t('target_done_label'),
                                    style: const TextStyle(color: noorGold, fontWeight: FontWeight.w700),
                                  ),
                                  OutlinedButton.icon(
                                    key: const Key('tasbih_next_dhikr'),
                                    onPressed: notifier.selectNextDhikr,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: noorGold,
                                      backgroundColor: const Color(0xFF164635),
                                      minimumSize: const Size(48, 44),
                                      tapTargetSize: MaterialTapTargetSize.padded,
                                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                                      side: const BorderSide(color: Color(0xCFE6C777)),
                                    ),
                                    icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                                    iconAlignment: IconAlignment.end,
                                    label: NooriText(strings.lang == 'bn' ? 'পরবর্তী' : 'Next'),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Row(children: [
                              const Icon(Icons.bar_chart_rounded, color: noorGold),
                              const SizedBox(width: 9),
                              Expanded(child: NooriText(strings.t('total_count'),
                                style: const TextStyle(color: noorIvory, fontWeight: FontWeight.w600))),
                              Flexible(child: NooriText(strings.digits(counter.total),
                                key: const Key('total_count'),
                                textAlign: TextAlign.end,
                                style: const TextStyle(color: noorGold, fontSize: 19, fontWeight: FontWeight.w800))),
                            ]),
                          ),
                          const Divider(height: 1, color: Color(0xFF326B52)),
                                SwitchListTile(
                                  key: const Key('sound_switch'),
                                  dense: true,
                                  secondary: const Icon(Icons.volume_up_outlined, color: noorGold),
                                  title: NooriText(strings.t('sound'), style: const TextStyle(color: noorIvory)),
                                  value: state.sound,
                                  onChanged: notifier.setSound,
                                ),
                          const Divider(height: 1, color: Color(0xFF326B52)),
                          SwitchListTile(
                            key: const Key('vibration_switch'),
                            dense: true,
                            secondary: const Icon(Icons.vibration, color: noorGold),
                            title: NooriText(strings.t('vibration'), style: const TextStyle(color: noorIvory)),
                            value: state.vibration,
                            onChanged: notifier.setVibration,
                          ),
                          Container(
                            decoration: noorPanel(),
                            child: ExpansionTile(
                              key: const Key('tasbih_goal_controls'),
                              title: NooriText(strings.t('select_target'), style: const TextStyle(color: noorIvory)),
                              leading: const Icon(Icons.tune, color: noorGold),
                              iconColor: noorGold,
                              collapsedIconColor: noorGold,
                              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                              children: [
                                Wrap(
                                  spacing: 8, runSpacing: 6,
                                  children: [
                                    for (final target in tasbihTargets)
                                      ChoiceChip(
                                        key: Key('target_$target'),
                                        label: NooriText(strings.digits(target),
                                          style: TextStyle(color: counter.target == target ? noorEmerald : noorIvory)),
                                        backgroundColor: noorEmerald,
                                        selectedColor: noorGold,
                                        checkmarkColor: noorEmerald,
                                        selected: counter.target == target,
                                        onSelected: (_) => notifier.setTarget(target),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
    );
  }
}

class _NoorTasbihRing extends CustomPainter {
  const _NoorTasbihRing(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.shortestSide;
    final radius = unit * .451;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final outerRadius = radius + unit * .035;
    final edgeRect = Rect.fromCircle(center: center, radius: outerRadius);
    canvas.drawCircle(center, radius - unit * .025, Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF0C4330), Color(0xFF032D20), Color(0xFF001B13)],
        stops: [0, .73, 1],
      ).createShader(rect));
    canvas.drawCircle(center, outerRadius - 1, Paint()
      ..color = const Color(0x86E7B13C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * .068
      ..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF3C9E6F), Color(0xFF135037), Color(0xFF3C9829)],
        stops: [0, .6, 1],
      ).createShader(rect));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFFEFD38A), Color(0xFFB58228), Color(0xFFFFDE63)],
        stops: [0, .58, 1],
      ).createShader(edgeRect);
    canvas.drawCircle(center, outerRadius, edge);
    canvas.drawCircle(center, radius - unit * .034, edge);
    if (progress > 0) {
      const start = -math.pi / 2;
      final sweep = progress.clamp(0.0, 1.0).toDouble() * math.pi * 2;
      final width = unit * .065;
      canvas.drawArc(rect, start, sweep, false, Paint()
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = width + 1
        ..color = const Color(0xC9FFBD29)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawArc(rect, start, sweep, false, Paint()
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE5A0), Color(0xFFFFBC38), Color(0xFFE7A220)],
        ).createShader(rect));
      final end = start + sweep;
      final tip = center + Offset(math.cos(end), math.sin(end)) * radius;
      canvas.drawCircle(tip, width * .37, Paint()..color = const Color(0xFFFFEDB6));
    }
  }

  @override
  bool shouldRepaint(covariant _NoorTasbihRing oldDelegate) => progress != oldDelegate.progress;
}
