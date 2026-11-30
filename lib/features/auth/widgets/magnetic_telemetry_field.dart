import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:vms_frontend/shared/widgets/motion_kit.dart';

/// Playable, pointer-reactive "Magnetic Fleet Telemetry Field" driven by a
/// standalone [Ticker] + [ChangeNotifier] painting directly onto a
/// [RepaintBoundary] without calling `setState()` in parent widgets.
class MagneticTelemetryField extends StatefulWidget {
  const MagneticTelemetryField({
    super.key,
    required this.controller,
    required this.isAuthenticating,
  });

  final MagneticTelemetryController controller;
  final bool isAuthenticating;

  @override
  State<MagneticTelemetryField> createState() => _MagneticTelemetryFieldState();
}

class _MagneticTelemetryFieldState extends State<MagneticTelemetryField>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    widget.controller.setAuthenticating(widget.isAuthenticating);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MotionConfig.animationsDisabled(context);
    final allowContinuous = MotionConfig.shouldAnimateContinuously;
    widget.controller.configureTicker(
      vsync: this,
      reducedMotion: disableAnimations,
      continuousLoop: allowContinuous && !disableAnimations,
    );
  }

  @override
  void didUpdateWidget(covariant MagneticTelemetryField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isAuthenticating != widget.isAuthenticating) {
      widget.controller.setAuthenticating(widget.isAuthenticating);
    }
  }

  @override
  void dispose() {
    widget.controller.detachTicker();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          widget.controller.updateViewport(size);
          return CustomPaint(
            size: size,
            isComplex: true,
            willChange: !MotionConfig.animationsDisabled(context),
            painter: _TelemetryFieldPainter(controller: widget.controller),
          );
        },
      ),
    );
  }
}

/// Manages node physics, eased pointer state, sonar ripples, and comet trail.
class MagneticTelemetryController extends ChangeNotifier {
  static const double _gridPitch = 42.0;
  static const double _constellationRadius = 168.0;
  static const double _neighborLinkRadius = 112.0;
  static const double _spotlightRadius = 210.0;
  static const double _trailLifetimeSeconds = 0.36;

  Ticker? _ticker;
  Duration? _lastElapsed;
  bool _reducedMotion = false;
  bool _continuousLoop = false;
  bool _isAuthenticating = false;

  Size _viewportSize = Size.zero;
  double _elapsedSeconds = 0.0;
  double _driftSpeedMultiplier = 1.0;
  double _authPulseCooldown = 0.0;

  Offset? _pointerTarget;
  Offset? _pointerSmoothed;

  final List<_TelemetryNode> _nodes = <_TelemetryNode>[];
  final List<_SonarRipple> _ripples = <_SonarRipple>[];
  final List<_TrailSample> _trail = <_TrailSample>[];

  Size get viewportSize => _viewportSize;
  bool get reducedMotion => _reducedMotion;
  Offset? get pointerPos => _pointerSmoothed;
  int get nodeCount => _nodes.length;
  int get rippleCount => _ripples.length;
  List<Offset> get rippleOrigins =>
      _ripples.map((r) => r.origin).toList(growable: false);

  void configureTicker({
    required TickerProvider vsync,
    required bool reducedMotion,
    required bool continuousLoop,
  }) {
    final changed =
        _reducedMotion != reducedMotion || _continuousLoop != continuousLoop;
    _reducedMotion = reducedMotion;
    _continuousLoop = continuousLoop;

    if (!continuousLoop) {
      detachTicker();
      if (changed) notifyListeners();
      return;
    }

    if (_ticker == null) {
      _lastElapsed = null;
      _ticker = vsync.createTicker(_onTick)..start();
    } else if (!_ticker!.isActive) {
      _lastElapsed = null;
      _ticker!.start();
    }
  }

  void detachTicker() {
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;
    _lastElapsed = null;
  }

  void setAuthenticating(bool value) {
    if (_isAuthenticating == value) return;
    _isAuthenticating = value;
    if (value && _viewportSize.width > 0 && !_reducedMotion) {
      _authPulseCooldown = 0.0;
      _spawnCenterAuthRipple();
    }
    notifyListeners();
  }

  void updateViewport(Size size) {
    if (size.isEmpty) return;
    if ((_viewportSize.width - size.width).abs() < 1 &&
        (_viewportSize.height - size.height).abs() < 1) {
      return;
    }
    final previous = _viewportSize;
    _viewportSize = size;
    final targetCount = ((size.width * size.height) / 21500).round().clamp(
      55,
      80,
    );

    if (_nodes.isEmpty) {
      _seedNodes(size, targetCount);
    } else if (!previous.isEmpty) {
      final sx = size.width / previous.width;
      final sy = size.height / previous.height;
      for (final node in _nodes) {
        node.x = (node.x * sx).clamp(0, size.width);
        node.y = (node.y * sy).clamp(0, size.height);
      }
      if (_nodes.length < targetCount) {
        _seedNodes(size, targetCount, appendOnly: true);
      } else if (_nodes.length > targetCount) {
        _nodes.removeRange(targetCount, _nodes.length);
      }
    }
  }

  void _seedNodes(Size size, int count, {bool appendOnly = false}) {
    if (!appendOnly) _nodes.clear();
    final rng = math.Random(42 + _nodes.length);
    for (var i = _nodes.length; i < count; i++) {
      final angle = rng.nextDouble() * math.pi * 2;
      final speed = 8.0 + rng.nextDouble() * 14.0;
      _nodes.add(
        _TelemetryNode(
          x: rng.nextDouble() * size.width,
          y: rng.nextDouble() * size.height,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          radius: 1.7 + rng.nextDouble() * 1.9,
          phase: rng.nextDouble() * math.pi * 2,
        ),
      );
    }
  }

  void updatePointer(Offset localPosition) {
    if (_reducedMotion) return;
    _pointerTarget = localPosition;
    _pointerSmoothed ??= localPosition;

    if (_trail.isEmpty ||
        (_trail.last.position - localPosition).distance >= 5.0) {
      _trail.add(
        _TrailSample(position: localPosition, createdAt: _elapsedSeconds),
      );
      if (_trail.length > 36) {
        _trail.removeAt(0);
      }
    }
    if (!_continuousLoop) notifyListeners();
  }

  void clearPointer() {
    _pointerTarget = null;
    if (!_continuousLoop) notifyListeners();
  }

  void spawnRipple(Offset origin) {
    if (_reducedMotion) return;
    _ripples.add(
      _SonarRipple(
        origin: origin,
        maxRadius: 360.0,
        durationSeconds: 1.15,
        isAuthPulse: false,
      ),
    );
    if (_ripples.length > 10) {
      _ripples.removeAt(0);
    }
    if (!_continuousLoop) notifyListeners();
  }

  void _spawnCenterAuthRipple() {
    if (_viewportSize.isEmpty) return;
    _ripples.add(
      _SonarRipple(
        origin: Offset(_viewportSize.width / 2, _viewportSize.height / 2),
        maxRadius: math.max(_viewportSize.width, _viewportSize.height) * 0.62,
        durationSeconds: 2.1,
        isAuthPulse: true,
      ),
    );
    if (_ripples.length > 10) {
      _ripples.removeAt(0);
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == null) {
      _lastElapsed = elapsed;
      return;
    }
    final rawDt = (elapsed - _lastElapsed!).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    final dt = rawDt.clamp(0.001, 0.045);
    _stepSimulation(dt);
    notifyListeners();
  }

  void _stepSimulation(double dt) {
    _elapsedSeconds += dt;
    if (_viewportSize.isEmpty) return;

    // 1. Eased pointer interpolation (fluid cursor spotlight & trail decay)
    if (_pointerTarget != null) {
      final alpha = (1.0 - math.exp(-18.0 * dt)).clamp(0.05, 1.0);
      _pointerSmoothed = Offset.lerp(
        _pointerSmoothed ?? _pointerTarget,
        _pointerTarget,
        alpha,
      );
    } else if (_pointerSmoothed != null) {
      // Smoothly let spotlight relax when pointer leaves window
      _pointerSmoothed = null;
    }

    _trail.removeWhere(
      (sample) => (_elapsedSeconds - sample.createdAt) > _trailLifetimeSeconds,
    );

    // 2. Smooth wait-state speed & rhythmic radar pulse behind login card
    final targetMultiplier = _isAuthenticating ? 2.15 : 1.0;
    _driftSpeedMultiplier +=
        (targetMultiplier - _driftSpeedMultiplier) * (1.0 - math.exp(-3.5 * dt));

    if (_isAuthenticating) {
      _authPulseCooldown -= dt;
      if (_authPulseCooldown <= 0) {
        _spawnCenterAuthRipple();
        _authPulseCooldown = 1.45;
      }
    }

    // 3. Advance sonar ripples
    for (final ripple in _ripples) {
      ripple.previousRadius = ripple.currentRadius;
      ripple.ageSeconds += dt;
    }
    _ripples.removeWhere((r) => r.ageSeconds >= r.durationSeconds);

    // 4. Advance ambient drift + tactile pointer & ripple spring displacement
    final w = _viewportSize.width;
    final h = _viewportSize.height;
    final pointer = _pointerSmoothed;

    const springStiffness = 22.0;
    const springDamping = 6.5;

    for (final node in _nodes) {
      node.x += node.vx * _driftSpeedMultiplier * dt;
      node.y += node.vy * _driftSpeedMultiplier * dt;

      if (node.x < -16) node.x += w + 32;
      if (node.x > w + 16) node.x -= w + 32;
      if (node.y < -16) node.y += h + 32;
      if (node.y > h + 16) node.y -= h + 32;

      double fx = -springStiffness * node.dx - springDamping * node.svx;
      double fy = -springStiffness * node.dy - springDamping * node.svy;

      final renderX = node.x + node.dx;
      final renderY = node.y + node.dy;

      // Magnetic cursor interaction: gentle swirl/pull in outer ring + silk push in core
      if (pointer != null) {
        final pdx = pointer.dx - renderX;
        final pdy = pointer.dy - renderY;
        final distSq = pdx * pdx + pdy * pdy;
        if (distSq > 0.001 && distSq < _constellationRadius * _constellationRadius) {
          final dist = math.sqrt(distSq);
          final nx = pdx / dist;
          final ny = pdy / dist;
          final influence = 1.0 - (dist / _constellationRadius);

          if (dist < 56.0) {
            // Soft silky push right at the cursor tip
            final push = (1.0 - dist / 56.0) * 620.0;
            fx -= nx * push;
            fy -= ny * push;
          } else {
            // Subtle magnetic pull toward constellation halo
            final pull = influence * 260.0;
            fx += nx * pull;
            fy += ny * pull;
          }
          node.energy = math.max(node.energy, influence);
        }
      }

      // Sonar shockwave wavefront radial velocity impulse
      for (final ripple in _ripples) {
        final rdx = renderX - ripple.origin.dx;
        final rdy = renderY - ripple.origin.dy;
        final dist = math.sqrt(rdx * rdx + rdy * rdy);
        final band = (dist - ripple.currentRadius).abs();
        if (dist > 0.1 && band < 34.0) {
          final fade = 1.0 - ripple.progress;
          final strength =
              (1.0 - band / 34.0) * fade * (ripple.isAuthPulse ? 180.0 : 340.0);
          node.svx += (rdx / dist) * strength * dt * 12.0;
          node.svy += (rdy / dist) * strength * dt * 12.0;
          node.energy = math.max(node.energy, (1.0 - band / 34.0) * fade);
        }
      }

      node.svx += fx * dt;
      node.svy += fy * dt;
      node.dx = (node.dx + node.svx * dt).clamp(-56.0, 56.0);
      node.dy = (node.dy + node.svy * dt).clamp(-56.0, 56.0);
      node.energy = (node.energy - dt * 2.2).clamp(0.0, 1.0);
    }
  }

  @override
  void dispose() {
    detachTicker();
    super.dispose();
  }
}

class _TelemetryNode {
  _TelemetryNode({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.phase,
  });

  double x;
  double y;
  double vx;
  double vy;
  double dx = 0.0;
  double dy = 0.0;
  double svx = 0.0;
  double svy = 0.0;
  double energy = 0.0;
  final double radius;
  final double phase;

  Offset get position => Offset(x + dx, y + dy);
}

class _SonarRipple {
  _SonarRipple({
    required this.origin,
    required this.maxRadius,
    required this.durationSeconds,
    required this.isAuthPulse,
  });

  final Offset origin;
  final double maxRadius;
  final double durationSeconds;
  final bool isAuthPulse;
  double ageSeconds = 0.0;
  double previousRadius = 0.0;

  double get progress => (ageSeconds / durationSeconds).clamp(0.0, 1.0);

  double get currentRadius {
    final eased = Curves.easeOutCubic.transform(progress);
    return eased * maxRadius;
  }
}

class _TrailSample {
  const _TrailSample({required this.position, required this.createdAt});

  final Offset position;
  final double createdAt;
}

class _TelemetryFieldPainter extends CustomPainter {
  _TelemetryFieldPainter({required this.controller}) : super(repaint: controller);

  final MagneticTelemetryController controller;

  static const Color _bgTop = Color(0xFF040D1F);
  static const Color _bgBottom = Color(0xFF071A38);
  static const Color _bgMid = Color(0xFF05132B);
  static const Color _cobalt = Color(0xFF2563EB);
  static const Color _electric = Color(0xFF3B82F6);
  static const Color _iceCyan = Color(0xFF93C5FD);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Deep Midnight-Navy Gradient Backdrop
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_bgTop, _bgMid, _bgBottom],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Subtle upper atmospheric telemetry glow behind hero card
    final cardGlowPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.5, size.height * 0.45),
        math.max(size.width, size.height) * 0.52,
        const [Color(0x202563EB), Colors.transparent],
      );
    canvas.drawRect(rect, cardGlowPaint);

    final pointer = controller.reducedMotion ? null : controller.pointerPos;

    // 2. Electric-Cobalt Pointer Spotlight Gradient
    if (pointer != null) {
      final spotlightPaint = Paint()
        ..shader = ui.Gradient.radial(
          pointer,
          MagneticTelemetryController._spotlightRadius,
          [
            _cobalt.withValues(alpha: 0.19),
            _electric.withValues(alpha: 0.07),
            Colors.transparent,
          ],
          const [0.0, 0.45, 1.0],
        );
      canvas.drawCircle(
        pointer,
        MagneticTelemetryController._spotlightRadius,
        spotlightPaint,
      );
    }

    // 3. Architectural Blueprint Dot-Grid (brightens inside pointer spotlight)
    final baseDotPaint = Paint()
      ..color = _electric.withValues(alpha: 0.11)
      ..style = PaintingStyle.fill;
    final brightDotPaint = Paint()..style = PaintingStyle.fill;

    const pitch = MagneticTelemetryController._gridPitch;
    const spotR = MagneticTelemetryController._spotlightRadius;
    const spotRSq = spotR * spotR;

    for (double gx = pitch * 0.5; gx < size.width; gx += pitch) {
      for (double gy = pitch * 0.5; gy < size.height; gy += pitch) {
        if (pointer != null) {
          final dx = gx - pointer.dx;
          final dy = gy - pointer.dy;
          final dSq = dx * dx + dy * dy;
          if (dSq < spotRSq) {
            final boost = 1.0 - (math.sqrt(dSq) / spotR);
            brightDotPaint.color = _iceCyan.withValues(
              alpha: 0.14 + boost * 0.48,
            );
            canvas.drawCircle(
              Offset(gx, gy),
              1.0 + boost * 1.15,
              brightDotPaint,
            );
            continue;
          }
        }
        canvas.drawCircle(Offset(gx, gy), 1.0, baseDotPaint);
      }
    }

    // Subtle hairline cross-mesh inside pointer spotlight
    if (pointer != null) {
      final meshPaint = Paint()
        ..color = _electric.withValues(alpha: 0.065)
        ..strokeWidth = 0.8;
      canvas.save();
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: pointer, radius: spotR * 0.88)),
      );
      for (double gx = pitch * 0.5; gx < size.width; gx += pitch) {
        canvas.drawLine(Offset(gx, 0), Offset(gx, size.height), meshPaint);
      }
      for (double gy = pitch * 0.5; gy < size.height; gy += pitch) {
        canvas.drawLine(Offset(0, gy), Offset(size.width, gy), meshPaint);
      }
      canvas.restore();
    }

    final nodes = controller._nodes;
    final time = controller._elapsedSeconds;

    // 4. Neighbor & Pointer Constellation Links
    final linePaint = Paint()
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const linkRadius = MagneticTelemetryController._constellationRadius;
    const linkRSq = linkRadius * linkRadius;
    const neighborRadius = MagneticTelemetryController._neighborLinkRadius;
    const neighborRSq = neighborRadius * neighborRadius;

    for (var i = 0; i < nodes.length; i++) {
      final a = nodes[i].position;

      // Neighbor links
      for (var j = i + 1; j < nodes.length; j++) {
        final b = nodes[j].position;
        final dx = b.dx - a.dx;
        final dy = b.dy - a.dy;
        final dSq = dx * dx + dy * dy;
        if (dSq < neighborRSq) {
          final ratio = 1.0 - math.sqrt(dSq) / neighborRadius;
          double alpha = ratio * 0.14;
          if (pointer != null) {
            final midX = (a.dx + b.dx) * 0.5;
            final midY = (a.dy + b.dy) * 0.5;
            final pdx = midX - pointer.dx;
            final pdy = midY - pointer.dy;
            final pDistSq = pdx * pdx + pdy * pdy;
            if (pDistSq < linkRSq) {
              final pBoost = 1.0 - math.sqrt(pDistSq) / linkRadius;
              alpha += ratio * pBoost * 0.28;
            }
          }
          if (alpha > 0.02) {
            linePaint.color = _electric.withValues(alpha: alpha.clamp(0.0, 0.48));
            canvas.drawLine(a, b, linePaint);
          }
        }
      }

      // Direct pointer constellation lines
      if (pointer != null) {
        final pdx = pointer.dx - a.dx;
        final pdy = pointer.dy - a.dy;
        final dSq = pdx * pdx + pdy * pdy;
        if (dSq < linkRSq) {
          final ratio = 1.0 - math.sqrt(dSq) / linkRadius;
          linePaint.color = _iceCyan.withValues(alpha: ratio * 0.44);
          canvas.drawLine(a, pointer, linePaint);
        }
      }
    }

    // 5. Telemetry Nodes with Subtle Glow Halo
    final nodeGlowPaint = Paint()..style = PaintingStyle.fill;
    final nodeCorePaint = Paint()..style = PaintingStyle.fill;

    for (final node in nodes) {
      final pos = node.position;
      final twinkle = controller.reducedMotion
          ? 0.75
          : 0.65 + 0.35 * math.sin(time * 1.4 + node.phase);
      final energy = node.energy;
      final glowRadius = (node.radius * 3.2) + energy * 4.5;
      final coreAlpha = (0.38 * twinkle + energy * 0.55).clamp(0.0, 0.96);

      nodeGlowPaint.color = _electric.withValues(
        alpha: (0.09 * twinkle + energy * 0.24).clamp(0.0, 0.38),
      );
      canvas.drawCircle(pos, glowRadius, nodeGlowPaint);

      nodeCorePaint.color = Color.lerp(_electric, _iceCyan, 0.45 + energy * 0.55)!
          .withValues(alpha: coreAlpha);
      canvas.drawCircle(pos, node.radius + energy * 0.9, nodeCorePaint);
    }

    // 6. Expanding Sonar Shockwaves
    if (!controller.reducedMotion) {
      final ripplePaint = Paint()..style = PaintingStyle.stroke;
      final rippleGlowPaint = Paint()..style = PaintingStyle.stroke;

      for (final ripple in controller._ripples) {
        final progress = ripple.progress;
        final radius = ripple.currentRadius;
        final fade = math.pow(1.0 - progress, 1.45).toDouble();
        if (fade <= 0.01) continue;

        rippleGlowPaint
          ..color = (ripple.isAuthPulse ? _cobalt : _electric).withValues(
            alpha: fade * (ripple.isAuthPulse ? 0.16 : 0.24),
          )
          ..strokeWidth = ripple.isAuthPulse ? 14.0 : 10.0;
        canvas.drawCircle(ripple.origin, radius, rippleGlowPaint);

        ripplePaint
          ..color = _iceCyan.withValues(
            alpha: fade * (ripple.isAuthPulse ? 0.38 : 0.68),
          )
          ..strokeWidth = ripple.isAuthPulse ? 1.5 : 1.8;
        canvas.drawCircle(ripple.origin, radius, ripplePaint);
      }

      // 7. Pointer Comet Trail Ribbon
      final trail = controller._trail;
      if (trail.length >= 2) {
        final trailPaint = Paint()
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        for (var i = 1; i < trail.length; i++) {
          final prev = trail[i - 1];
          final curr = trail[i];
          final age = time - curr.createdAt;
          final life =
              (1.0 - age / MagneticTelemetryController._trailLifetimeSeconds)
                  .clamp(0.0, 1.0);
          if (life <= 0.01) continue;
          final t = i / (trail.length - 1);
          trailPaint
            ..color = _iceCyan.withValues(alpha: life * t * 0.36)
            ..strokeWidth = 0.8 + t * 2.4;
          canvas.drawLine(prev.position, curr.position, trailPaint);
        }
      }

      // Crisp cursor telemetry reticle dot
      if (pointer != null) {
        canvas.drawCircle(
          pointer,
          4.5,
          Paint()..color = _electric.withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          pointer,
          2.0,
          Paint()..color = _iceCyan.withValues(alpha: 0.8),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TelemetryFieldPainter oldDelegate) =>
      oldDelegate.controller != controller;
}
