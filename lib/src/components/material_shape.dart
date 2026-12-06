import 'dart:ui' as ui;

// Keep the SDK Material types for Flutter 3.27 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../shapes/material_shapes.dart';
import '../shapes/morph.dart';
import '../theme/m3e_theme.dart';

/// A filled M3E shape that morphs with a spring when [shape] changes and can spin continuously.
///
/// Performance: the morph repaints only while it runs (paint phase, no rebuilds). Spinning is a
/// compositing transform over a cached [RepaintBoundary], so a spinning shape costs no repaints at all.
/// Animations stop automatically when the route is hidden ([TickerMode]).
class M3EMaterialShape extends StatefulWidget {
  /// Creates a shape widget that shows [shape].
  const M3EMaterialShape(
    this.shape, {
    super.key,
    this.color,
    this.size,
    this.rotation = 0,
    this.spinDuration,
    this.spring,
  });

  /// The shape to show. Changing it starts a spring morph.
  final M3EShape shape;

  /// Fill color. Defaults to `colorScheme.primary`.
  final Color? color;

  /// Square size. Defaults to the incoming constraints (use a SizedBox) or 48.
  final double? size;

  /// Static rotation in degrees.
  final double rotation;

  /// Time per full turn; null = no spin.
  final Duration? spinDuration;

  /// Morph spring. Defaults to the theme's `defaultSpatial`.
  final M3ESpring? spring;

  @override
  State<M3EMaterialShape> createState() => _M3EMaterialShapeState();
}

class _M3EMaterialShapeState extends State<M3EMaterialShape>
    with TickerProviderStateMixin {
  late M3EShape _from = widget.shape;
  late M3EShape _to = widget.shape;
  late final AnimationController _morph =
      AnimationController.unbounded(vsync: this, value: 1);
  AnimationController? _spin;

  @override
  void initState() {
    super.initState();
    _syncSpin();
  }

  @override
  void didUpdateWidget(M3EMaterialShape old) {
    super.didUpdateWidget(old);
    if (widget.shape != _to) {
      _from = _to;
      _to = widget.shape;
      final spring =
          widget.spring ?? M3ETheme.of(context).motion.defaultSpatial;
      _morph.animateWith(spring.simulate(0, 1));
    }
    if (old.spinDuration != widget.spinDuration) _syncSpin();
  }

  void _syncSpin() {
    final d = widget.spinDuration;
    if (d == null || d == Duration.zero) {
      _spin?.dispose();
      _spin = null;
      return;
    }
    (_spin ??= AnimationController(vsync: this))
      ..duration = d
      ..repeat();
  }

  @override
  void dispose() {
    _morph.dispose();
    _spin?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    Widget child = RepaintBoundary(
      child: CustomPaint(
        painter: _MorphPainter(MaterialShapes.morph(_from, _to), _morph, color),
        size: Size.square(widget.size ?? 48),
      ),
    );
    if (widget.rotation != 0) {
      child = Transform.rotate(
          angle: widget.rotation * 3.141592653589793 / 180, child: child);
    }
    if (_spin != null) child = RotationTransition(turns: _spin!, child: child);
    final s = widget.size;
    return ExcludeSemantics(
        child: s == null
            ? AspectRatio(aspectRatio: 1, child: child)
            : SizedBox.square(dimension: s, child: child));
  }
}

class _MorphPainter extends CustomPainter {
  _MorphPainter(this.morph, this.progress, this.color)
      : super(repaint: progress);

  final Morph morph;
  final Animation<double> progress;
  final Color color;
  final ui.Path _path = ui.Path();
  final Paint _paint = Paint()..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    morph.toPath(progress.value, _path, size);
    canvas.drawPath(_path, _paint..color = color);
  }

  @override
  bool shouldRepaint(_MorphPainter old) =>
      old.morph != morph || old.color != color || old.progress != progress;
}
