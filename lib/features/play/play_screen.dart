import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/companion.dart';
import '../../core/widgets/banner.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page.dart';
import '../../data/models/domain.dart';
import '../../data/models/game_info.dart';
import '../../data/services/baseline_engine.dart';
import '../../state/providers.dart';
import '../calm/calm_corner.dart';
import '../common/launch.dart';

class PlayScreen extends ConsumerStatefulWidget {
  const PlayScreen({super.key});

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends ConsumerState<PlayScreen> {
  Domain? _filter;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final report = ref.watch(reportProvider);
    final plan = BaselineEngine.planFor(report.now);
    final done = plan.where(report.playedToday.contains).length;
    final next = nextCheckInGame(report);
    final games = Games.all.where((g) => _filter == null || g.domain == _filter).toList();

    final wide = Layout.isWide(context);
    final checkIn = NTBanner(
      gradient: NTColors.bannerCheckIn,
      eyebrow: 'Daily check-in',
      title: next == null ? 'You’re all done today' : 'Four tasks, four minutes',
      body: next == null
          ? 'Come back tomorrow — consistency is what makes a baseline.'
          : '$done of ${plan.length} done. Up next: ${Games.of(next).title}.',
      cta: next == null ? null : (done == 0 ? 'Start' : 'Continue'),
      art: MeadowTrailArt(),
      textWidth: wide ? 0.58 : 0.64,
      onTap: next == null ? null : () => openGame(context, next),
      footer: Row(
        children: [
          for (final g in plan)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Container(
                width: 30,
                height: 30,
                decoration: ShapeDecoration(
                  shape: const CircleBorder(),
                  color: report.playedToday.contains(g) ? Colors.white : Colors.white.withValues(alpha: 0.2),
                ),
                child: Icon(
                  report.playedToday.contains(g) ? CupertinoIcons.checkmark_alt : Games.of(g).icon,
                  size: 15,
                  color: report.playedToday.contains(g) ? NTColors.bannerCheckIn.first : Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
    final sleep = NTBanner(
      gradient: NTColors.bannerNight,
      eyebrow: 'Sleep',
      title: report.sleepLoggedToday ? 'Sleep logged for today' : 'Log last night’s sleep',
      body: 'Sleep is the third signal. A 20-second log each morning completes the picture.',
      cta: report.sleepLoggedToday ? 'View sleep' : 'Log sleep',
      art: NightSkyArt(),
      minHeight: 170,
      textWidth: wide ? 0.78 : 0.64,
      onTap: () => ref.read(navIndexProvider.notifier).go(2),
    );
    final filter = NTSegmented<String>(
      segments: const {'all': 'All', 'movement': 'Movement', 'cognition': 'Cognition'},
      value: _filter?.name ?? 'all',
      onChanged: (v) => setState(() => _filter = v == 'all' ? null : Domain.values.byName(v)),
    );

    return NTPage(
      title: 'Play',
      subtitle: 'Six short tasks · about a minute each',
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(
            child: wide
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: checkIn),
                        const SizedBox(width: Space.xl),
                        Expanded(flex: 2, child: sleep),
                      ],
                    ),
                  )
                : checkIn,
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(Space.gutter, wide ? Space.huge : Space.xxl, Space.gutter, Space.lg),
          sliver: SliverToBoxAdapter(
            child: wide
                ? Row(
                    children: [
                      Expanded(
                        child: Text('All tasks', style: NTType.title2.copyWith(color: p.textPrimary)),
                      ),
                      SizedBox(width: 420, child: filter),
                    ],
                  )
                : filter,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: wide ? 3 : 2,
              mainAxisSpacing: wide ? Space.xl : Space.md + 2,
              crossAxisSpacing: wide ? Space.xl : Space.md + 2,
              childAspectRatio: wide ? 1.3 : 0.86,
            ),
            itemCount: games.length,
            itemBuilder: (context, i) => GameTile(
              game: games[i],
              aspectRatio: wide ? 1.3 : 0.86,
              done: report.playedToday.contains(games[i].id),
              onTap: () => openGame(context, games[i].id),
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SectionHeader('Calm corner', subtitle: 'Breathe or ground yourself with $companionName. Not measured — just for you.'),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: wide
              ? SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: Space.md,
                    crossAxisSpacing: Space.xl,
                    mainAxisExtent: 74,
                  ),
                  itemCount: CalmExercise.all.length,
                  itemBuilder: (context, i) => CalmRow(exercise: CalmExercise.all[i]),
                )
              : SliverList.separated(
                  itemCount: CalmExercise.all.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                  itemBuilder: (context, i) => CalmRow(exercise: CalmExercise.all[i]),
                ),
        ),
        if (!wide)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xxl, Space.gutter, 0),
            sliver: SliverToBoxAdapter(child: sleep),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter + Space.xs, Space.xl, Space.gutter, 0),
            child: Text(
              'Play in a quiet moment, seated, at a similar time each day. Consistent conditions make your baseline sharper.',
              style: NTType.footnote.copyWith(color: p.textTertiary),
            ),
          ),
        ),
      ],
    );
  }
}
