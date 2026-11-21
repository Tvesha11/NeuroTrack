import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/aurora.dart';
import '../../core/widgets/logo.dart';
import '../../state/providers.dart';

/// Opening page: the meadow rises, Jugnu's trail draws itself and the
/// firefly lights up over a living aurora, then the wordmark and promise
/// fade up. Light, to continue the native splash.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _text = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fast = context.reduceMotion;
      _timers.add(Timer(Duration(milliseconds: fast ? 0 : 1050), () {
        if (mounted) setState(() => _text = true);
      }));
      _timers.add(Timer(Duration(milliseconds: fast ? 900 : 2900), () {
        if (mounted) ref.read(splashDoneProvider.notifier).finish();
      }));
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(appConfigProvider).preview;
    return Theme(
      data: buildNeuroTheme(NTPalette.light),
      child: Builder(builder: (context) {
        final p = context.nt;
        return Scaffold(
          backgroundColor: p.bgDeep,
          body: Stack(
            children: [
              const Positioned.fill(child: AuroraBackground(animate: true)),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AnimatedNeuroMark(size: 136),
                    const SizedBox(height: Space.xxxl),
                    AnimatedSlide(
                      offset: _text ? Offset.zero : const Offset(0, 0.4),
                      duration: Motion.slower,
                      curve: Motion.emphasized,
                      child: AnimatedOpacity(
                        opacity: _text ? 1 : 0,
                        duration: Motion.slower,
                        child: Column(
                          children: [
                            const NeuroWordmark(size: 40),
                            const SizedBox(height: Space.md),
                            Text(
                              'Learns your normal. Notices change.',
                              style: NTType.callout.copyWith(color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.paddingOf(context).bottom + Space.xxl,
                child: AnimatedOpacity(
                  opacity: _text ? 1 : 0,
                  duration: Motion.slower,
                  child: Text(
                    preview ? 'Preview mode · on-device demo data' : 'A research screening tool · never a diagnosis',
                    textAlign: TextAlign.center,
                    style: NTType.caption.copyWith(color: p.textTertiary),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
