import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/theme/palette.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/game_info.dart';
import 'game_kit.dart';

/// Steer a ball along a winding path by tilting the phone. The path is the
/// same every session, so results are comparable over time.
class PathTiltGame extends ConsumerStatefulWidget {
  const PathTiltGame({super.key});

  @override
  ConsumerState<PathTiltGame> createState() => _PathTiltGameState();
}

enum _Phase { ready, countdown, playing }

class _PathTiltGameState extends ConsumerState<PathTiltGame> with SingleTickerProviderStateMixin {
  static const _duration = 40.0;
  static const _speed = 150.0; // world px per second
  static const _halfWidth = 0.2; // half path width, in normalised x
  static const _ballY = 0.72; // ball position, fraction of height

  final _game = Games.pathTilt;
  // Created in initState: a lazily created ticker would first be touched in
  // dispose() when the task is quit before it starts.
  late final Ticker _ticker;
  late final DateTime _startedAt = DateTime.now();
  StreamSubscription<AccelerometerEvent>? _sub;
  Timer? _probe;

  _Phase _phase = _Phase.ready;
  bool? _sensor; // null while probing
  double _ax = 0;
  double _ax0 = 0;
  double _targetX = 0;
  double _ballX = 0;
  double _elapsed = 0;
  Duration _last = Duration.zero;

  int _frames = 0;
  int _inside = 0;
  final _errLeft = <double>[];
  final _errRight = <double>[];
  final _trail = <(double, double)>[]; // (x, worldY)
  double _gravity = 9.81;
  final _residuals = <double>[];

  static double pathX(double y) => 0.58 * math.sin(y / 230) * (0.55 + 0.45 * math.sin(y / 870 + 1.2));

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    try {
      _sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(_onAccel, onError: (_) => _fallback());
    } catch (_) {
      _fallback();
    }
    _probe = Timer(const Duration(milliseconds: 800), () {
      if (_sensor == null) _fallback();
    });
  }

  void _onAccel(AccelerometerEvent e) {
    if (_sensor == null && mounted) setState(() => _sensor = true);
    _ax = _ax * 0.55 + e.x * 0.45;
    if (_phase == _Phase.playing && _elapsed > 1) {
      final m = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      _gravity += (m - _gravity) * 0.15; // ~1 Hz high-pass
      _residuals.add(m - _gravity);
    }
  }

  void _fallback() {
    if (_sensor == true || !mounted) return;
    _sub?.cancel();
    setState(() => _sensor = false);
  }

  @override
  void dispose() {
    _probe?.cancel();
    _sub?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  void _begin() {
    _ax0 = _ax; // calibrate "neutral" to however the phone is being held
    setState(() => _phase = _Phase.playing);
    _ticker.start();
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 0.0 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0 || dt > 0.1) return;
    _elapsed += dt;
    if (_sensor == true) _targetX = (-(_ax - _ax0) / 4.2).clamp(-1.0, 1.0);
    _ballX += (_targetX - _ballX) * math.min(1.0, dt * 9);

    final y = _elapsed * _speed;
    final center = pathX(y);
    final slope = pathX(y + 1) - center;
    final err = (_ballX - center).abs() / _halfWidth;
    _frames++;
    if (err <= 1) _inside++;
    if (slope < -0.0004) {
      _errLeft.add(err);
    } else if (slope > 0.0004) {
      _errRight.add(err);
    }
    _trail.add((_ballX, y));
    if (_trail.length > 40) _trail.removeAt(0);

    if (_elapsed >= _duration) {
      _finish();
      return;
    }
    setState(() {});
  }

  void _finish() {
    _ticker.stop();
    _sub?.cancel();
    final eL = Stats.mean(_errLeft);
    final eR = Stats.mean(_errRight);
    final features = <String, double>{
      'tilt_accuracy': _frames == 0 ? 0 : _inside / _frames * 100,
      'tilt_symmetry': (eL.isNaN || eR.isNaN || eL + eR == 0) ? double.nan : (eL - eR).abs() / ((eL + eR) / 2) * 100,
    };
    if (_sensor == true && _residuals.length > 50) {
      final rms = math.sqrt(Stats.mean(_residuals.map((r) => r * r)));
      features['tilt_tremor'] = rms / 9.81 * 1000;
    }
    finishGame(
      context,
      ref,
      game: _game,
      startedAt: _startedAt,
      features: features,
      meta: {'input': _sensor == true ? 'tilt' : 'touch', 'frames': _frames, 'errLeft': eL, 'errRight': eR},
    );
  }

  @override
  Widget build(BuildContext context) {
    final steering = _sensor == false ? 'Drag to steer' : 'Tilt to steer';
    return GameFrame(
      game: _game,
      instruction: steering,
      status: _phase == _Phase.playing ? '${(_duration - _elapsed).ceil()}s' : null,
      progress: _phase == _Phase.playing ? _elapsed / _duration : 0,
      child: switch (_phase) {
        _Phase.ready => _sensor == null
            ? const Center(child: CupertinoActivityIndicator())
            : ReadyCard(
                game: _game,
                icon: _sensor! ? CupertinoIcons.device_phone_portrait : CupertinoIcons.hand_draw_fill,
                title: _sensor! ? 'Hold your phone in front of you' : 'Steer with your finger',
                body: _sensor!
                    ? 'Hold it comfortably with both hands. Tilt gently left and right to keep the ball inside the path.'
                    : 'No motion sensor here, so drag left and right to keep the ball inside the path.',
                onStart: () => setState(() => _phase = _Phase.countdown),
              ),
        _Phase.countdown => Countdown(label: steering, onDone: _begin),
        _Phase.playing => LayoutBuilder(
            builder: (context, c) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: _sensor == false ? (d) => _targetX = (d.localPosition.dx / c.maxWidth * 2 - 1).clamp(-1.0, 1.0) : null,
              onPanUpdate: _sensor == false ? (d) => _targetX = (d.localPosition.dx / c.maxWidth * 2 - 1).clamp(-1.0, 1.0) : null,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrackPainter(
                        worldY: _elapsed * _speed,
                        ballX: _ballX,
                        trail: _trail,
                        colors: _game.stage,
                        halfWidth: _halfWidth,
                        ballY: _ballY,
                      ),
                    ),
                  ),
                  Positioned(
                    top: Space.md,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: GlassSurface(
                        radius: Radii.pill,
                        blur: 12,
                        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
                        child: Text(
                          'On the path ${_frames == 0 ? 100 : (_inside / _frames * 100).round()}%',
                          style: TaskType.caption.copyWith(color: context.nt.textPrimary, fontFeatures: TaskType.tabular),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      },
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.worldY,
    required this.ballX,
    required this.trail,
    required this.colors,
    required this.halfWidth,
    required this.ballY,
  });

  final double worldY;
  final double ballX;
  final List<(double, double)> trail;
  final List<Color> colors;
  final double halfWidth;
  final double ballY;

  @override
  void paint(Canvas canvas, Size size) {
    final by = size.height * ballY;
    double sx(double x) => (x + 1) / 2 * size.width;
    double world(double screenY) => worldY + (by - screenY);

    final path = Path();
    for (var y = -20.0; y <= size.height + 20; y += 6) {
      final p = Offset(sx(_PathTiltGameState.pathX(world(y))), y);
      y == -20 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final band = halfWidth * size.width;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band + 6
        ..strokeCap = StrokeCap.round
        ..color = colors.last.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.35),
    );

    // Trail of recent positions.
    for (var i = 0; i < trail.length; i++) {
      final (x, y) = trail[i];
      final screenY = by + (worldY - y);
      canvas.drawCircle(Offset(sx(x), screenY), 2 + i / trail.length * 4, Paint()..color = colors.last.withValues(alpha: i / trail.length * 0.4));
    }

    final inside = (ballX - _PathTiltGameState.pathX(worldY)).abs() <= halfWidth;
    final ball = Offset(sx(ballX), by);
    final glow = inside ? colors.last : NTColors.rose;
    canvas.drawCircle(ball, 30, Paint()..color = glow.withValues(alpha: 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.drawCircle(
      ball,
      17,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: [Colors.white, inside ? const Color(0xFFCCFBF1) : const Color(0xFFFECDD3)],
        ).createShader(Rect.fromCircle(center: ball, radius: 17)),
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) => true;
}
