import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page.dart';
import '../../data/models/user_profile.dart';
import '../../state/providers.dart';
import '../common/profile_form.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final ProfileDraft _draft;
  late final UserProfile _original;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _original = ref.read(profileProvider).value ?? UserProfile(uid: user?.uid ?? '', name: user?.displayName ?? '');
    _draft = ProfileDraft(_original)..addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _draft
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final updated = _draft.applyTo(_original);
      await ref.read(actionsProvider).saveProfile(updated);
      if (updated.name != _original.name) await ref.read(authServiceProvider).updateDisplayName(updated.name);
      if (mounted) {
        Navigator.of(context).pop();
        showToast(context, 'Profile updated');
      }
    } catch (_) {
      if (mounted) showToast(context, 'Couldn’t save. Check your connection.', icon: CupertinoIcons.exclamationmark_triangle_fill);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      maxContentWidth: Layout.maxReading,
      title: 'Edit profile',
      subtitle: 'Changes apply to future comparisons.',
      scheme: AuroraScheme.profile,
      bottomBar: NTButton(label: 'Save changes', loading: _saving, onPressed: _draft.aboutValid ? _save : null),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          sliver: SliverList.list(
            children: [
              AboutYouFields(draft: _draft),
              BackgroundFields(draft: _draft),
            ],
          ),
        ),
      ],
    );
  }
}
