// Dart port of androidx.graphics.shapes (Utils.kt, Point.kt, CornerRounding.kt).
// Source: https://github.com/androidx/androidx/tree/androidx-main/graphics/graphics-shapes
// Licensed under the Apache License, Version 2.0.
import 'dart:math' as math;

/// An immutable 2D point / vector used by the shape engine.
class M3EPoint {
  /// Creates a point at ([x], [y]).
  const M3EPoint(this.x, this.y);

  /// Horizontal coordinate.
  final double x;

  /// Vertical coordinate.
  final double y;

  /// The origin.
  static const zero = M3EPoint(0, 0);

  /// Length of the vector.
  double get distance => math.sqrt(x * x + y * y);

  /// Squared length of the vector.
  double get distanceSquared => x * x + y * y;

  /// Dot product with [o].
  double dot(M3EPoint o) => x * o.x + y * o.y;

  /// Dot product with the vector ([ox], [oy]).
  double dotXY(double ox, double oy) => x * ox + y * oy;

  /// True when [o] is clockwise from this vector.
  bool clockwise(M3EPoint o) => x * o.y - y * o.x > 0;

  /// Unit vector in the same direction.
  M3EPoint get direction {
    final d = distance;
    assert(d > 0, "Can't get the direction of a 0-length vector");
    return this / d;
  }

  /// This vector rotated 90 degrees.
  M3EPoint rotate90() => M3EPoint(-y, x);

  /// The opposite vector.
  M3EPoint operator -() => M3EPoint(-x, -y);

  /// Vector sum.
  M3EPoint operator +(M3EPoint o) => M3EPoint(x + o.x, y + o.y);

  /// Vector difference.
  M3EPoint operator -(M3EPoint o) => M3EPoint(x - o.x, y - o.y);

  /// Scales the vector by [s].
  M3EPoint operator *(double s) => M3EPoint(x * s, y * s);

  /// Divides the vector by [s].
  M3EPoint operator /(double s) => M3EPoint(x / s, y / s);

  /// This point mapped through [f].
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
  /// Creates a rounding with a corner [radius] and [smoothing] (0..1).
  const CornerRounding({this.radius = 0, this.smoothing = 0});

  /// Corner radius, in the polygon's units.
  final double radius;

  /// 0 for a circular arc; up to 1 for a smoother, longer curve.
  final double smoothing;

  /// A sharp corner.
  static const unrounded = CornerRounding();
}

/// Distance below which two points are treated as equal.
const double distanceEpsilon = 1e-4;

/// Angle below which two angles are treated as equal.
const double angleEpsilon = 1e-6;

/// Length of the vector ([x], [y]).
double distanceOf(double x, double y) => math.sqrt(x * x + y * y);

/// Squared length of the vector ([x], [y]).
double distanceSquaredOf(double x, double y) => x * x + y * y;

/// Unit vector in the direction of ([x], [y]).
M3EPoint directionVector(double x, double y) {
  final d = distanceOf(x, y);
  assert(d > 0, 'Required distance greater than zero');
  return M3EPoint(x / d, y / d);
}

/// Unit vector at [angleRadians].
M3EPoint directionVectorAngle(double angleRadians) =>
    M3EPoint(math.cos(angleRadians), math.sin(angleRadians));

/// Converts polar coordinates to a point, offset by `center`.
M3EPoint radialToCartesian(double radius, double angleRadians,
        [M3EPoint center = M3EPoint.zero]) =>
    directionVectorAngle(angleRadians) * radius + center;

/// [x] squared.
double square(double x) => x * x;

/// Linear interpolation from [start] to [stop].
double interpolate(double start, double stop, double fraction) =>
    (1 - fraction) * start + fraction * stop;

/// Linear interpolation between points [a] and [b].
M3EPoint interpolatePoint(M3EPoint a, M3EPoint b, double f) =>
    M3EPoint(interpolate(a.x, b.x, f), interpolate(a.y, b.y, f));

/// Kotlin's `(num % mod + mod) % mod` with float remainder semantics.
double positiveModulo(double num, double mod) {
  final r = num.remainder(mod);
  return (r + mod).remainder(mod);
}

/// True when the turn at [current] is convex.
bool convex(M3EPoint previous, M3EPoint current, M3EPoint next) =>
    (current - previous).clockwise(next - current);

/// True when [progress] is between [from] and [to], wrapping at 1.
bool progressInRange(double progress, double from, double to) {
  if (to >= from) return progress >= from && progress <= to;
  return progress >= from || progress <= to;
}

/// Distance between two progress values on a 0..1 loop.
double progressDistance(double p1, double p2) {
  final d = (p1 - p2).abs();
  return math.min(d, 1 - d);
}
