import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/art/banner_art.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/sleep_entry.dart';

/// Phone-on-mattress actigraphy. While NeuroTrack stays open overnight it
/// scores each minute as still or moving from the accelerometer, then
/// pre-fills the morning sleep log (movement, awakenings, times). Pops with
/// the recorded [SleepEntry] for the caller to confirm.
///
/// Experimental: thresholds are not clinically validated, and the app must
/// stay in the foreground (phones pause sensors for background apps).
class BedsideModeScreen extends ConsumerStatefulWidget {
  const BedsideModeScreen({super.key});

  @override
  ConsumerState<BedsideModeScreen> createState() => _BedsideModeScreenState();
}

class _BedsideModeScreenState extends ConsumerState<BedsideModeScreen> {
  static const _movementThreshold = 0.06; // m/s² deviation from gravity
  static const _activeSamplesPerMinute = 3;

  StreamSubscription<AccelerometerEvent>? _sub;
  late final AppLifecycleListener _lifecycle;
  Timer? _clock;
  bool? _sensor;
  DateTime? _start;
  double _gravity = 9.81;
  int _minuteIndex = -1;
  int _minuteHits = 0;
  final _minutes = <bool>[]; // true = movement in that minute
  int _interruptions = 0;
  bool _dim = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () {
      if (_start != null) _interruptions++;
    });
    try {
      final probe = accelerometerEventStream(samplingPeriod: SensorInterval.normalInterval).listen((_) {
        if (mounted && _sensor == null) setState(() => _sensor = true);
      }, onError: (_) {
        if (mounted) setState(() => _sensor = false);
      });
      Timer(const Duration(milliseconds: 900), () {
        probe.cancel();
        if (mounted && _sensor == null) setState(() => _sensor = false);
      });
    } catch (_) {
      _sensor = false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _clock?.cancel();
    _lifecycle.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _begin() {
    _start = DateTime.now();
    WakelockPlus.enable();
    _sub = accelerometerEventStream(samplingPeriod: SensorInterval.normalInterval).listen(_onSample);
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
    setState(() => _dim = true);
  }

  void _onSample(AccelerometerEvent e) {
    final m = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    _gravity += (m - _gravity) * 0.02;
    final minute = DateTime.now().difference(_start!).inMinutes;
    if (minute != _minuteIndex) {
      if (_minuteIndex >= 0) _minutes.add(_minuteHits >= _activeSamplesPerMinute);
      // Fill any gap (e.g. the app was paused) as still minutes.
      while (_minutes.length < minute) {
        _minutes.add(false);
      }
      _minuteIndex = minute;
      _minuteHits = 0;
    }
    if ((m - _gravity).abs() > _movementThreshold) _minuteHits++;
  }

  Future<void> _stop() async {
    final ok = await confirmDialog(context, title: 'End the night?', message: 'Bedside Mode will stop and fill in your sleep log.', confirmLabel: 'Good morning');
    if (!ok || !mounted) return;
    _sub?.cancel();
    _clock?.cancel();
    await WakelockPlus.disable();
    final end = DateTime.now();
    final start = _start!;
    // Ignore the first 15 minutes (settling in) when scoring the night.
    final scored = _minutes.length > 15 ? _minutes.sublist(15) : _minutes;
    final activePct = scored.isEmpty ? 0.0 : scored.where((m) => m).length / scored.length * 100;
    var awakenings = 0;
    var run = 0;
    for (final active in scored) {
      run = active ? run + 1 : 0;
      if (run == 3) awakenings++; // three or more consecutive moving minutes
    }
    final restless = activePct < 5 ? 1 : activePct < 10 ? 2 : activePct < 18 ? 3 : activePct < 28 ? 4 : 5;
    final entry = SleepEntry(
      bedtime: start,
      wakeTime: end,
      awakenings: awakenings,
      restlessness: restless,
      quality: 3,
      source: SleepSource.bedside,
      movementIndex: activePct,
    );
    if (!mounted) return;
    if (end.difference(start).inMinutes < 60) {
      showToast(context, 'That session was under an hour, so it wasn’t saved.', icon: CupertinoIcons.info_circle_fill);
      Navigator.of(context).pop();
      return;
    }
    // The Sleep tab opens the pre-filled log once this screen has closed.
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildNeuroTheme(NTPalette.dark),
      child: Builder(builder: (context) => _start == null ? _setup(context) : _night(context)),
    );
  }

  Widget _setup(BuildContext context) {
    final p = context.nt;
    final safe = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: p.bgDeep,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: NightSkyArt(moon: const Offset(0.8, 0.11), moonScale: 0.55, hills: false))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassIconButton(icon: CupertinoIcons.chevron_back, semanticLabel: 'Back', onPressed: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  Text('BEDSIDE MODE · EXPERIMENTAL', style: NTType.overline.copyWith(color: NTColors.lavender)),
                  const SizedBox(height: Space.sm),
                  Text('Let your phone feel the night', style: NTType.largeTitle.copyWith(color: p.textPrimary)),
                  const SizedBox(height: Space.md),
                  Text(
                    'Your phone’s motion sensor notices when the mattress moves. In the morning NeuroTrack '
                    'turns that into night movement and awakenings for your sleep log.',
                    style: NTType.body.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: Space.xl),
                  GlassCard(
                    child: Column(
                      children: [
                        for (final (icon, text) in const [
                          (CupertinoIcons.bed_double_fill, 'Place the phone face-down on the mattress, near your pillow.'),
                          (CupertinoIcons.bolt_fill, 'Keep it plugged in — the screen stays on, very dim.'),
                          (CupertinoIcons.device_phone_portrait, 'Leave NeuroTrack open. Phones pause sensors for background apps.'),
                          (CupertinoIcons.sunrise_fill, 'In the morning tap “Good morning” and check the log.'),
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(icon, size: 18, color: NTColors.lavender),
                                const SizedBox(width: Space.md),
                                Expanded(child: Text(text, style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w400))),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (_sensor == false)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.md),
                      child: Text('No motion sensor found on this device, so Bedside Mode isn’t available here.',
                          style: NTType.footnote.copyWith(color: NTColors.coral)),
                    ),
                  NTButton(
                    label: 'Start the night',
                    icon: CupertinoIcons.moon_zzz_fill,
                    gradient: NTColors.brandButton,
                    onPressed: _sensor == true ? _begin : null,
                  ),
                  SizedBox(height: safe.bottom > 0 ? 0 : Space.lg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _night(BuildContext context) {
    final now = DateTime.now();
    final elapsed = now.difference(_start!);
    final faint = Colors.white.withValues(alpha: _dim ? 0.32 : 0.8);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _dim = !_dim),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),
                Text(
                  Dates.time(now),
                  style: NTType.display.copyWith(fontSize: 72, fontWeight: FontWeight.w300, color: faint, fontFeatures: NTType.tabular),
                ),
                const SizedBox(height: Space.sm),
                Text('Tracking · ${Dates.duration(elapsed)}', style: NTType.callout.copyWith(color: faint)),
                if (_interruptions > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text('NeuroTrack was closed $_interruptions× — those minutes count as still.',
                        textAlign: TextAlign.center, style: NTType.footnote.copyWith(color: faint)),
                  ),
                const Spacer(flex: 3),
                AnimatedOpacity(
                  opacity: _dim ? 0.35 : 1,
                  duration: Motion.normal,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.huge),
                    child: GlassSurface(
                      radius: Radii.pill,
                      child: NTButton.plain(label: 'Good morning', expand: true, icon: CupertinoIcons.sun_max_fill, onPressed: _stop),
                    ),
                  ),
                ),
                const SizedBox(height: Space.xl),
                Text('Tap anywhere to ${_dim ? 'brighten' : 'dim'}', style: NTType.caption.copyWith(color: Colors.white.withValues(alpha: 0.25))),
                const SizedBox(height: Space.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
