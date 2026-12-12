import 'package:flutter/cupertino.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets/text_field.dart';
import '../../data/models/user_profile.dart';
import 'site_links.dart';

/// Editable profile fields shared by first-run setup and Edit Profile.
class ProfileDraft extends ChangeNotifier {
  ProfileDraft(UserProfile p)
      : name = TextEditingController(text: p.name),
        region = TextEditingController(text: p.region ?? ''),
        ageRange = p.ageRange,
        sex = p.sex,
        handedness = p.handedness,
        education = p.education,
        stroopLanguage = p.stroopLanguage,
        consentScreening = p.consentScreening,
        consentResearch = p.consentResearch;

  final TextEditingController name;
  final TextEditingController region;
  String? ageRange;
  String? sex;
  String? handedness;
  String? education;
  String stroopLanguage;
  bool consentScreening;
  bool consentResearch;

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }

  bool get aboutValid => name.text.trim().length >= 2 && ageRange != null && handedness != null;

  UserProfile applyTo(UserProfile p) => p.copyWith(
        name: name.text.trim(),
        region: region.text.trim(),
        ageRange: ageRange,
        sex: sex,
        handedness: handedness,
        education: education,
        stroopLanguage: stroopLanguage,
        consentScreening: consentScreening,
        consentResearch: consentResearch,
      );

  @override
  void dispose() {
    name.dispose();
    region.dispose();
    super.dispose();
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.hint});

  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Padding(
      padding: const EdgeInsets.only(left: Space.xs, bottom: Space.sm, top: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: NTType.subhead.copyWith(color: p.textSecondary)),
          if (hint != null) Text(hint!, style: NTType.footnote.copyWith(color: p.textTertiary)),
        ],
      ),
    );
  }
}

class AboutYouFields extends StatelessWidget {
  const AboutYouFields({super.key, required this.draft});

  final ProfileDraft draft;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NTTextField(
            controller: draft.name,
            label: 'Name',
            hint: 'What should we call you?',
            icon: CupertinoIcons.person,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => draft.set(() {}),
          ),
          const FieldLabel('Age range', hint: 'Baselines are personal, but age helps compare groups in the study.'),
          ChoiceChips<String>(
            options: ProfileOptions.ageRanges,
            selected: draft.ageRange,
            onSelected: (v) => draft.set(() => draft.ageRange = v),
          ),
          const FieldLabel('Dominant hand', hint: 'Used to read left–right symmetry correctly.'),
          ChoiceChips<String>(
            options: ProfileOptions.handedness,
            selected: draft.handedness,
            onSelected: (v) => draft.set(() => draft.handedness = v),
            accent: NTColors.movement,
          ),
          const FieldLabel('Sex (optional)'),
          ChoiceChips<String>(
            options: ProfileOptions.sexes,
            selected: draft.sex,
            onSelected: (v) => draft.set(() => draft.sex = v),
          ),
        ],
      ),
    );
  }
}

class BackgroundFields extends StatelessWidget {
  const BackgroundFields({super.key, required this.draft});

  final ProfileDraft draft;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Education', hint: 'As in LASI — schooling shapes how people do on thinking tasks.'),
          ChoiceChips<String>(
            options: ProfileOptions.education,
            selected: draft.education,
            onSelected: (v) => draft.set(() => draft.education = v),
            accent: NTColors.cognition,
          ),
          const FieldLabel('Language for Colour Clash', hint: 'The colour-word test works best in the language you read most.'),
          ChoiceChips<String>(
            options: ProfileOptions.stroopLanguages.keys.toList(),
            labelOf: (k) => ProfileOptions.stroopLanguages[k]!,
            selected: draft.stroopLanguage,
            onSelected: (v) => draft.set(() => draft.stroopLanguage = v),
            accent: NTColors.tileWarm,
          ),
          const SizedBox(height: Space.xl),
          NTTextField(
            controller: draft.region,
            label: 'City or state (optional)',
            hint: 'e.g. Bengaluru, Karnataka',
            icon: CupertinoIcons.location,
            textCapitalization: TextCapitalization.words,
          ),
        ],
      ),
    );
  }
}

class ConsentFields extends StatelessWidget {
  const ConsentFields({super.key, required this.draft});

  final ProfileDraft draft;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ConsentCard(
            required: true,
            value: draft.consentScreening,
            onChanged: (v) => draft.set(() => draft.consentScreening = v),
            title: 'I understand this is not a diagnosis',
            body: 'NeuroTrack is a research screening tool. It does not diagnose, treat or predict any disease '
                'and is not a substitute for a doctor. A “worth monitoring” note means my results changed — '
                'nothing more.',
          ),
          const SizedBox(height: Space.md),
          _ConsentCard(
            value: draft.consentResearch,
            onChanged: (v) => draft.set(() => draft.consentResearch = v),
            title: 'Share de-identified data with the study',
            body: 'Help test whether combining sleep, movement and cognition detects change better than any one '
                'alone. You can turn this off any time in Profile.',
          ),
          const SizedBox(height: Space.xl),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('What NeuroTrack stores', style: NTType.headline.copyWith(color: p.textPrimary)),
                const SizedBox(height: Space.md),
                for (final (icon, text) in const [
                  (CupertinoIcons.timer, 'Task timings and scores — never what you type elsewhere'),
                  (CupertinoIcons.moon_fill, 'Your sleep log and optional bedside motion summary'),
                  (CupertinoIcons.cloud_sun_fill, 'Your daily check-ins, tags and notes'),
                  (CupertinoIcons.person_fill, 'The profile details on these screens'),
                  (CupertinoIcons.lock_shield_fill, 'All in your own account, readable only by you'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 16, color: p.accent),
                        const SizedBox(width: Space.md),
                        Expanded(child: Text(text, style: NTType.subhead.copyWith(color: p.textSecondary, fontWeight: FontWeight.w400))),
                      ],
                    ),
                  ),
                const SizedBox(height: Space.xs),
                SiteLinkNote(link: 'Read the full privacy policy', uri: SiteLinks.privacyPolicy),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.value, required this.onChanged, required this.title, required this.body, this.required = false});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String title;
  final String body;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Semantics(
      toggled: value,
      label: title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: GlassSurface(
          radius: Radii.md,
          tint: value ? NTColors.meadow : null,
          tintStrength: 0.12,
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(title, style: NTType.headline.copyWith(color: p.textPrimary))),
                        if (required) ...[
                          const SizedBox(width: Space.sm),
                          Text('Required', style: NTType.caption.copyWith(color: p.accent)),
                        ],
                      ],
                    ),
                    const SizedBox(height: Space.xs),
                    Text(body, style: NTType.footnote.copyWith(color: p.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: Space.md),
              CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: NTColors.meadow),
            ],
          ),
        ),
      ),
    );
  }
}
