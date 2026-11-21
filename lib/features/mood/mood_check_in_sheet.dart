import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/meadow_scene.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/text_field.dart';
import '../../data/models/mood_entry.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../calm/breathe_screen.dart';
import '../calm/breathing.dart';

/// Opens today's inner-weather check-in (or edits it).
Future<void> showMoodCheckIn(BuildContext context) => showGlassSheet(context, builder: (_) => const MoodCheckInSheet());

/// "How's your inner weather?" — pick a sky, then optionally energy,
/// stress, a little context and one good thing. About 20 seconds. The sky
/// and Jugnu at the top change as you choose.
class MoodCheckInSheet extends ConsumerStatefulWidget {
  const MoodCheckInSheet({super.key});

  @override
  ConsumerState<MoodCheckInSheet> createState() => _MoodCheckInSheetState();
}

class _MoodCheckInSheetState extends ConsumerState<MoodCheckInSheet> {
  late final MoodEntry? _existing = ref.read(todayMoodProvider);
  late Weather? _weather = _existing?.weather;
  late int _energy = _existing?.energy ?? 3;
  late int _stress = _existing?.stress ?? 2;
  late final Set<String> _tags = {...?_existing?.tags};
  late final _good = TextEditingController(text: _existing?.goodThing ?? '');
  bool _saving = false;
  bool _breatheAfter = false;

  @override
  void dispose() {
    _good.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final weather = _weather;
    if (weather == null) return;
    setState(() => _saving = true);
    final note = _good.text.trim();
    final entry = MoodEntry(
      at: DateTime.now(),
      weather: weather,
      energy: _energy,
      stress: _stress,
      tags: [for (final t in DayTag.values) if (_tags.contains(t.key)) t.key],
      goodThing: note.isEmpty ? null : note,
    );
    try {
      await ref.read(actionsProvider).saveMood(entry);
      Haptics.medium();
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop();
      showToast(context, 'Checked in · ${weather.label}', icon: weather.icon);
      if (_breatheAfter && weather.heavy) {
        nav.push(CupertinoPageRoute(fullscreenDialog: true, builder: (_) => const BreatheScreen(pattern: BreathPattern.sigh)));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showToast(context, 'Couldn’t save. Check your connection.', icon: CupertinoIcons.exclamationmark_triangle_fill);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final w = _weather;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.lg, Space.gutter, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(Radii.lg),
            child: SizedBox(
              height: 138,
              child: MeadowScene(
                weather: w,
                daysCared: report.activeDays,
                companionMood: CompanionMood.fromWeather(w),
                companionGrowth: report.learningDay / BaselineEngine.learningDays,
                companionLit: report.ready,
                companionScale: 0.6,
                companionX: 0.5,
              ),
            ),
          ),
          const SizedBox(height: Space.lg),
          Semantics(
            header: true,
            child: Text(_existing == null ? 'How’s your inner weather?' : 'Update today’s weather', style: NTType.title1.copyWith(color: p.textPrimary)),
          ),
          const SizedBox(height: Space.xs),
          Text(
            'No right answers. It helps $companionName — and your baseline — make sense of today.',
            style: NTType.footnote.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              for (final (i, option) in Weather.values.indexed) ...[
                if (i > 0) const SizedBox(width: Space.sm),
                Expanded(
                  child: _WeatherTile(
                    weather: option,
                    selected: option == w,
                    onTap: () {
                      Haptics.selection();
                      setState(() => _weather = option);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.md),
          AnimatedSwitcher(
            duration: Motion.fast,
            child: Text(
              w?.feeling ?? 'Tap the sky that fits today',
              key: ValueKey(w),
              style: NTType.headline.copyWith(color: w == null ? p.textTertiary : p.accent),
            ),
          ),
          const SizedBox(height: Space.xl),
          const _Label('Energy'),
          StepScale(
            value: _energy,
            labels: const ['Running on empty', 'Low', 'Okay', 'Good', 'Full of energy'],
            colors: NTColors.tileWarm,
            onChanged: (v) => setState(() => _energy = v),
          ),
          const SizedBox(height: Space.xl),
          const _Label('Stress'),
          StepScale(
            value: _stress,
            labels: const ['Calm', 'A little', 'Some', 'Quite a lot', 'Very stressed'],
            colors: const [Color(0xFF8FB0D6), Color(0xFF4A6A9A)],
            onChanged: (v) => setState(() => _stress = v),
          ),
          const SizedBox(height: Space.xl),
          const _Label('Anything else today?'),
          Padding(
            padding: const EdgeInsets.only(left: Space.xs, bottom: Space.md),
            child: Text('Optional — it helps explain ups and downs in your results.', style: NTType.caption.copyWith(color: p.textTertiary)),
          ),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final t in DayTag.values)
                _TagChip(
                  tag: t,
                  selected: _tags.contains(t.key),
                  onTap: () => setState(() => _tags.contains(t.key) ? _tags.remove(t.key) : _tags.add(t.key)),
                ),
            ],
          ),
          const SizedBox(height: Space.xl),
          NTTextField(
            controller: _good,
            label: 'One good thing today',
            hint: 'Optional — big or tiny',
            icon: CupertinoIcons.sparkles,
            maxLength: MoodEntry.maxGoodThing,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
          ),
          AnimatedSize(
            duration: Motion.normal,
            curve: Motion.emphasized,
            child: w != null && w.heavy
                ? Padding(
                    padding: const EdgeInsets.only(top: Space.xl),
                    child: _HeavyDayCard(
                      breathe: _breatheAfter,
                      onBreathe: (v) => setState(() => _breatheAfter = v),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: Space.xxl),
          NTButton(
            label: _existing == null ? 'Check in' : 'Update check-in',
            icon: w?.icon,
            loading: _saving,
            onPressed: w == null ? null : _save,
          ),
          const SizedBox(height: Space.md),
          Text(
            'Private to your account. It adds context to your baseline — it is never a diagnosis.',
            textAlign: TextAlign.center,
            style: NTType.caption.copyWith(color: p.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: Space.xs, bottom: Space.sm),
        child: Text(text, style: NTType.subhead.copyWith(color: context.nt.textSecondary, fontWeight: FontWeight.w600)),
      );
}

class _WeatherTile extends StatelessWidget {
  const _WeatherTile({required this.weather, required this.selected, required this.onTap});

  final Weather weather;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final radius = BorderRadius.circular(Radii.md);
    return Pressable(
      onTap: onTap,
      semanticLabel: '${weather.label}: ${weather.feeling}',
      excludeSemantics: true,
      focusRadius: Radii.md,
      child: Semantics(
        selected: selected,
        child: AnimatedContainer(
          duration: Motion.fast,
          curve: Motion.emphasized,
          height: 86,
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(
              borderRadius: radius,
              side: BorderSide(color: selected ? Colors.transparent : p.glassBorder),
            ),
            gradient: selected
                ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: weather.colors)
                : solidGradient(p.glassFillStrong),
            shadows: selected
                ? [BoxShadow(color: weather.colors.last.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -6)]
                : const [],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.15 : 1,
                duration: Motion.normal,
                curve: Motion.spring,
                child: Icon(weather.icon, size: 28, color: selected ? Colors.white : p.ink(weather.colors.last)),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  weather.label.split(' ').first,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: NTType.caption.copyWith(color: selected ? Colors.white : p.textSecondary, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.tag, required this.selected, required this.onTap});

  final DayTag tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Pressable(
      onTap: onTap,
      semanticLabel: tag.label,
      excludeSemantics: true,
      child: Semantics(
        selected: selected,
        button: true,
        label: tag.label,
        child: AnimatedContainer(
          duration: Motion.fast,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 9),
          decoration: ShapeDecoration(
            shape: StadiumBorder(side: BorderSide(color: selected ? Colors.transparent : p.glassBorder)),
            gradient: selected ? const LinearGradient(colors: NTColors.brandButton) : solidGradient(p.glassFill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? CupertinoIcons.checkmark_alt : tag.icon, size: 15, color: selected ? Colors.white : p.textSecondary),
              const SizedBox(width: 6),
              Text(tag.label, style: NTType.subhead.copyWith(color: selected ? Colors.white : p.textPrimary, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown on rainy and stormy days: kindness first, a calm minute, and
/// where to find real support.
class _HeavyDayCard extends StatelessWidget {
  const _HeavyDayCard({required this.breathe, required this.onBreathe});

  final bool breathe;
  final ValueChanged<bool> onBreathe;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return GlassCard(
      tint: NTColors.blossom,
      tintStrength: 0.12,
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Companion(size: 52, mood: CompanionMood.calm, animate: false),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text('Heavy days happen. Be gentle with yourself today.', style: NTType.headline.copyWith(color: p.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Pressable(
            onTap: () => onBreathe(!breathe),
            semanticLabel: 'Take a calm minute with $companionName after saving',
            excludeSemantics: true,
            child: Semantics(
              checked: breathe,
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: Motion.fast,
                    width: 26,
                    height: 26,
                    decoration: ShapeDecoration(
                      shape: CircleBorder(side: BorderSide(color: breathe ? Colors.transparent : p.textTertiary, width: 1.6)),
                      color: breathe ? NTColors.meadow : Colors.transparent,
                    ),
                    child: breathe ? const Icon(CupertinoIcons.checkmark_alt, size: 16, color: Colors.white) : null,
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Text('Take a calm minute with $companionName after saving', style: NTType.callout.copyWith(color: p.textPrimary)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          Container(height: 0.6, color: p.hairline),
          const SizedBox(height: Space.md),
          Text(
            'If it feels like too much, you don’t have to carry it alone. Tele-MANAS is free, confidential and '
            'open 24×7 in many Indian languages — call 14416 or 1-800-891-4416. In an emergency, call 112 '
            '(outside India, your local emergency number).',
            style: NTType.footnote.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}
