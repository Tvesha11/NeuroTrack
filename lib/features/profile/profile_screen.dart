import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/logo.dart';
import '../../core/widgets/page.dart';
import '../../data/models/game_session.dart';
import '../../data/models/sleep_entry.dart';
import '../../data/models/user_profile.dart';
import '../../data/services/auth_service.dart';
import '../../state/providers.dart';
import '../common/avatar.dart';
import '../insights/experiment_screen.dart';
import 'about_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _guard(BuildContext context, Future<void> Function() run, {String? done}) async {
    try {
      await run();
      if (done != null && context.mounted) showToast(context, done);
    } on AuthFailure catch (e) {
      if (context.mounted) showToast(context, e.message, icon: CupertinoIcons.exclamationmark_triangle_fill);
    } catch (_) {
      if (context.mounted) showToast(context, 'Something went wrong. Please try again.', icon: CupertinoIcons.exclamationmark_triangle_fill);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.nt;
    final profile = ref.watch(profileProvider).value;
    final user = ref.watch(currentUserProvider);
    final settings = ref.watch(settingsProvider);
    final report = ref.watch(reportProvider);
    final preview = ref.watch(appConfigProvider).preview;
    final sessions = ref.watch(sessionsProvider).value ?? const <GameSession>[];
    final nights = ref.watch(sleepProvider).value ?? const <SleepEntry>[];
    final auth = ref.read(authServiceProvider);
    final actions = ref.read(actionsProvider);

    Future<void> saveProfile(UserProfile Function(UserProfile) change) async {
      if (profile == null) return;
      await _guard(context, () => actions.saveProfile(change(profile)));
    }

    final wide = Layout.isWide(context);
    final inset = wide ? 0.0 : Space.gutter;

    final card = GlassSurface(
      radius: Radii.xl,
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        children: [
          Row(
            children: [
              Avatar(initials: profile?.initials ?? 'N', photoUrl: profile?.photoUrl ?? user?.photoUrl, size: 72),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile?.name.isNotEmpty == true ? profile!.name : 'NeuroTrack member',
                        style: NTType.title2.copyWith(color: p.textPrimary)),
                    Text(user?.email ?? '', style: NTType.footnote.copyWith(color: p.textSecondary)),
                    const SizedBox(height: Space.sm),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (user?.usesGoogle == true) const _Tag('Google'),
                        if (user?.usesPassword == true) const _Tag('Email'),
                        if (preview) const _Tag('Preview', color: NTColors.amber),
                        if (report.firstActivity != null) _Tag('Since ${Dates.monthYear(report.firstActivity!)}'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.xl),
          Row(
            children: [
              _Count(value: '${report.streak}', label: 'Day streak'),
              _Count(value: '${report.totalSessions}', label: 'Tasks'),
              _Count(value: '${report.activeDays}', label: 'Active days'),
              _Count(value: '${(report.progress * 100).round()}%', label: 'Baseline'),
            ],
          ),
        ],
      ),
    );

    final account = GroupedSection(
      header: 'Account',
      inset: inset,
      children: [
        GroupedTile(
          icon: CupertinoIcons.person_fill,
          title: 'Edit profile',
          subtitle: 'Age, hand, education, language',
          onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const EditProfileScreen())),
        ),
        if (user?.usesPassword == true) ...[
          GroupedTile(
            icon: CupertinoIcons.envelope_fill,
            gradient: NTColors.tileSky,
            title: 'Email',
            value: user!.emailVerified ? 'Verified' : 'Verify',
            onTap: user.emailVerified
                ? null
                : () => _guard(context, auth.sendEmailVerification, done: 'Verification email sent'),
          ),
          GroupedTile(
            icon: CupertinoIcons.lock_fill,
            gradient: NTColors.tileSlate,
            title: 'Change password',
            subtitle: 'We’ll email you a secure link',
            onTap: () => _guard(context, () => auth.sendPasswordReset(user.email ?? ''), done: 'Reset link sent to ${user.email}'),
          ),
        ],
      ],
    );

    final preferences = GroupedSection(
      header: 'Preferences',
      inset: inset,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.md),
          child: Column(
            children: [
              Row(
                children: [
                  const GradientIcon(CupertinoIcons.circle_lefthalf_fill, gradient: NTColors.tileSlate, size: 32),
                  const SizedBox(width: Space.lg),
                  Text('Appearance', style: NTType.body.copyWith(color: p.textPrimary, fontWeight: FontWeight.w500)),
                ],
              ),
              const SizedBox(height: Space.md),
              NTSegmented<ThemeMode>(
                segments: const {ThemeMode.system: 'Automatic', ThemeMode.light: 'Light', ThemeMode.dark: 'Dark'},
                value: settings.themeMode,
                onChanged: ref.read(settingsProvider.notifier).setThemeMode,
              ),
            ],
          ),
        ),
        GroupedTile(
          icon: CupertinoIcons.waveform,
          gradient: NTColors.tileBlush,
          title: 'Haptics',
          subtitle: wide ? 'On phones, a light tap confirms each touch' : null,
          trailing: CupertinoSwitch(
            value: settings.haptics,
            activeTrackColor: NTColors.violet,
            onChanged: ref.read(settingsProvider.notifier).setHaptics,
          ),
        ),
        GroupedTile(
          icon: CupertinoIcons.textformat,
          gradient: NTColors.tileWarm,
          title: 'Colour-word language',
          value: ProfileOptions.stroopLanguages[profile?.stroopLanguage ?? 'en'],
          onTap: () => _pickLanguage(context, profile?.stroopLanguage ?? 'en', (code) => saveProfile((pr) => pr.copyWith(stroopLanguage: code))),
        ),
      ],
    );

    final research = GroupedSection(
      header: 'Research',
      footer: 'Sharing is optional and can be changed at any time.',
      inset: inset,
      children: [
        GroupedTile(
          icon: CupertinoIcons.person_2_fill,
          gradient: NTColors.tileMint,
          title: 'Share with the study',
          subtitle: 'De-identified data only',
          trailing: CupertinoSwitch(
            value: profile?.consentResearch ?? false,
            activeTrackColor: NTColors.violet,
            onChanged: (v) => saveProfile((pr) => pr.copyWith(consentResearch: v)),
          ),
        ),
        GroupedTile(
          icon: CupertinoIcons.lab_flask_solid,
          gradient: NTColors.tileIris,
          title: 'The science behind NeuroTrack',
          onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const AboutScreen())),
        ),
        GroupedTile(
          icon: CupertinoIcons.chart_bar_square_fill,
          gradient: NTColors.tileSky,
          title: 'The experiment',
          subtitle: 'Combined vs. single signals',
          onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const ExperimentScreen())),
        ),
      ],
    );

    final data = GroupedSection(
      header: 'Your data',
      inset: inset,
      children: [
        GroupedTile(
          icon: CupertinoIcons.doc_on_clipboard_fill,
          gradient: NTColors.tileIris,
          title: 'Copy my data as CSV',
          subtitle: '${sessions.length} tasks · ${nights.length} nights',
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: _csv(sessions, nights)));
            if (context.mounted) showToast(context, 'Copied — paste into a spreadsheet');
          },
        ),
        GroupedTile(
          icon: CupertinoIcons.trash_fill,
          title: 'Delete all my data',
          destructive: true,
          onTap: () async {
            final ok = await confirmDialog(
              context,
              title: 'Delete all data?',
              message: 'Every task, sleep night and your profile will be permanently removed. Your account stays.',
              confirmLabel: 'Delete everything',
              destructive: true,
            );
            if (ok && context.mounted) await _guard(context, actions.deleteAllData, done: 'All data deleted');
          },
        ),
        GroupedTile(
          icon: CupertinoIcons.person_badge_minus_fill,
          title: 'Delete account',
          destructive: true,
          onTap: () async {
            // Check first: deleting data and then failing to delete the
            // account would leave the person in a confusing half state.
            if (!auth.canDeleteAccount) {
              final signOut = await confirmDialog(
                context,
                title: 'Sign in again first',
                message: 'For your security, an account can only be deleted shortly after signing in. '
                    'Sign out, sign back in, then delete your account.',
                confirmLabel: 'Sign out',
              );
              if (signOut) await auth.signOut();
              return;
            }
            if (!context.mounted) return;
            final ok = await confirmDialog(
              context,
              title: 'Delete your account?',
              message: 'Your data and sign-in are permanently removed. This can’t be undone.',
              confirmLabel: 'Delete account',
              destructive: true,
            );
            if (!ok || !context.mounted) return;
            await _guard(context, () async {
              await actions.deleteAllData();
              await auth.deleteAccount();
            });
          },
        ),
      ],
    );

    final signOut = NTButton.glass(
      label: 'Sign out',
      icon: CupertinoIcons.square_arrow_right,
      onPressed: () async {
        final ok = await confirmDialog(context, title: 'Sign out?', message: 'Your data stays safe in your account.', confirmLabel: 'Sign out');
        if (ok) await auth.signOut();
      },
    );

    final about = Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        const NeuroLockup(markSize: 30),
        const SizedBox(height: Space.sm),
        Text('Version 1.0.0', style: NTType.caption.copyWith(color: p.textTertiary)),
        const SizedBox(height: Space.sm),
        Text(
          'A research screening tool. NeuroTrack does not diagnose, treat or predict any disease.',
          textAlign: wide ? TextAlign.start : TextAlign.center,
          style: NTType.footnote.copyWith(color: p.textTertiary),
        ),
      ],
    );

    if (wide) {
      return NTPage(
        title: 'Profile',
        subtitle: 'Your account, preferences and research data',
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xxl, Space.lg, Space.sm),
                          child: Text('YOU', style: NTType.overline.copyWith(color: p.textSecondary)),
                        ),
                        card,
                        const SizedBox(height: Space.xl),
                        signOut,
                        const SizedBox(height: Space.xxxl),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: Space.sm), child: about),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xxl),
                  Expanded(
                    flex: 6,
                    child: Column(children: [account, preferences, research, data]),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return NTPage(
      title: 'Profile',
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverToBoxAdapter(child: card),
        ),
        SliverToBoxAdapter(child: account),
        SliverToBoxAdapter(child: preferences),
        SliverToBoxAdapter(child: research),
        SliverToBoxAdapter(child: data),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xxl, Space.gutter, 0),
          sliver: SliverToBoxAdapter(child: signOut),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xxxl, Space.gutter, 0),
            child: about,
          ),
        ),
      ],
    );
  }

  Future<void> _pickLanguage(BuildContext context, String current, ValueChanged<String> onPick) {
    return showGlassSheet(
      context,
      builder: (ctx) {
        final p = ctx.nt;
        return Padding(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.lg, Space.gutter, Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Colour-word language', style: NTType.title2.copyWith(color: p.textPrimary)),
              const SizedBox(height: Space.xs),
              Text('Choose the language you read most comfortably.', style: NTType.footnote.copyWith(color: p.textSecondary)),
              const SizedBox(height: Space.lg),
              ChoiceChips<String>(
                options: ProfileOptions.stroopLanguages.keys.toList(),
                labelOf: (k) => ProfileOptions.stroopLanguages[k]!,
                selected: current,
                onSelected: (k) {
                  onPick(k);
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  static String _csv(List<GameSession> sessions, List<SleepEntry> nights) {
    final b = StringBuffer('kind,id,task_or_source,started_or_bedtime,ended_or_wake,feature,value\n');
    for (final s in sessions) {
      for (final e in s.features.entries) {
        b.writeln('task,${s.id},${s.game.name},${s.startedAt.toIso8601String()},,${e.key},${e.value.toStringAsFixed(3)}');
      }
    }
    for (final n in nights) {
      for (final (k, v) in [
        ('hours', n.hours.toStringAsFixed(2)),
        ('awakenings', '${n.awakenings}'),
        ('restlessness', '${n.restlessness}'),
        ('quality', '${n.quality}'),
        if (n.movementIndex != null) ('movement_index', n.movementIndex!.toStringAsFixed(1)),
      ]) {
        b.writeln('sleep,${n.id},${n.source.name},${n.bedtime.toIso8601String()},${n.wakeTime.toIso8601String()},$k,$v');
      }
    }
    return b.toString();
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final c = color ?? p.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: c.withValues(alpha: 0.16)),
      child: Text(text, style: NTType.caption.copyWith(color: p.ink(c), fontWeight: FontWeight.w600)),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: NTType.metricSmall.copyWith(color: p.textPrimary, fontSize: 22)),
          const SizedBox(height: 2),
          Text(label, style: NTType.caption.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }
}
