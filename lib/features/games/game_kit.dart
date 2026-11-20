import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../data/models/game_info.dart';
import '../../data/models/game_session.dart';
import '../../state/providers.dart';
import 'game_result_screen.dart';

/// Immersive route used for tasks and results.
Route<T> gameRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 450),
  reverseTransitionDuration: const Duration(milliseconds: 280),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, animation, _, child) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween(begin: 1.04, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Motion.emphasized)),
      child: child,
    ),
  ),
);

/// Builds the session and swaps the task for its results page.
void finishGame(
  BuildContext context,
  WidgetRef ref, {
  required GameInfo game,
  required DateTime startedAt,
  required Map<String, double> features,
  Map<String, Object?> meta = const {},
}) {
  final session = GameSession(
    id: ref.read(actionsProvider).newId(),
    game: game.id,
    startedAt: startedAt,
    duration: DateTime.now().difference(startedAt),
    features: {
      for (final e in features.entries)
        if (e.value.isFinite) e.key: e.value,
    },
    // Firestore stores NaN/Infinity awkwardly; record them as missing.
    meta: {for (final e in meta.entries) e.key: (e.value is double && !(e.value as double).isFinite) ? null : e.value},
  );
  Haptics.medium();
  Navigator.of(context).pushReplacement(gameRoute(GameResultScreen(session: session)));
}

/// Dark, distraction-free frame shared by every task. Tasks always render on
/// the same dark background so stimuli look identical session to session,
/// whatever the app theme.
class GameFrame extends StatelessWidget {
  const GameFrame({super.key, required this.game, required this.child, this.status, this.progress, this.instruction});

  final GameInfo game;
  final Widget child;
  final String? status;
  final double? progress;
  final String? instruction;

  static Future<void> confirmExit(BuildContext context, GameInfo game) async {
    final quit = await confirmDialog(
      context,
      title: 'Quit ${game.title}?',
      message: 'This attempt won’t be saved.',
      confirmLabel: 'Quit',
      destructive: true,
    );
    if (quit && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildNeuroTheme(NTPalette.task),
      child: Builder(
        builder: (context) {
          final p = context.nt;
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) confirmExit(context, game);
            },
            child: Scaffold(
              backgroundColor: p.bgDeep,
              body: Stack(
                children: [
                  Positioned.fill(child: AuroraBackground.custom(colors: [game.stage.first, const Color(0xFF1F4170), game.stage.last])),
                  // On tablets and desktops the task plays in a phone-sized
                  // stage, so targets and stimuli keep the same size.
                  SafeArea(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
                              child: Row(
                                children: [
                                  GlassIconButton(
                                    icon: CupertinoIcons.xmark,
                                    semanticLabel: 'Quit task',
                                    onPressed: () => confirmExit(context, game),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(game.title, style: TaskType.headline.copyWith(color: p.textPrimary)),
                                        if (instruction != null)
                                          Text(
                                            instruction!,
                                            textAlign: TextAlign.center,
                                            style: TaskType.caption.copyWith(color: p.textSecondary),
                                          ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: 56,
                                    child: Text(
                                      status ?? '',
                                      textAlign: TextAlign.right,
                                      style: TaskType.headline.copyWith(color: p.textPrimary, fontFeatures: TaskType.tabular),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (progress != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(Space.gutter, Space.md, Space.gutter, 0),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: progress!.clamp(0.0, 1.0),
                                    minHeight: 4,
                                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                                    valueColor: AlwaysStoppedAnimation(game.stage.last),
                                  ),
                                ),
                              ),
                            Expanded(child: child),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 3 · 2 · 1 countdown with haptic ticks.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.onDone, this.label});

  final VoidCallback onDone;
  final String? label;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  int _n = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    Haptics.light();
    _timer = Timer.periodic(const Duration(milliseconds: 750), (t) {
      if (_n == 1) {
        t.cancel();
        Haptics.medium();
        widget.onDone();
      } else {
        Haptics.light();
        setState(() => _n--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: Tween(begin: 1.6, end: 1.0).animate(CurvedAnimation(parent: a, curve: Motion.emphasized)),
              child: FadeTransition(opacity: a, child: child),
            ),
            child: Text(
              '$_n',
              key: ValueKey(_n),
              style: TaskType.display.copyWith(fontSize: 128, color: p.textPrimary, fontFeatures: TaskType.tabular),
            ),
          ),
          if (widget.label != null) Text(widget.label!, style: TaskType.headline.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }
}

/// Pre-round card: what to do next and a big start button.
class ReadyCard extends StatelessWidget {
  const ReadyCard({
    super.key,
    required this.game,
    required this.title,
    required this.body,
    required this.onStart,
    this.icon,
    this.buttonLabel = 'I’m ready',
  });

  final GameInfo game;
  final String title;
  final String body;
  final VoidCallback onStart;
  final IconData? icon;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Padding(
      padding: const EdgeInsets.all(Space.gutter),
      child: Column(
        children: [
          const Spacer(),
          GradientIcon(icon ?? game.icon, gradient: game.stage, size: 76),
          const SizedBox(height: Space.xxl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TaskType.title1.copyWith(color: p.textPrimary),
          ),
          const SizedBox(height: Space.md),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TaskType.body.copyWith(color: p.textSecondary),
          ),
          const Spacer(),
          NTButton(label: buttonLabel, gradient: game.stage, onPressed: onStart),
          const SizedBox(height: Space.lg),
        ],
      ),
    );
  }
}

/// Shown when a round produced too little data to score fairly.
class RetryCard extends StatelessWidget {
  const RetryCard({super.key, required this.game, required this.message, required this.onRetry});

  final GameInfo game;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ReadyCard(
    game: game,
    icon: CupertinoIcons.arrow_counterclockwise,
    title: 'Let’s try that again',
    body: message,
    buttonLabel: 'Try again',
    onStart: onRetry,
  );
}
