import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/services/baseline_engine.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'buttons.dart';
import 'glass.dart';
import 'pressable.dart';

/// Section title with an optional trailing action, iOS-style.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.action, this.onAction, this.inset = Space.gutter});

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  /// Horizontal inset; 0 inside website columns that are already padded.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, Space.xxl, inset, Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NTType.title2.copyWith(color: p.textPrimary)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle!, style: NTType.footnote.copyWith(color: p.textSecondary)),
                    ),
                ],
              ),
            ),
          ),
          if (action != null)
            Pressable(
              onTap: onAction,
              semanticLabel: action,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.sm, horizontal: Space.xs),
                child: Text(action!, style: NTType.subhead.copyWith(color: p.accent, fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Status capsule: colour + icon + words, never colour alone.
class StatusPill extends StatelessWidget {
  const StatusPill(this.signal, {super.key, this.short = false, this.onDark = false});

  final Signal signal;
  final bool short;

  /// Forces light-on-dark styling (for use on vivid banners).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final dark = onDark || p.isDark;
    final ink = onDark ? Colors.white : p.ink(signal.color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: onDark ? Colors.white.withValues(alpha: 0.18) : signal.color.withValues(alpha: dark ? 0.16 : 0.14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(signal.icon, size: 13, color: ink),
          const SizedBox(width: 5),
          Text(short ? signal.short : signal.label, style: NTType.caption.copyWith(color: ink, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// iOS-Settings-style rounded-square icon with a gradient fill.
class GradientIcon extends StatelessWidget {
  const GradientIcon(this.icon, {super.key, required this.gradient, this.size = 36, this.iconSize});

  final IconData icon;
  final List<Color> gradient;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(size * 0.3)),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradient),
        shadows: [BoxShadow(color: gradient.first.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4), spreadRadius: -4)],
      ),
      child: Icon(icon, color: Colors.white, size: iconSize ?? size * 0.5),
    );
  }
}

/// Inset grouped list section (Settings.app pattern).
class GroupedSection extends StatelessWidget {
  const GroupedSection({super.key, this.header, this.footer, required this.children, this.inset = Space.gutter});

  final String? header;
  final String? footer;
  final List<Widget> children;

  /// Horizontal inset; 0 inside website columns that are already padded.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) {
        rows.add(Padding(padding: const EdgeInsets.only(left: 64), child: Container(height: 0.6, color: p.hairline)));
      }
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.xxl, Space.lg, Space.sm),
              child: Text(header!.toUpperCase(), style: NTType.overline.copyWith(color: p.textSecondary)),
            ),
          GlassSurface(radius: Radii.md, child: Column(children: rows)),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
              child: Text(footer!, style: NTType.footnote.copyWith(color: p.textSecondary)),
            ),
        ],
      ),
    );
  }
}

class GroupedTile extends StatelessWidget {
  const GroupedTile({
    super.key,
    required this.title,
    this.icon,
    this.gradient = NTColors.brandButton,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.chevron = true,
  });

  final String title;
  final IconData? icon;
  final List<Color> gradient;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final titleColor = destructive ? p.ink(NTColors.rose) : p.textPrimary;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
      child: Row(
        children: [
          if (icon != null) ...[
            GradientIcon(icon!, gradient: destructive ? NTColors.tileDanger : gradient, size: 32),
            const SizedBox(width: Space.lg),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: NTType.body.copyWith(color: titleColor, fontWeight: FontWeight.w500)),
                if (subtitle != null)
                  Text(subtitle!, style: NTType.footnote.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
          if (value != null)
            Padding(
              padding: const EdgeInsets.only(left: Space.sm),
              child: Text(value!, style: NTType.callout.copyWith(color: p.textSecondary)),
            ),
          ?trailing,
          if (onTap != null && chevron && trailing == null) ...[
            const SizedBox(width: Space.sm),
            Icon(CupertinoIcons.chevron_right, size: 16, color: p.textTertiary),
          ],
        ],
      ),
    );
    if (onTap == null) return ConstrainedBox(constraints: const BoxConstraints(minHeight: 52), child: row);
    return Pressable(onTap: onTap, scale: 0.985, child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 52), child: row));
  }
}

/// Wrapping single-select chips.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({super.key, required this.options, required this.selected, required this.onSelected, this.labelOf, this.accent});

  final List<T> options;
  final T? selected;
  final ValueChanged<T> onSelected;
  final String Function(T)? labelOf;
  final List<Color>? accent;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    // White labels stay ≥ 4.5:1 whatever accent is passed.
    final colors = legibleGradient(accent ?? NTColors.brandButton);
    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (final o in options)
          Pressable(
            onTap: () => onSelected(o),
            semanticLabel: labelOf?.call(o) ?? '$o',
            child: Semantics(
              selected: o == selected,
              child: AnimatedContainer(
                duration: Motion.fast,
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 11),
                decoration: ShapeDecoration(
                  shape: StadiumBorder(side: BorderSide(color: o == selected ? Colors.transparent : p.glassBorder)),
                  gradient: o == selected ? LinearGradient(colors: colors) : solidGradient(p.glassFill),
                ),
                child: Text(
                  labelOf?.call(o) ?? '$o',
                  style: NTType.subhead.copyWith(
                    color: o == selected ? Colors.white : p.textPrimary,
                    fontWeight: o == selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Five-step capsule scale (1–5) with a label for the current value.
class StepScale extends StatelessWidget {
  const StepScale({super.key, required this.value, required this.labels, required this.colors, required this.onChanged});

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

/// Themed iOS sliding segmented control.
class NTSegmented<T extends Object> extends StatelessWidget {
  const NTSegmented({super.key, required this.segments, required this.value, required this.onChanged});

  final Map<T, String> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: value,
        backgroundColor: p.isDark ? Colors.white.withValues(alpha: 0.08) : p.textPrimary.withValues(alpha: 0.07),
        thumbColor: p.raised,
        padding: const EdgeInsets.all(3),
        onValueChanged: (v) {
          if (v != null) onChanged(v);
        },
        children: {
          for (final e in segments.entries)
            e.key: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Text(e.value, style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
            ),
        },
      ),
    );
  }
}

/// Glass bottom sheet with a grabber and a frosted backdrop. On wide
/// screens (the website) the same content opens as a centred glass dialog.
Future<T?> showGlassSheet<T>(BuildContext context, {required WidgetBuilder builder, bool scrollable = true}) {
  final p = context.nt;
  if (Layout.isWide(context)) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: p.scrim,
      transitionDuration: Motion.normal,
      pageBuilder: (ctx, _, _) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(Radii.xl),
                child: BackdropFilter(
                  filter: frostFilter(30),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.sheet,
                      border: Border.all(color: p.glassBorder),
                      borderRadius: BorderRadius.circular(Radii.xl),
                    ),
                    child: Material(type: MaterialType.transparency, child: builder(ctx)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (ctx, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Motion.emphasized)),
          child: child,
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: scrollable,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: p.scrim,
    elevation: 0,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: ClipRSuperellipse(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.sheet,
              border: Border(top: BorderSide(color: p.glassBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: Space.sm),
                  Container(
                    width: 38,
                    height: 5,
                    decoration: ShapeDecoration(shape: const StadiumBorder(), color: p.textTertiary.withValues(alpha: 0.5)),
                  ),
                  Flexible(child: builder(ctx)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Native-looking confirmation dialog.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(message)),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        CupertinoDialogAction(
          isDestructiveAction: destructive,
          isDefaultAction: !destructive,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showToast(BuildContext context, String message, {IconData icon = CupertinoIcons.checkmark_circle_fill}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: Space.sm),
        Expanded(child: Text(message)),
      ]),
      margin: Layout.isWide(context)
          ? EdgeInsets.fromLTRB(_toastSide(context), 0, _toastSide(context), Space.xxxl)
          : const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, 110),
      duration: const Duration(seconds: 3),
    ));
}

/// Centres a ~480-wide toast on wide screens.
double _toastSide(BuildContext context) => ((MediaQuery.sizeOf(context).width - 480) / 2).clamp(Space.gutter, double.infinity);
