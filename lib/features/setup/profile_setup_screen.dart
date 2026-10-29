import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/edge_blur.dart';
import '../../data/models/user_profile.dart';
import '../../state/providers.dart';
import '../common/profile_form.dart';

/// First-run profile and consent, in three short steps.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  late final ProfileDraft _draft;
  int _step = 0;
  bool _saving = false;

  static const _titles = ['About you', 'Your context', 'Consent'];
  static const _subtitles = [
    'A few basics so your baseline is read correctly.',
    'Helps keep the tasks fair for Indian populations.',
    'Plain language — what NeuroTrack is, and isn’t.',
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    final existing = ref.read(profileProvider).value;
    _draft = ProfileDraft(existing ??
        UserProfile(uid: user?.uid ?? '', name: user?.displayName ?? '', email: user?.email, photoUrl: user?.photoUrl));
    _draft.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _draft.removeListener(_changed);
    _draft.dispose();
    super.dispose();
  }

  bool get _canContinue => switch (_step) {
        0 => _draft.aboutValid,
        1 => true,
        _ => _draft.consentScreening,
      };

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    setState(() => _saving = true);
    try {
      final user = ref.read(currentUserProvider)!;
      final base = ref.read(profileProvider).value ??
          UserProfile(uid: user.uid, name: '', email: user.email, photoUrl: user.photoUrl);
      final profile = _draft.applyTo(base).copyWith(complete: true, consentAt: DateTime.now());
      await ref.read(actionsProvider).saveProfile(profile);
      if (profile.name != user.displayName) {
        await ref.read(authServiceProvider).updateDisplayName(profile.name);
      }
    } catch (e) {
      if (mounted) showToast(context, 'Couldn’t save your profile. Check your connection.', icon: CupertinoIcons.exclamationmark_triangle_fill);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    final safe = MediaQuery.paddingOf(context);
    // Right after email sign-up the display name may still be saving.
    ref.listen(currentUserProvider, (_, user) {
      final name = user?.displayName;
      if (name != null && name.isNotEmpty && _draft.name.text.trim().isEmpty) {
        _draft.set(() => _draft.name.text = name);
      }
    });
    // Centred, form-width column on tablets and desktops.
    final side = math.max(Space.gutter, (MediaQuery.sizeOf(context).width - 680) / 2);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(scheme: AuroraScheme.profile)),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(side, Space.md, side, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: Motion.normal,
                            height: 5,
                            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              gradient: i <= _step
                                  ? const LinearGradient(colors: NTColors.brandButton)
                                  : solidGradient(p.textPrimary.withValues(alpha: 0.1)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: Motion.normal,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a), child: child),
                    ),
                    child: SingleChildScrollView(
                      key: ValueKey(_step),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(side, Space.xxl, side, safe.bottom + 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('STEP ${_step + 1} OF 3', style: NTType.overline.copyWith(color: p.accent)),
                          const SizedBox(height: Space.xs),
                          Semantics(header: true, child: Text(_titles[_step], style: NTType.largeTitle.copyWith(color: p.textPrimary))),
                          const SizedBox(height: Space.xs),
                          Text(_subtitles[_step], style: NTType.body.copyWith(color: p.textSecondary)),
                          const SizedBox(height: Space.xl),
                          switch (_step) {
                            0 => AboutYouFields(draft: _draft),
                            1 => BackgroundFields(draft: _draft),
                            _ => ConsentFields(draft: _draft),
                          },
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: EdgeBlur.bottom(height: safe.bottom + 110, fade: 0.75)),
          Positioned(
            left: side,
            right: side,
            bottom: safe.bottom + Space.lg,
            child: Row(
              children: [
                if (_step > 0) ...[
                  SizedBox(
                    width: 120,
                    child: NTButton.glass(label: 'Back', onPressed: () => setState(() => _step--)),
                  ),
                  const SizedBox(width: Space.md),
                ],
                Expanded(
                  child: NTButton(
                    label: _step < 2 ? 'Continue' : 'Start learning my normal',
                    loading: _saving,
                    onPressed: _canContinue ? _next : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
