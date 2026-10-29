import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/sleep_entry.dart';
import '../../state/providers.dart';

/// Opens the sleep log. Pass [initial] to edit an entry or to confirm a
/// Bedside Mode recording.
Future<void> showSleepLogSheet(BuildContext context, {SleepEntry? initial, bool fromBedside = false}) =>
    showGlassSheet(context, builder: (_) => SleepLogSheet(initial: initial, fromBedside: fromBedside));

class SleepLogSheet extends ConsumerStatefulWidget {
  const SleepLogSheet({super.key, this.initial, this.fromBedside = false});

  final SleepEntry? initial;
  final bool fromBedside;

  @override
  ConsumerState<SleepLogSheet> createState() => _SleepLogSheetState();
}

enum _Picker { none, bed, wake }

class _SleepLogSheetState extends ConsumerState<SleepLogSheet> {
  late int _daysAgo;
  late DateTime _bed;
  late DateTime _wake;
  late int _awakenings;
  late int _restless;
  late int _quality;
  _Picker _open = _Picker.none;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final e = widget.initial;
    // Editing keeps the night's real date, however long ago it was.
    _daysAgo = e == null ? 0 : math.max(0, Dates.daysBetween(e.wakeTime, now));
    final wakeDay = DateTime(now.year, now.month, now.day - _daysAgo);
    _wake = e?.wakeTime ?? DateTime(wakeDay.year, wakeDay.month, wakeDay.day, 6, 30);
    _bed = e?.bedtime ?? DateTime(wakeDay.year, wakeDay.month, wakeDay.day - 1, 23, 0);
    _awakenings = e?.awakenings ?? 1;
    _restless = e?.restlessness ?? 2;
    _quality = e?.quality ?? 3;
  }

  /// Keeps the night anchored to the chosen wake date: bedtime is the
  /// evening before unless it is after midnight.
  void _normalise() {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day - _daysAgo);
    _wake = DateTime(day.year, day.month, day.day, _wake.hour, _wake.minute);
    final bedSameDay = DateTime(day.year, day.month, day.day, _bed.hour, _bed.minute);
    _bed = bedSameDay.isBefore(_wake) && _bed.hour < 12 ? bedSameDay : bedSameDay.subtract(const Duration(days: 1));
  }

  Duration get _duration => _wake.difference(_bed);

  Future<void> _save() async {
    _normalise();
    if (_duration.inMinutes < 60 || _duration.inHours > 18) {
      showToast(context, 'Check the times — that night is ${Dates.duration(_duration)}.', icon: CupertinoIcons.exclamationmark_triangle_fill);
      return;
    }
    setState(() => _saving = true);
    final entry = SleepEntry(
      bedtime: _bed,
      wakeTime: _wake,
      awakenings: _awakenings,
      restlessness: _restless,
      quality: _quality,
      source: widget.fromBedside || widget.initial?.source == SleepSource.bedside ? SleepSource.bedside : SleepSource.log,
      movementIndex: widget.initial?.movementIndex,
    );
    try {
      final actions = ref.read(actionsProvider);
      if (widget.initial != null && widget.initial!.id != entry.id && !widget.fromBedside) {
        await actions.deleteSleep(widget.initial!.id);
      }
      await actions.saveSleep(entry);
      Haptics.medium();
      if (mounted) {
        Navigator.of(context).pop();
        showToast(context, 'Sleep saved · ${Dates.duration(entry.duration)}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showToast(context, 'Couldn’t save. Check your connection.', icon: CupertinoIcons.exclamationmark_triangle_fill);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context, title: 'Delete this night?', message: 'This removes it from your sleep baseline.', confirmLabel: 'Delete', destructive: true);
    if (!ok || !mounted) return;
    await ref.read(actionsProvider).deleteSleep(widget.initial!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    _normalise();
    final editing = widget.initial != null && !widget.fromBedside;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.lg, Space.gutter, Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.fromBedside ? 'Good morning' : (editing ? 'Edit sleep' : 'Log sleep'),
                        style: NTType.title1.copyWith(color: p.textPrimary)),
                    Text(
                      widget.fromBedside ? 'Bedside Mode filled this in — adjust anything that looks off.' : 'About 20 seconds. Your best estimate is fine.',
                      style: NTType.footnote.copyWith(color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              if (editing)
                GlassIconButton(icon: CupertinoIcons.trash, semanticLabel: 'Delete night', iconColor: p.ink(NTColors.rose), onPressed: _delete),
            ],
          ),
          const SizedBox(height: Space.xl),
          if (!editing && !widget.fromBedside) ...[
            NTSegmented<int>(
              segments: const {0: 'Last night', 1: 'Night before', 2: '2 nights ago'},
              value: _daysAgo.clamp(0, 2),
              onChanged: (v) => setState(() => _daysAgo = v),
            ),
            const SizedBox(height: Space.lg),
          ],
          GlassSurface(
            radius: Radii.md,
            child: Column(
              children: [
                _TimeRow(
                  icon: CupertinoIcons.moon_fill,
                  label: 'Went to sleep',
                  time: _bed,
                  open: _open == _Picker.bed,
                  onTap: () => setState(() => _open = _open == _Picker.bed ? _Picker.none : _Picker.bed),
                  onChanged: (t) => setState(() => _bed = t),
                ),
                Container(height: 0.6, color: p.hairline, margin: const EdgeInsets.only(left: 56)),
                _TimeRow(
                  icon: CupertinoIcons.sunrise_fill,
                  label: 'Woke up',
                  time: _wake,
                  open: _open == _Picker.wake,
                  onTap: () => setState(() => _open = _open == _Picker.wake ? _Picker.none : _Picker.wake),
                  onChanged: (t) => setState(() => _wake = t),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, Space.sm, 0, 0),
            child: Text('${Dates.duration(_duration)} in bed', style: NTType.subhead.copyWith(color: p.accent, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: Space.xl),
          _Label('Times you woke up'),
          GlassSurface(
            radius: Radii.md,
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
            child: Row(
              children: [
                Text('$_awakenings', style: NTType.metricSmall.copyWith(color: p.textPrimary)),
                const SizedBox(width: Space.sm),
                Text(_awakenings == 1 ? 'awakening' : 'awakenings', style: NTType.callout.copyWith(color: p.textSecondary)),
                const Spacer(),
                _StepButton(icon: CupertinoIcons.minus, label: 'Fewer', onTap: _awakenings > 0 ? () => setState(() => _awakenings--) : null),
                const SizedBox(width: Space.sm),
                _StepButton(icon: CupertinoIcons.plus, label: 'More', onTap: _awakenings < 15 ? () => setState(() => _awakenings++) : null),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          _Label('How restless was the night?'),
          _Scale(
            value: _restless,
            labels: const ['Very still', 'Calm', 'Some tossing', 'Restless', 'Very restless'],
            colors: NTColors.sleep,
            onChanged: (v) => setState(() => _restless = v),
          ),
          const SizedBox(height: Space.xl),
          _Label('Sleep quality'),
          _Scale(
            value: _quality,
            labels: const ['Poor', 'Fair', 'Okay', 'Good', 'Great'],
            colors: const [Color(0xFF45CDBE), Color(0xFF3FCB97)],
            onChanged: (v) => setState(() => _quality = v),
          ),
          const SizedBox(height: Space.xxl),
          NTButton(label: 'Save', loading: _saving, onPressed: _save),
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
        child: Text(text, style: NTType.subhead.copyWith(color: context.nt.textSecondary)),
      );
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.icon, required this.label, required this.time, required this.open, required this.onTap, required this.onChanged});

  final IconData icon;
  final String label;
  final DateTime time;
  final bool open;
  final VoidCallback onTap;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Column(
      children: [
        Pressable(
          onTap: onTap,
          scale: 0.99,
          semanticLabel: '$label, ${Dates.time(time)}',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
            child: Row(
              children: [
                GradientIcon(icon, gradient: NTColors.sleep, size: 30),
                const SizedBox(width: Space.md),
                Expanded(child: Text(label, style: NTType.body.copyWith(color: p.textPrimary))),
                AnimatedContainer(
                  duration: Motion.fast,
                  padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: open ? p.accent.withValues(alpha: 0.2) : p.textPrimary.withValues(alpha: 0.07),
                  ),
                  child: Text(
                    Dates.time(time),
                    style: NTType.headline.copyWith(color: open ? p.accent : p.textPrimary, fontFeatures: NTType.tabular),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.normal,
          curve: Motion.emphasized,
          child: open
              ? SizedBox(
                  height: 180,
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: time,
                    minuteInterval: 1,
                    onDateTimeChanged: onChanged,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: GlassIconButton(icon: icon, semanticLabel: label, onPressed: onTap, blur: 0),
      );
}

/// Five-step capsule scale with a label for the current value.
class _Scale extends StatelessWidget {
  const _Scale({required this.value, required this.labels, required this.colors, required this.onChanged});

  final int value;
  final List<String> labels;
  final List<Color> colors;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: Pressable(
                  onTap: () => onChanged(i),
                  semanticLabel: labels[i - 1],
                  child: Semantics(
                    selected: i == value,
                    child: AnimatedContainer(
                      duration: Motion.fast,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(12)),
                        gradient: i <= value ? LinearGradient(colors: colors) : solidGradient(p.textPrimary.withValues(alpha: 0.07)),
                      ),
                      child: Text(
                        '$i',
                        style: NTType.headline.copyWith(color: i <= value ? Colors.white : p.textSecondary),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: Space.xs, top: Space.sm),
          child: Text(labels[value - 1], style: NTType.footnote.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
