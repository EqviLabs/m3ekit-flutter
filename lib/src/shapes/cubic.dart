// Dart port of androidx.graphics.shapes.Cubic and Feature.
// Licensed under the Apache License, Version 2.0.
import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry.dart';

/// A cubic bezier curve: two anchors and two control points, stored as 8 doubles.
class Cubic {
  Cubic(double a0x, double a0y, double c0x, double c0y, double c1x, double c1y,
      double a1x, double a1y)
      : points = Float64List.fromList([a0x, a0y, c0x, c0y, c1x, c1y, a1x, a1y]);

  Cubic.fromList(this.points) : assert(points.length == 8);

  Cubic.fromPoints(M3EPoint a0, M3EPoint c0, M3EPoint c1, M3EPoint a1)
      : this(a0.x, a0.y, c0.x, c0.y, c1.x, c1.y, a1.x, a1.y);

  final Float64List points;

  double get anchor0X => points[0];
  double get anchor0Y => points[1];
  double get control0X => points[2];
  double get control0Y => points[3];
  double get control1X => points[4];
  double get control1Y => points[5];
  double get anchor1X => points[6];
  double get anchor1Y => points[7];

  M3EPoint pointOnCurve(double t) {
    final u = 1 - t;
    return M3EPoint(
      anchor0X * (u * u * u) +
          control0X * (3 * t * u * u) +
          control1X * (3 * t * t * u) +
          anchor1X * (t * t * t),
      anchor0Y * (u * u * u) +
          control0Y * (3 * t * u * u) +
          control1Y * (3 * t * t * u) +
          anchor1Y * (t * t * t),
    );
  }

  bool zeroLength() =>
      (anchor0X - anchor1X).abs() < distanceEpsilon &&
      (anchor0Y - anchor1Y).abs() < distanceEpsilon;

  bool convexTo(Cubic next) => convex(M3EPoint(anchor0X, anchor0Y),
      M3EPoint(anchor1X, anchor1Y), M3EPoint(next.anchor1X, next.anchor1Y));

  /// Returns [minX, minY, maxX, maxY].
  List<double> calculateBounds({bool approximate = false}) {
    if (zeroLength()) return [anchor0X, anchor0Y, anchor0X, anchor0Y];
    var minX = math.min(anchor0X, anchor1X);
    var minY = math.min(anchor0Y, anchor1Y);
    var maxX = math.max(anchor0X, anchor1X);
    var maxY = math.max(anchor0Y, anchor1Y);
    if (approximate) {
      return [
        math.min(minX, math.min(control0X, control1X)),
        math.min(minY, math.min(control0Y, control1Y)),
        math.max(maxX, math.max(control0X, control1X)),
        math.max(maxY, math.max(control0Y, control1Y)),
      ];
    }
    void consider(double t, bool isX) {
      if (t < 0 || t > 1) return;
      final p = pointOnCurve(t);
      if (isX) {
        if (p.x < minX) minX = p.x;
        if (p.x > maxX) maxX = p.x;
      } else {
        if (p.y < minY) minY = p.y;
        if (p.y > maxY) maxY = p.y;
      }
    }

    bool zeroIsh(double v) => v.abs() < distanceEpsilon;
    final xa = -anchor0X + 3 * control0X - 3 * control1X + anchor1X;
    final xb = 2 * anchor0X - 4 * control0X + 2 * control1X;
    final xc = -anchor0X + control0X;
    if (zeroIsh(xa)) {
      if (xb != 0) consider(2 * xc / (-2 * xb), true);
    } else {
      final xs = xb * xb - 4 * xa * xc;
      if (xs >= 0) {
        consider((-xb + math.sqrt(xs)) / (2 * xa), true);
        consider((-xb - math.sqrt(xs)) / (2 * xa), true);
      }
    }
    final ya = -anchor0Y + 3 * control0Y - 3 * control1Y + anchor1Y;
    final yb = 2 * anchor0Y - 4 * control0Y + 2 * control1Y;
    final yc = -anchor0Y + control0Y;
    if (zeroIsh(ya)) {
      if (yb != 0) consider(2 * yc / (-2 * yb), false);
    } else {
      final ys = yb * yb - 4 * ya * yc;
      if (ys >= 0) {
        consider((-yb + math.sqrt(ys)) / (2 * ya), false);
        consider((-yb - math.sqrt(ys)) / (2 * ya), false);
      }
    }
    return [minX, minY, maxX, maxY];
  }

  (Cubic, Cubic) split(double t) {
    final u = 1 - t;
    final p = pointOnCurve(t);
    return (
      Cubic(
        anchor0X,
        anchor0Y,
        anchor0X * u + control0X * t,
        anchor0Y * u + control0Y * t,
        anchor0X * (u * u) + control0X * (2 * u * t) + control1X * (t * t),
        anchor0Y * (u * u) + control0Y * (2 * u * t) + control1Y * (t * t),
        p.x,
        p.y,
      ),
      Cubic(
        p.x,
        p.y,
        control0X * (u * u) + control1X * (2 * u * t) + anchor1X * (t * t),
        control0Y * (u * u) + control1Y * (2 * u * t) + anchor1Y * (t * t),
        control1X * u + anchor1X * t,
        control1Y * u + anchor1Y * t,
        anchor1X,
        anchor1Y,
      ),
    );
  }

  Cubic reverse() => Cubic(anchor1X, anchor1Y, control1X, control1Y, control0X,
      control0Y, anchor0X, anchor0Y);

  Cubic transformed(PointTransformer f) {
    final out = Float64List(8);
    for (var i = 0; i < 8; i += 2) {
      final r = f(points[i], points[i + 1]);
      out[i] = r.x;
      out[i + 1] = r.y;
    }
    return Cubic.fromList(out);
  }

  Cubic withEnd(double x, double y) => Cubic(
      anchor0X, anchor0Y, control0X, control0Y, control1X, control1Y, x, y);

  static Cubic lerp(Cubic c1, Cubic c2, double progress) {
    final out = Float64List(8);
    for (var i = 0; i < 8; i++) {
      out[i] = interpolate(c1.points[i], c2.points[i], progress);
    }
    return Cubic.fromList(out);
  }

  static Cubic straightLine(double x0, double y0, double x1, double y1) =>
      Cubic(
        x0,
        y0,
        interpolate(x0, x1, 1 / 3),
        interpolate(y0, y1, 1 / 3),
        interpolate(x0, x1, 2 / 3),
        interpolate(y0, y1, 2 / 3),
        x1,
        y1,
      );

  static Cubic circularArc(double centerX, double centerY, double x0, double y0,
      double x1, double y1) {
    final p0d = directionVector(x0 - centerX, y0 - centerY);
    final p1d = directionVector(x1 - centerX, y1 - centerY);
    final rotatedP0 = p0d.rotate90();
    final rotatedP1 = p1d.rotate90();
    final clockwise = rotatedP0.dotXY(x1 - centerX, y1 - centerY) >= 0;
    final cosa = p0d.dot(p1d);
    if (cosa > 0.999) return straightLine(x0, y0, x1, y1);
    final k = distanceOf(x0 - centerX, y0 - centerY) *
        4 /
        3 *
        (math.sqrt(2 * (1 - cosa)) - math.sqrt(1 - cosa * cosa)) /
        (1 - cosa) *
        (clockwise ? 1 : -1);
    return Cubic(x0, y0, x0 + rotatedP0.x * k, y0 + rotatedP0.y * k,
        x1 - rotatedP1.x * k, y1 - rotatedP1.y * k, x1, y1);
  }

  static Cubic empty(double x0, double y0) =>
      Cubic(x0, y0, x0, y0, x0, y0, x0, y0);
}

/// A section of a polygon outline: an edge or a (convex / concave) corner.
class Feature {
  Feature._(this.cubics, {required this.isCorner, this.convex = false});

  factory Feature.edge(List<Cubic> cubics) =>
      Feature._(cubics, isCorner: false);
  factory Feature.corner(List<Cubic> cubics, {bool convex = true}) =>
      Feature._(cubics, isCorner: true, convex: convex);

  final List<Cubic> cubics;
  final bool isCorner;
  final bool convex;

  bool get isEdge => !isCorner;

  Feature transformed(PointTransformer f) =>
      Feature._(cubics.map((c) => c.transformed(f)).toList(growable: false),
          isCorner: isCorner, convex: convex);
}
