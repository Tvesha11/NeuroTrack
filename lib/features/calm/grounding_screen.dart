import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/pressable.dart';
import '../../state/providers.dart';

class _Step {
  const _Step(this.count, this.sense, this.prompt, this.icon, this.colors);

  final int count;
  final String sense;
  final String prompt;
  final IconData icon;

  /// Bright stop first, deep stop last.
  final List<Color> colors;

  /// Deep enough for white text and numbers (≥ 4.5:1 on every stop).
  List<Color> get deep => [colors.last, Color.lerp(colors.last, NTColors.navy, 0.22)!];
}

const _steps = [
  _Step(5, 'things you can see', 'Look around slowly. A colour, a shape, the way the light falls.', CupertinoIcons.eye_fill, [Color(0xFF7CC4F7), Color(0xFF2F6FC6)]),
  _Step(4, 'things you can feel', 'The chair beneath you, your feet on the floor, the air on your skin.', CupertinoIcons.hand_raised_fill, [Color(0xFF7BD49A), Color(0xFF1E7D52)]),
  _Step(3, 'things you can hear', 'Near and far — a fan, traffic, birds, your own breath.', CupertinoIcons.ear, [Color(0xFFFFD27A), Color(0xFFB5531C)]),
  _Step(2, 'things you can smell', 'Or two smells you love — chai, rain on dry earth, fresh laundry.', CupertinoIcons.leaf_arrow_circlepath, [Color(0xFFF7A6BF), Color(0xFFB83A66)]),
  _Step(1, 'thing you can taste', 'Or one kind thing you can say to yourself right now.', CupertinoIcons.heart_fill, [Color(0xFFF7A77E), Color(0xFFB04A5E)]),
];

/// The 5-4-3-2-1 grounding exercise: notice five things you can see, four
/// you can feel, three you can hear, two you can smell and one you can
/// taste. A tap for each thing noticed keeps attention in the present.
class GroundingScreen extends ConsumerStatefulWidget {
  const GroundingScreen({super.key});

  @override
  ConsumerState<GroundingScreen> createState() => _GroundingScreenState();
}

class _GroundingScreenState extends ConsumerState<GroundingScreen> {
  final _started = DateTime.now();
  int _step = 0;
  int _noticed = 0;
  bool _done = false;

  void _tapDot() {
    final step = _steps[_step];
    if (_noticed >= step.count) return;
    Haptics.selection();
    setState(() => _noticed++);
  }

  void _next() {
    if (_step == _steps.length - 1) {
      Haptics.medium();
      final seconds = DateTime.now().difference(_started).inSeconds;
      if (seconds >= 20) {
        ref.read(calmLogProvider.notifier).add(CalmSession(at: DateTime.now(), exercise: 'grounding', seconds: seconds));
      }
      setState(() => _done = true);
      return;
    }
    Haptics.light();
    setState(() {
      _step++;
      _noticed = 0;
    });
  }

  void _back() {
    if (_step == 0) return;
    setState(() {
      _step--;
      _noticed = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final step = _steps[_step];
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(scheme: AuroraScheme.calm, animate: true)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                  child: Column(
                    children: [
                      const SizedBox(height: Space.sm),
                      Row(
                        children: [
                          GlassIconButton(icon: CupertinoIcons.xmark, semanticLabel: 'Close', onPressed: () => Navigator.of(context).maybePop()),
                          Expanded(
                            child: Column(
                              children: [
                                Text('5-4-3-2-1 grounding', style: NTType.headline.copyWith(color: p.textPrimary)),
                                Text(_done ? 'Finished' : 'Step ${_step + 1} of ${_steps.length}', style: NTType.caption.copyWith(color: p.textSecondary)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: Motion.normal,
                          switchInCurve: Motion.emphasized,
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a), child: child),
                          ),
                          child: _done ? _finished(p) : _stepView(p, step),
                        ),
                      ),
                      if (_done)
                        NTButton(label: 'Done', icon: CupertinoIcons.checkmark_alt, onPressed: () => Navigator.of(context).maybePop())
                      else
                        Row(
                          children: [
                            if (_step > 0) ...[
                              Expanded(child: NTButton.glass(label: 'Back', onPressed: _back)),
                              const SizedBox(width: Space.md),
                            ],
                            Expanded(
                              flex: 2,
                              child: NTButton(
                                label: _step == _steps.length - 1 ? 'Finish' : 'Next',
                                gradient: step.deep,
                                onPressed: _next,
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: Space.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepView(NTPalette p, _Step step) {
    return Column(
      key: ValueKey(_step),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: ShapeDecoration(
            shape: const CircleBorder(),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: step.deep),
            shadows: [BoxShadow(color: step.colors.last.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 14), spreadRadius: -10)],
          ),
          child: Center(child: Text('${step.count}', style: NTType.display.copyWith(color: Colors.white, fontSize: 56))),
        ),
        const SizedBox(height: Space.xl),
        Text('Notice ${step.count} ${step.sense}', textAlign: TextAlign.center, style: NTType.title1.copyWith(color: p.textPrimary)),
        const SizedBox(height: Space.sm),
        Text(step.prompt, textAlign: TextAlign.center, style: NTType.body.copyWith(color: p.textSecondary)),
        const SizedBox(height: Space.xxl),
        Text('Tap a circle for each one', style: NTType.caption.copyWith(color: p.textTertiary)),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.md,
          runSpacing: Space.md,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < step.count; i++)
              Pressable(
                onTap: _tapDot,
                semanticLabel: i < _noticed ? 'Noticed' : 'Notice one more',
                focusRadius: 26,
                child: AnimatedContainer(
                  duration: Motion.fast,
                  curve: Motion.spring,
                  width: 52,
                  height: 52,
                  decoration: ShapeDecoration(
                    shape: CircleBorder(side: BorderSide(color: i < _noticed ? Colors.transparent : p.textPrimary.withValues(alpha: 0.25), width: 2)),
                    gradient: i < _noticed ? LinearGradient(colors: step.colors) : solidGradient(p.glassFill),
                  ),
                  child: Icon(i < _noticed ? CupertinoIcons.checkmark_alt : step.icon, color: i < _noticed ? Colors.white : p.textTertiary, size: 22),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _finished(NTPalette p) {
    return Column(
      key: const ValueKey('done'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Companion(size: 140, mood: CompanionMood.bright, lit: true),
        const SizedBox(height: Space.xl),
        Text('You’re here, right now', textAlign: TextAlign.center, style: NTType.title1.copyWith(color: p.textPrimary)),
        const SizedBox(height: Space.sm),
        Text(
          'Fifteen small things noticed. Come back to this any time your thoughts start to race.',
          textAlign: TextAlign.center,
          style: NTType.body.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}
