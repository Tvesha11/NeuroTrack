import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/capsule_nav_bar.dart';
import '../../core/widgets/edge_blur.dart';
import '../../state/providers.dart';
import '../home/home_screen.dart';
import '../insights/insights_screen.dart';
import '../play/play_screen.dart';
import '../profile/profile_screen.dart';
import '../sleep/sleep_screen.dart';
import 'web_chrome.dart';

const _schemes = [AuroraScheme.home, AuroraScheme.play, AuroraScheme.sleep, AuroraScheme.insights, AuroraScheme.profile];

/// Tab host: per-tab aurora and cross-fading pages that keep their state.
/// Phones get a frosted bottom edge and the floating liquid-glass capsule;
/// wide screens get the website's frosted top bar instead.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Recompute "today" when the app returns from the background.
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(reportProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(navIndexProvider);
    final wide = Layout.isWide(context);
    final gap = Chrome.navBarGap(context);
    const pages = [HomeScreen(), PlayScreen(), SleepScreen(), InsightsScreen(), ProfileScreen()];
    return Scaffold(
      backgroundColor: context.nt.bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 650),
              child: AuroraBackground(key: ValueKey(index), scheme: _schemes[index]),
            ),
          ),
          for (var i = 0; i < pages.length; i++)
            Positioned.fill(
              child: _TabLayer(active: i == index, child: pages[i]),
            ),
          if (wide)
            const Positioned(top: 0, left: 0, right: 0, child: WebTopBar())
          else ...[
            Positioned(left: 0, right: 0, bottom: 0, child: EdgeBlur.bottom(height: gap + Chrome.navBarHeight * 0.6, fade: 0.35)),
            Positioned(
              left: Space.lg,
              right: Space.lg,
              bottom: gap,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: CapsuleNavBar(
                    destinations: appDestinations,
                    index: index,
                    onSelect: (i) => ref.read(navIndexProvider.notifier).go(i),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Keeps every tab alive (scroll position, state) while only the active one
/// is visible, interactive, animating and exposed to screen readers.
class _TabLayer extends StatelessWidget {
  const _TabLayer({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // TickerMode sits inside the fade so the outgoing tab can still animate out.
    return IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: AnimatedOpacity(
          opacity: active ? 1 : 0,
          duration: Motion.fast,
          curve: Curves.easeOut,
          child: AnimatedSlide(
            offset: active ? Offset.zero : const Offset(0, 0.012),
            duration: Motion.normal,
            curve: Motion.emphasized,
            child: TickerMode(enabled: active, child: child),
          ),
        ),
      ),
    );
  }
}
