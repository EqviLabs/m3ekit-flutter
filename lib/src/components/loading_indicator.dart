import 'dart:math' as math;
import 'dart:ui' as ui;

// Keep the SDK Material types for Flutter 3.27 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../shapes/geometry.dart' show M3EPoint;
import '../shapes/material_shapes.dart';
import '../shapes/morph.dart';
import '../shapes/rounded_polygon.dart';

/// Port of Compose's `LoadingIndicator` / `ContainedLoadingIndicator` (Material 3 Expressive).
///
/// ```dart
/// const M3ELoadingIndicator()                 // indeterminate
/// const M3ELoadingIndicator(contained: true)  // in a primaryContainer circle
/// M3ELoadingIndicator(progress: 0.4)          // determinate
/// ```
///
/// Performance: one ticker drives a [CustomPainter] (paint phase only, no rebuilds) inside a
/// [RepaintBoundary]; morphs are matched once and cached. Determinate indicators only repaint
/// while their progress animates.
class M3ELoadingIndicator extends StatefulWidget {
  /// Creates a loading indicator.
  const M3ELoadingIndicator({
    super.key,
    this.progress,
    this.contained = false,
    this.color,
    this.containerColor,
    this.size = 48,
    this.shapes,
  });

  /// 0..1 for determinate, null for indeterminate.
  final double? progress;

  /// Draws the shape inside a filled circle ([containerColor]).
  final bool contained;

  /// Shape color. Defaults to `colorScheme.primary` (`onPrimaryContainer` when [contained]).
  final Color? color;

  /// Circle color when [contained]. Defaults to `colorScheme.primaryContainer`.
  final Color? containerColor;

  /// Width and height in logical pixels. Defaults to 48.
  final double size;

  /// Shapes to morph through (at least 2). Defaults follow the M3E spec.
  final List<M3EShape>? shapes;

  @override
  State<M3ELoadingIndicator> createState() => _M3ELoadingIndicatorState();
}

class _M3ELoadingIndicatorState extends State<M3ELoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  bool get _indeterminate => widget.progress == null;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController.unbounded(vsync: this, value: widget.progress ?? 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller.value = widget.progress ?? 0;
    } else if (_indeterminate && !_controller.isAnimating) {
      _startIndeterminate();
    }
  }

  void _startIndeterminate() {
    // Unbounded time in seconds; the painter derives every value from it.
    _controller.animateWith(_ClockSimulation());
  }

  @override
  void didUpdateWidget(M3ELoadingIndicator old) {
    super.didUpdateWidget(old);
    final progress = widget.progress;
    if (progress == old.progress) return;
    if (progress == null) {
      _controller.value = 0;
      if (!_reduceMotion) _startIndeterminate();
    } else if (_reduceMotion || old.progress == null) {
      _controller.value = progress;
    } else {
      _controller.animateWith(SpringSimulation(
          SpringDescription.withDampingRatio(
              mass: 1, stiffness: 1600, ratio: 1),
          _controller.value,
          progress,
          0,
          tolerance: const Tolerance(distance: 0.001, velocity: 0.01)));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = widget.color ??
        (widget.contained ? scheme.onPrimaryContainer : scheme.primary);
    final container = widget.containerColor ??
        (widget.contained ? scheme.primaryContainer : Colors.transparent);
    final seq =
        _LoadingSequence.get(widget.shapes, determinate: !_indeterminate);
    return Semantics(
      label: 'Loading',
      value: widget.progress == null
          ? null
          : '${(widget.progress!.clamp(0, 1) * 100).round()}%',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _LoadingPainter(_controller, seq, color, container,
              indeterminate: _indeterminate, reduceMotion: _reduceMotion),
        ),
      ),
    );
  }
}

/// Monotonic clock: value = elapsed seconds. Never "done", so the controller keeps ticking
/// (and TickerMode still pauses it when the route is hidden).
class _ClockSimulation extends Simulation {
  @override
  double x(double time) => time;
  @override
  double dx(double time) => 1;
  @override
  bool isDone(double time) => false;
}

class _LoadingSequence {
  _LoadingSequence(this.morphs, this.scale);

  final List<Morph> morphs;
  final double scale;

  static const _indeterminateShapes = [
    M3EShape.softBurst,
    M3EShape.cookie9Sided,
    M3EShape.pentagon,
    M3EShape.pill,
    M3EShape.sunny,
    M3EShape.cookie4Sided,
    M3EShape.oval,
  ];
  static const containerSize = 48.0;
  static const indicatorSize = 38.0;
  static final _cache = <String, _LoadingSequence>{};

  static _LoadingSequence get(List<M3EShape>? shapes,
      {required bool determinate}) {
    final key =
        '${determinate ? 'd' : 'i'}:${shapes?.map((s) => s.index).join(',') ?? ''}';
    return _cache[key] ??= _build(shapes, determinate);
  }

  static _LoadingSequence _build(List<M3EShape>? shapes, bool determinate) {
    final List<RoundedPolygon> polygons;
    if (shapes != null && shapes.length >= 2) {
      polygons = [for (final s in shapes) s.polygon];
    } else if (determinate) {
      polygons = [
        M3EShape.circle.polygon.rotated(360 / 20),
        M3EShape.softBurst.polygon
      ];
    } else {
      polygons = [for (final s in _indeterminateShapes) s.polygon];
    }
    final morphs = <Morph>[];
    for (var i = 0; i < polygons.length; i++) {
      if (i + 1 < polygons.length) {
        morphs
            .add(Morph(polygons[i].normalized(), polygons[i + 1].normalized()));
      } else if (!determinate) {
        morphs.add(Morph(polygons[i].normalized(), polygons[0].normalized()));
      }
    }
    var scale = 1.0;
    for (final p in polygons) {
      final b = p.calculateBounds();
      final mb = _maxBounds(p);
      scale = math.min(
          scale,
          math.max((b[2] - b[0]) / (mb[2] - mb[0]),
              (b[3] - b[1]) / (mb[3] - mb[1])));
    }
    return _LoadingSequence(morphs, scale * indicatorSize / containerSize);
  }

  static List<double> _maxBounds(RoundedPolygon p) {
    var maxDist = 0.0;
    for (final c in p.cubics) {
      final a = M3EPoint(c.anchor0X - p.centerX, c.anchor0Y - p.centerY)
          .distanceSquared;
      final m = c.pointOnCurve(0.5);
      final d = M3EPoint(m.x - p.centerX, m.y - p.centerY).distanceSquared;
      maxDist = math.max(maxDist, math.max(a, d));
    }
    final d = math.sqrt(maxDist);
    return [p.centerX - d, p.centerY - d, p.centerX + d, p.centerY + d];
  }
}

/// Compose's morph spring (ζ=0.6, k=200), settled when within 0.1.
final SpringSimulation _morphSpring = SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: 200, ratio: 0.6),
    0,
    1,
    0);
const _globalRotation = 4.666;
const _morphInterval = 0.650;
final double _morphDuration = () {
  var t = 0.0;
  while (t < 5) {
    if ((1 - _morphSpring.x(t)).abs() * 10 < 1 &&
        _morphSpring.dx(t).abs() < 1) {
      return t;
    }
    t += 1 / 240;
  }
  return t;
}();

class _LoadingPainter extends CustomPainter {
  _LoadingPainter(this.clock, this.seq, this.color, this.container,
      {required this.indeterminate, required this.reduceMotion})
      : super(repaint: clock);

  final Animation<double> clock;
  final _LoadingSequence seq;
  final Color color;
  final Color container;
  final bool indeterminate;
  final bool reduceMotion;
  final ui.Path _path = ui.Path();
  final Paint _fill = Paint()..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    if (container.a > 0) {
      canvas.drawCircle(size.center(Offset.zero), size.shortestSide / 2,
          _fill..color = container);
    }
    final int index;
    final double progress;
    final double rotation;
    if (indeterminate) {
      if (reduceMotion) {
        index = 0;
        progress = 0;
        rotation = 0;
      } else {
        final t = clock.value;
        final global = 360 * (t % _globalRotation) / _globalRotation;
        final interval = math.max(_morphInterval, _morphDuration);
        final cycle = (t / interval).floor();
        final local = t - cycle * interval;
        var i = cycle % seq.morphs.length;
        var target = ((cycle + 1) % 4) * 90.0;
        var p = 0.0;
        if (local < _morphDuration) {
          p = _morphSpring.x(local);
        } else {
          i = (cycle + 1) % seq.morphs.length;
          target = ((cycle + 2) % 4) * 90.0;
        }
        index = i;
        progress = p;
        rotation = p * 90 + target + global;
      }
    } else {
      final p = clock.value.clamp(0.0, 1.0);
      final n = seq.morphs.length;
      index = math.min((n * p).floor(), n - 1);
      progress = (p == 1 && index == n - 1) ? 1 : (p * n) % 1;
      rotation = -p * 180;
    }
    final side = size.shortestSide * seq.scale;
    seq.morphs[index].toPath(progress, _path, Size.square(side));
    final b = _path.getBounds();
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(rotation * math.pi / 180)
      ..translate(-b.center.dx, -b.center.dy)
      ..drawPath(_path, _fill..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_LoadingPainter old) =>
      old.seq != seq ||
      old.color != color ||
      old.container != container ||
      old.indeterminate != indeterminate ||
      old.reduceMotion != reduceMotion;
}
