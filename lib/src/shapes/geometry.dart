// Dart port of androidx.graphics.shapes (Utils.kt, Point.kt, CornerRounding.kt).
// Source: https://github.com/androidx/androidx/tree/androidx-main/graphics/graphics-shapes
// Licensed under the Apache License, Version 2.0.
import 'dart:math' as math;

/// An immutable 2D point / vector used by the shape engine.
class M3EPoint {
  const M3EPoint(this.x, this.y);

  final double x;
  final double y;

  static const zero = M3EPoint(0, 0);

  double get distance => math.sqrt(x * x + y * y);
  double get distanceSquared => x * x + y * y;

  double dot(M3EPoint o) => x * o.x + y * o.y;
  double dotXY(double ox, double oy) => x * ox + y * oy;

  /// True when [o] is clockwise from this vector.
  bool clockwise(M3EPoint o) => x * o.y - y * o.x > 0;

  M3EPoint get direction {
    final d = distance;
    assert(d > 0, "Can't get the direction of a 0-length vector");
    return this / d;
  }

  M3EPoint rotate90() => M3EPoint(-y, x);

  M3EPoint operator -() => M3EPoint(-x, -y);
  M3EPoint operator +(M3EPoint o) => M3EPoint(x + o.x, y + o.y);
  M3EPoint operator -(M3EPoint o) => M3EPoint(x - o.x, y - o.y);
  M3EPoint operator *(double s) => M3EPoint(x * s, y * s);
  M3EPoint operator /(double s) => M3EPoint(x / s, y / s);

  M3EPoint transformed(PointTransformer f) => f(x, y);

  @override
  bool operator ==(Object other) =>
      other is M3EPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Maps a point to a new point.
typedef PointTransformer = M3EPoint Function(double x, double y);

/// Corner rounding of a polygon vertex.
class CornerRounding {
  const CornerRounding({this.radius = 0, this.smoothing = 0});

  final double radius;
  final double smoothing;

  static const unrounded = CornerRounding();
}

const double distanceEpsilon = 1e-4;
const double angleEpsilon = 1e-6;

double distanceOf(double x, double y) => math.sqrt(x * x + y * y);
double distanceSquaredOf(double x, double y) => x * x + y * y;

M3EPoint directionVector(double x, double y) {
  final d = distanceOf(x, y);
  assert(d > 0, 'Required distance greater than zero');
  return M3EPoint(x / d, y / d);
}

M3EPoint directionVectorAngle(double angleRadians) =>
    M3EPoint(math.cos(angleRadians), math.sin(angleRadians));

M3EPoint radialToCartesian(double radius, double angleRadians,
        [M3EPoint center = M3EPoint.zero]) =>
    directionVectorAngle(angleRadians) * radius + center;

double square(double x) => x * x;

double interpolate(double start, double stop, double fraction) =>
    (1 - fraction) * start + fraction * stop;

M3EPoint interpolatePoint(M3EPoint a, M3EPoint b, double f) =>
    M3EPoint(interpolate(a.x, b.x, f), interpolate(a.y, b.y, f));

/// Kotlin's `(num % mod + mod) % mod` with float remainder semantics.
double positiveModulo(double num, double mod) {
  final r = num.remainder(mod);
  return (r + mod).remainder(mod);
}

bool convex(M3EPoint previous, M3EPoint current, M3EPoint next) =>
    (current - previous).clockwise(next - current);

bool progressInRange(double progress, double from, double to) {
  if (to >= from) return progress >= from && progress <= to;
  return progress >= from || progress <= to;
}

double progressDistance(double p1, double p2) {
  final d = (p1 - p2).abs();
  return math.min(d, 1 - d);
}
