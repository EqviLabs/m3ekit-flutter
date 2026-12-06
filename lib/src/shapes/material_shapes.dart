// Dart port of androidx.compose.material3.MaterialShapes (the Material 3 Expressive shape library).
// Licensed under the Apache License, Version 2.0.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'geometry.dart';
import 'morph.dart';
import 'rounded_polygon.dart';

/// The 35 Material 3 Expressive shapes.
enum M3EShape {
  /// The M3E "circle" shape.
  circle,

  /// The M3E "square" shape.
  square,

  /// The M3E "slanted" shape.
  slanted,

  /// The M3E "arch" shape.
  arch,

  /// The M3E "fan" shape.
  fan,

  /// The M3E "arrow" shape.
  arrow,

  /// The M3E "semicircle" shape.
  semiCircle,

  /// The M3E "oval" shape.
  oval,

  /// The M3E "pill" shape.
  pill,

  /// The M3E "triangle" shape.
  triangle,

  /// The M3E "diamond" shape.
  diamond,

  /// The M3E "clam shell" shape.
  clamShell,

  /// The M3E "pentagon" shape.
  pentagon,

  /// The M3E "gem" shape.
  gem,

  /// The M3E "sunny" shape.
  sunny,

  /// The M3E "very sunny" shape.
  verySunny,

  /// The M3E "4-sided cookie" shape.
  cookie4Sided,

  /// The M3E "6-sided cookie" shape.
  cookie6Sided,

  /// The M3E "7-sided cookie" shape.
  cookie7Sided,

  /// The M3E "9-sided cookie" shape.
  cookie9Sided,

  /// The M3E "12-sided cookie" shape.
  cookie12Sided,

  /// The M3E "ghostish" shape.
  ghostish,

  /// The M3E "4-leaf clover" shape.
  clover4Leaf,

  /// The M3E "8-leaf clover" shape.
  clover8Leaf,

  /// The M3E "burst" shape.
  burst,

  /// The M3E "soft burst" shape.
  softBurst,

  /// The M3E "boom" shape.
  boom,

  /// The M3E "soft boom" shape.
  softBoom,

  /// The M3E "flower" shape.
  flower,

  /// The M3E "puffy" shape.
  puffy,

  /// The M3E "puffy diamond" shape.
  puffyDiamond,

  /// The M3E "pixel circle" shape.
  pixelCircle,

  /// The M3E "pixel triangle" shape.
  pixelTriangle,

  /// The M3E "bun" shape.
  bun,

  /// The M3E "heart" shape.
  heart;

  /// The shape normalized into the unit square. Built once, then cached.
  RoundedPolygon get polygon => MaterialShapes.polygon(this);
}

/// Builds and caches the normalized polygons and the morphs between them.
abstract final class MaterialShapes {
  static final _polygons = <M3EShape, RoundedPolygon>{};
  static final _morphs = <(M3EShape, M3EShape), Morph>{};

  /// The normalized polygon for [shape], built once and cached.
  static RoundedPolygon polygon(M3EShape shape) =>
      _polygons[shape] ??= _build(shape).normalized();

  /// The (cached) morph from [from] to [to]. Matching is the expensive part; it runs once per pair.
  static Morph morph(M3EShape from, M3EShape to) =>
      _morphs[(from, to)] ??= Morph(polygon(from), polygon(to));

  static const _r15 = CornerRounding(radius: 0.15);
  static const _r20 = CornerRounding(radius: 0.2);
  static const _r30 = CornerRounding(radius: 0.3);
  static const _r50 = CornerRounding(radius: 0.5);
  static const _r100 = CornerRounding(radius: 1);

  static RoundedPolygon _build(M3EShape s) {
    switch (s) {
      case M3EShape.circle:
        return RoundedPolygon.circle(numVertices: 10);
      case M3EShape.square:
        return RoundedPolygon.rectangle(width: 1, height: 1, rounding: _r30);
      case M3EShape.slanted:
        return _custom(
            [_p(0.926, 0.970, 0.189, 0.811), _p(-0.021, 0.967, 0.187, 0.057)],
            reps: 2);
      case M3EShape.arch:
        return RoundedPolygon.regular(4,
            perVertexRounding: const [_r100, _r100, _r20, _r20]).rotated(-135);
      case M3EShape.fan:
        return _custom([
          _p(1.004, 1.000, 0.148, 0.417),
          _p(0.000, 1.000, 0.151),
          _p(0.000, -0.003, 0.148),
          _p(0.978, 0.020, 0.803)
        ], reps: 1);
      case M3EShape.arrow:
        return _custom([
          _p(0.500, 0.892, 0.313),
          _p(-0.216, 1.050, 0.207),
          _p(0.499, -0.160, 0.215, 1.000),
          _p(1.225, 1.060, 0.211)
        ], reps: 1);
      case M3EShape.semiCircle:
        return RoundedPolygon.rectangle(
            width: 1.6,
            height: 1,
            perVertexRounding: const [_r20, _r20, _r100, _r100]);
      case M3EShape.oval:
        return RoundedPolygon.circle().scaled(1, 0.64).rotated(-45);
      case M3EShape.pill:
        return _custom([
          _p(0.961, 0.039, 0.426),
          _p(1.001, 0.428),
          _p(1.000, 0.609, 1.000)
        ], reps: 2, mirroring: true);
      case M3EShape.triangle:
        return RoundedPolygon.regular(3, rounding: _r20).rotated(-90);
      case M3EShape.diamond:
        return _custom(
            [_p(0.500, 1.096, 0.151, 0.524), _p(0.040, 0.500, 0.159)],
            reps: 2);
      case M3EShape.clamShell:
        return _custom([
          _p(0.171, 0.841, 0.159),
          _p(-0.020, 0.500, 0.140),
          _p(0.170, 0.159, 0.159)
        ], reps: 2);
      case M3EShape.pentagon:
        return _custom([
          _p(0.500, -0.009, 0.172),
          _p(1.030, 0.365, 0.164),
          _p(0.828, 0.970, 0.169)
        ], reps: 1, mirroring: true);
      case M3EShape.gem:
        return _custom([
          _p(0.499, 1.023, 0.241, 0.778),
          _p(-0.005, 0.792, 0.208),
          _p(0.073, 0.258, 0.228),
          _p(0.433, -0.000, 0.491)
        ], reps: 1, mirroring: true);
      case M3EShape.sunny:
        return RoundedPolygon.star(8, innerRadius: 0.8, rounding: _r15);
      case M3EShape.verySunny:
        return _custom([_p(0.500, 1.080, 0.085), _p(0.358, 0.843, 0.085)],
            reps: 8);
      case M3EShape.cookie4Sided:
        return _custom([_p(1.237, 1.236, 0.258), _p(0.500, 0.918, 0.233)],
            reps: 4);
      case M3EShape.cookie6Sided:
        return _custom([_p(0.723, 0.884, 0.394), _p(0.500, 1.099, 0.398)],
            reps: 6);
      case M3EShape.cookie7Sided:
        return RoundedPolygon.star(7, innerRadius: 0.75, rounding: _r50)
            .rotated(-90);
      case M3EShape.cookie9Sided:
        return RoundedPolygon.star(9, innerRadius: 0.8, rounding: _r50)
            .rotated(-90);
      case M3EShape.cookie12Sided:
        return RoundedPolygon.star(12, innerRadius: 0.8, rounding: _r50)
            .rotated(-90);
      case M3EShape.ghostish:
        return _custom([
          _p(0.500, 0, 1.000),
          _p(1, 0, 1.000),
          _p(1, 1.140, 0.254, 0.106),
          _p(0.575, 0.906, 0.253)
        ], reps: 1, mirroring: true);
      case M3EShape.clover4Leaf:
        return _custom([_p(0.500, 0.074), _p(0.725, -0.099, 0.476)],
            reps: 4, mirroring: true);
      case M3EShape.clover8Leaf:
        return _custom([_p(0.500, 0.036), _p(0.758, -0.101, 0.209)], reps: 8);
      case M3EShape.burst:
        return _custom([_p(0.500, -0.006, 0.006), _p(0.592, 0.158, 0.006)],
            reps: 12);
      case M3EShape.softBurst:
        return _custom([_p(0.193, 0.277, 0.053), _p(0.176, 0.055, 0.053)],
            reps: 10);
      case M3EShape.boom:
        return _custom([_p(0.457, 0.296, 0.007), _p(0.500, -0.051, 0.007)],
            reps: 15);
      case M3EShape.softBoom:
        return _custom([
          _p(0.733, 0.454),
          _p(0.839, 0.437, 0.532),
          _p(0.949, 0.449, 0.439, 1.000),
          _p(0.998, 0.478, 0.174)
        ], reps: 16, mirroring: true);
      case M3EShape.flower:
        return _custom([
          _p(0.370, 0.187),
          _p(0.416, 0.049, 0.381),
          _p(0.479, 0.001, 0.095)
        ], reps: 8, mirroring: true);
      case M3EShape.puffy:
        return _custom([
          _p(0.500, 0.053),
          _p(0.545, -0.040, 0.405),
          _p(0.670, -0.035, 0.426),
          _p(0.717, 0.066, 0.574),
          _p(0.722, 0.128),
          _p(0.777, 0.002, 0.360),
          _p(0.914, 0.149, 0.660),
          _p(0.926, 0.289, 0.660),
          _p(0.881, 0.346),
          _p(0.940, 0.344, 0.126),
          _p(1.003, 0.437, 0.255),
        ], reps: 2, mirroring: true)
            .scaled(1, 0.742);
      case M3EShape.puffyDiamond:
        return _custom([
          _p(0.870, 0.130, 0.146),
          _p(0.818, 0.357),
          _p(1.000, 0.332, 0.853)
        ], reps: 4, mirroring: true);
      case M3EShape.pixelCircle:
        return _custom([
          _p(0.500, 0.000),
          _p(0.704, 0.000),
          _p(0.704, 0.065),
          _p(0.843, 0.065),
          _p(0.843, 0.148),
          _p(0.926, 0.148),
          _p(0.926, 0.296),
          _p(1.000, 0.296),
        ], reps: 2, mirroring: true);
      case M3EShape.pixelTriangle:
        return _custom([
          _p(0.110, 0.500),
          _p(0.113, 0.000),
          _p(0.287, 0.000),
          _p(0.287, 0.087),
          _p(0.421, 0.087),
          _p(0.421, 0.170),
          _p(0.560, 0.170),
          _p(0.560, 0.265),
          _p(0.674, 0.265),
          _p(0.675, 0.344),
          _p(0.789, 0.344),
          _p(0.789, 0.439),
          _p(0.888, 0.439),
        ], reps: 1, mirroring: true);
      case M3EShape.bun:
        return _custom([
          _p(0.796, 0.500),
          _p(0.853, 0.518, 1),
          _p(0.992, 0.631, 1),
          _p(0.968, 1.000, 1)
        ], reps: 2, mirroring: true);
      case M3EShape.heart:
        return _custom([
          _p(0.500, 0.268, 0.016),
          _p(0.792, -0.066, 0.958),
          _p(1.064, 0.276, 1.000),
          _p(0.501, 0.946, 0.129)
        ], reps: 1, mirroring: true);
    }
  }

  static (M3EPoint, CornerRounding) _p(double x, double y,
          [double radius = 0, double smoothing = 0]) =>
      (
        M3EPoint(x, y),
        radius == 0 && smoothing == 0
            ? CornerRounding.unrounded
            : CornerRounding(radius: radius, smoothing: smoothing)
      );

  static double _rad(double deg) => deg / 360 * 2 * math.pi;
  static double _angleDeg(M3EPoint p) => math.atan2(p.y, p.x) * 180 / math.pi;

  static M3EPoint _rotate(M3EPoint p, double angle, M3EPoint c) {
    final a = _rad(angle);
    final o = p - c;
    return M3EPoint(o.x * math.cos(a) - o.y * math.sin(a),
            o.x * math.sin(a) + o.y * math.cos(a)) +
        c;
  }

  static List<(M3EPoint, CornerRounding)> _repeat(
      List<(M3EPoint, CornerRounding)> points,
      {required int reps,
      required M3EPoint center,
      required bool mirroring}) {
    if (mirroring) {
      final out = <(M3EPoint, CornerRounding)>[];
      final angles = [for (final p in points) _angleDeg(p.$1 - center)];
      final distances = [for (final p in points) (p.$1 - center).distance];
      final actualReps = reps * 2;
      final sectionAngle = 360 / actualReps;
      for (var it = 0; it < actualReps; it++) {
        for (var index = 0; index < points.length; index++) {
          final i = it.isEven ? index : points.length - 1 - index;
          if (i > 0 || it.isEven) {
            final a = _rad(sectionAngle * it +
                (it.isEven
                    ? angles[i]
                    : sectionAngle - angles[i] + 2 * angles[0]));
            out.add((
              M3EPoint(math.cos(a), math.sin(a)) * distances[i] + center,
              points[i].$2
            ));
          }
        }
      }
      return out;
    }
    final np = points.length;
    return [
      for (var it = 0; it < np * reps; it++)
        (
          _rotate(points[it % np].$1, (it ~/ np) * 360 / reps, center),
          points[it % np].$2
        ),
    ];
  }

  static RoundedPolygon _custom(List<(M3EPoint, CornerRounding)> pnr,
      {required int reps,
      M3EPoint center = const M3EPoint(0.5, 0.5),
      bool mirroring = false}) {
    final actual =
        _repeat(pnr, reps: reps, center: center, mirroring: mirroring);
    return RoundedPolygon.fromVertices([
      for (final p in actual) ...[p.$1.x, p.$1.y]
    ], perVertexRounding: [
      for (final p in actual) p.$2
    ], centerX: center.x, centerY: center.y);
  }
}

/// A [ShapeBorder]-free clipper / painter helper: the path of a polygon scaled into [size] and centered.
ui.Path polygonPath(RoundedPolygon polygon, Size size, [ui.Path? into]) {
  final path = into ?? ui.Path();
  path.reset();
  final cubics = polygon.cubics;
  if (cubics.isEmpty) return path;
  path.moveTo(
      cubics.first.anchor0X * size.width, cubics.first.anchor0Y * size.height);
  for (final c in cubics) {
    path.cubicTo(
        c.control0X * size.width,
        c.control0Y * size.height,
        c.control1X * size.width,
        c.control1Y * size.height,
        c.anchor1X * size.width,
        c.anchor1Y * size.height);
  }
  path.close();
  return path;
}

/// Clips a child to an M3E shape: `ClipPath(clipper: M3EShapeClipper(M3EShape.cookie9Sided), child: ...)`.
class M3EShapeClipper extends CustomClipper<ui.Path> {
  /// Creates a clipper for [shape].
  const M3EShapeClipper(this.shape);

  /// The shape to clip to.
  final M3EShape shape;

  @override
  ui.Path getClip(Size size) => polygonPath(shape.polygon, size);

  @override
  bool shouldReclip(M3EShapeClipper oldClipper) => oldClipper.shape != shape;
}
