// Dart port of androidx.graphics.shapes.RoundedPolygon (+ Shapes.kt factories).
// Licensed under the Apache License, Version 2.0.
import 'dart:math' as math;

import 'cubic.dart';
import 'geometry.dart';

/// A polygon with optionally rounded corners, built from cubic curves.
class RoundedPolygon {
  RoundedPolygon._(this.features, this.center)
      : cubics = _buildCubics(features, center);

  /// The edges and corners of the outline.
  final List<Feature> features;

  /// The center point.
  final M3EPoint center;

  /// The outline as a closed list of cubics.
  final List<Cubic> cubics;

  /// X of the center.
  double get centerX => center.x;

  /// Y of the center.
  double get centerY => center.y;

  static List<Cubic> _buildCubics(List<Feature> features, M3EPoint center) {
    final out = <Cubic>[];
    Cubic? firstCubic;
    Cubic? lastCubic;
    List<Cubic>? splitStart;
    List<Cubic>? splitEnd;
    if (features.isNotEmpty && features[0].cubics.length == 3) {
      final (start, end) = features[0].cubics[1].split(0.5);
      splitStart = [features[0].cubics[0], start];
      splitEnd = [end, features[0].cubics[2]];
    }
    for (var i = 0; i <= features.length; i++) {
      final List<Cubic> featureCubics;
      if (i == 0 && splitEnd != null) {
        featureCubics = splitEnd;
      } else if (i == features.length) {
        if (splitStart == null) break;
        featureCubics = splitStart;
      } else {
        featureCubics = features[i].cubics;
      }
      for (final cubic in featureCubics) {
        if (!cubic.zeroLength()) {
          if (lastCubic != null) out.add(lastCubic);
          lastCubic = cubic;
          firstCubic ??= cubic;
        } else if (lastCubic != null) {
          lastCubic = lastCubic.withEnd(cubic.anchor1X, cubic.anchor1Y);
        }
      }
    }
    if (lastCubic != null && firstCubic != null) {
      out.add(lastCubic.withEnd(firstCubic.anchor0X, firstCubic.anchor0Y));
    } else {
      out.add(Cubic.empty(center.x, center.y));
    }
    return out;
  }

  /// This polygon with every point mapped through [f].
  RoundedPolygon transformed(PointTransformer f) => RoundedPolygon._(
      features.map((e) => e.transformed(f)).toList(growable: false),
      center.transformed(f));

  /// Rotates by [degrees] around the origin.
  RoundedPolygon rotated(double degrees) {
    final a = degrees * math.pi / 180;
    final c = math.cos(a), s = math.sin(a);
    return transformed((x, y) => M3EPoint(x * c - y * s, x * s + y * c));
  }

  /// This polygon scaled by [sx] and [sy].
  RoundedPolygon scaled(double sx, double sy) =>
      transformed((x, y) => M3EPoint(x * sx, y * sy));

  /// Fits the polygon into the [0, 1] square, keeping its aspect ratio.
  RoundedPolygon normalized() {
    final b = calculateBounds();
    final width = b[2] - b[0];
    final height = b[3] - b[1];
    final side = math.max(width, height);
    final offsetX = (side - width) / 2 - b[0];
    final offsetY = (side - height) / 2 - b[1];
    return transformed(
        (x, y) => M3EPoint((x + offsetX) / side, (y + offsetY) / side));
  }

  /// Bounds as `[left, top, right, bottom]`. [approximate] is faster but may be slightly larger.
  List<double> calculateBounds({bool approximate = true}) {
    var minX = double.maxFinite, minY = double.maxFinite;
    var maxX = double.minPositive, maxY = double.minPositive;
    for (final cubic in cubics) {
      final b = cubic.calculateBounds(approximate: approximate);
      minX = math.min(minX, b[0]);
      minY = math.min(minY, b[1]);
      maxX = math.max(maxX, b[2]);
      maxY = math.max(maxY, b[3]);
    }
    return [minX, minY, maxX, maxY];
  }

  // MARK: factories

  /// A regular polygon with [numVertices] vertices on a circle of [radius].
  factory RoundedPolygon.regular(int numVertices,
      {double radius = 1,
      double centerX = 0,
      double centerY = 0,
      CornerRounding rounding = CornerRounding.unrounded,
      List<CornerRounding>? perVertexRounding}) {
    return RoundedPolygon.fromVertices(
        _verticesFromNumVerts(numVertices, radius, centerX, centerY),
        rounding: rounding,
        perVertexRounding: perVertexRounding,
        centerX: centerX,
        centerY: centerY);
  }

  /// Marks a center that is computed from the vertices.
  static const double unsetCenter = -double.maxFinite;

  /// A polygon from a flat `[x0, y0, x1, y1, ...]` list of [vertices].
  factory RoundedPolygon.fromVertices(List<double> vertices,
      {CornerRounding rounding = CornerRounding.unrounded,
      List<CornerRounding>? perVertexRounding,
      double centerX = unsetCenter,
      double centerY = unsetCenter}) {
    assert(vertices.length >= 6, 'Polygons must have at least 3 vertices');
    assert(vertices.length.isEven, 'The vertices array should have even size');
    assert(perVertexRounding == null ||
        perVertexRounding.length * 2 == vertices.length);
    final n = vertices.length ~/ 2;
    final roundedCorners = <_RoundedCorner>[
      for (var i = 0; i < n; i++)
        _RoundedCorner(
          M3EPoint(vertices[((i + n - 1) % n) * 2],
              vertices[((i + n - 1) % n) * 2 + 1]),
          M3EPoint(vertices[i * 2], vertices[i * 2 + 1]),
          M3EPoint(
              vertices[((i + 1) % n) * 2], vertices[((i + 1) % n) * 2 + 1]),
          perVertexRounding?[i] ?? rounding,
        ),
    ];

    final cutAdjusts = List<(double, double)>.generate(n, (ix) {
      final expectedRoundCut = roundedCorners[ix].expectedRoundCut +
          roundedCorners[(ix + 1) % n].expectedRoundCut;
      final expectedCut = roundedCorners[ix].expectedCut +
          roundedCorners[(ix + 1) % n].expectedCut;
      final vtxX = vertices[ix * 2], vtxY = vertices[ix * 2 + 1];
      final nextVtxX = vertices[((ix + 1) % n) * 2],
          nextVtxY = vertices[((ix + 1) % n) * 2 + 1];
      final sideSize = distanceOf(vtxX - nextVtxX, vtxY - nextVtxY);
      if (expectedRoundCut > sideSize) {
        return (sideSize / expectedRoundCut, 0.0);
      }
      if (expectedCut > sideSize) {
        return (
          1.0,
          (sideSize - expectedRoundCut) / (expectedCut - expectedRoundCut)
        );
      }
      return (1.0, 1.0);
    });

    final corners = <List<Cubic>>[];
    for (var i = 0; i < n; i++) {
      final allowedCuts = <double>[];
      for (var delta = 0; delta <= 1; delta++) {
        final (roundCutRatio, cutRatio) = cutAdjusts[(i + n - 1 + delta) % n];
        allowedCuts.add(roundedCorners[i].expectedRoundCut * roundCutRatio +
            (roundedCorners[i].expectedCut -
                    roundedCorners[i].expectedRoundCut) *
                cutRatio);
      }
      corners.add(roundedCorners[i].getCubics(allowedCuts[0], allowedCuts[1]));
    }

    final features = <Feature>[];
    for (var i = 0; i < n; i++) {
      final prev = (i + n - 1) % n, next = (i + 1) % n;
      final curr = M3EPoint(vertices[i * 2], vertices[i * 2 + 1]);
      final prevP = M3EPoint(vertices[prev * 2], vertices[prev * 2 + 1]);
      final nextP = M3EPoint(vertices[next * 2], vertices[next * 2 + 1]);
      features
          .add(Feature.corner(corners[i], convex: convex(prevP, curr, nextP)));
      final last = corners[i].last, first = corners[next].first;
      features.add(Feature.edge([
        Cubic.straightLine(
            last.anchor1X, last.anchor1Y, first.anchor0X, first.anchor0Y)
      ]));
    }
    final c = (centerX == unsetCenter || centerY == unsetCenter)
        ? _calculateCenter(vertices)
        : M3EPoint(centerX, centerY);
    return RoundedPolygon._(features, c);
  }

  static M3EPoint _calculateCenter(List<double> v) {
    var cx = 0.0, cy = 0.0;
    for (var i = 0; i < v.length; i += 2) {
      cx += v[i];
      cy += v[i + 1];
    }
    final n = v.length / 2;
    return M3EPoint(cx / n, cy / n);
  }

  static List<double> _verticesFromNumVerts(
      int numVertices, double radius, double centerX, double centerY) {
    final result = <double>[];
    for (var i = 0; i < numVertices; i++) {
      final v = radialToCartesian(radius, math.pi / numVertices * 2 * i) +
          M3EPoint(centerX, centerY);
      result
        ..add(v.x)
        ..add(v.y);
    }
    return result;
  }

  /// A circle approximated with [numVertices] rounded vertices.
  factory RoundedPolygon.circle(
      {int numVertices = 8,
      double radius = 1,
      double centerX = 0,
      double centerY = 0}) {
    assert(numVertices >= 3);
    final theta = math.pi / numVertices;
    return RoundedPolygon.regular(numVertices,
        radius: radius / math.cos(theta),
        centerX: centerX,
        centerY: centerY,
        rounding: CornerRounding(radius: radius));
  }

  /// A rectangle of [width] x [height] with optional rounded corners.
  factory RoundedPolygon.rectangle(
      {double width = 2,
      double height = 2,
      CornerRounding rounding = CornerRounding.unrounded,
      List<CornerRounding>? perVertexRounding,
      double centerX = 0,
      double centerY = 0}) {
    final left = centerX - width / 2, top = centerY - height / 2;
    final right = centerX + width / 2, bottom = centerY + height / 2;
    return RoundedPolygon.fromVertices(
        [right, bottom, left, bottom, left, top, right, top],
        rounding: rounding,
        perVertexRounding: perVertexRounding,
        centerX: centerX,
        centerY: centerY);
  }

  /// A star with [numVerticesPerRadius] outer points and the same number of inner points.
  factory RoundedPolygon.star(int numVerticesPerRadius,
      {double radius = 1,
      double innerRadius = 0.5,
      CornerRounding rounding = CornerRounding.unrounded,
      CornerRounding? innerRounding,
      List<CornerRounding>? perVertexRounding,
      double centerX = 0,
      double centerY = 0}) {
    assert(radius > 0 && innerRadius > 0 && innerRadius < radius);
    var pvr = perVertexRounding;
    if (pvr == null && innerRounding != null) {
      pvr = [
        for (var i = 0; i < numVerticesPerRadius; i++) ...[
          rounding,
          innerRounding
        ]
      ];
    }
    final verts = <double>[];
    for (var i = 0; i < numVerticesPerRadius; i++) {
      var v = radialToCartesian(radius, math.pi / numVerticesPerRadius * 2 * i);
      verts
        ..add(v.x + centerX)
        ..add(v.y + centerY);
      v = radialToCartesian(
          innerRadius, math.pi / numVerticesPerRadius * (2 * i + 1));
      verts
        ..add(v.x + centerX)
        ..add(v.y + centerY);
    }
    return RoundedPolygon.fromVertices(verts,
        rounding: rounding,
        perVertexRounding: pvr,
        centerX: centerX,
        centerY: centerY);
  }
}

class _RoundedCorner {
  _RoundedCorner(this.p0, this.p1, this.p2, CornerRounding? rounding) {
    final v01 = p0 - p1, v21 = p2 - p1;
    final d01 = v01.distance, d21 = v21.distance;
    if (d01 > 0 && d21 > 0) {
      d1 = v01 / d01;
      d2 = v21 / d21;
      cornerRadius = rounding?.radius ?? 0;
      smoothing = rounding?.smoothing ?? 0;
      cosAngle = d1.dot(d2);
      sinAngle = math.sqrt(1 - square(cosAngle));
      expectedRoundCut =
          sinAngle > 1e-3 ? cornerRadius * (cosAngle + 1) / sinAngle : 0;
    } else {
      d1 = M3EPoint.zero;
      d2 = M3EPoint.zero;
      cornerRadius = 0;
      smoothing = 0;
      cosAngle = 0;
      sinAngle = 0;
      expectedRoundCut = 0;
    }
  }

  final M3EPoint p0, p1, p2;
  late final M3EPoint d1, d2;
  late final double cornerRadius,
      smoothing,
      cosAngle,
      sinAngle,
      expectedRoundCut;
  M3EPoint center = M3EPoint.zero;

  double get expectedCut => (1 + smoothing) * expectedRoundCut;

  List<Cubic> getCubics(double allowedCut0, double allowedCut1) {
    final allowedCut = math.min(allowedCut0, allowedCut1);
    if (expectedRoundCut < distanceEpsilon ||
        allowedCut < distanceEpsilon ||
        cornerRadius < distanceEpsilon) {
      center = p1;
      return [Cubic.straightLine(p1.x, p1.y, p1.x, p1.y)];
    }
    final actualRoundCut = math.min(allowedCut, expectedRoundCut);
    final s0 = _actualSmoothing(allowedCut0);
    final s1 = _actualSmoothing(allowedCut1);
    final actualR = cornerRadius * actualRoundCut / expectedRoundCut;
    final centerDistance = math.sqrt(square(actualR) + square(actualRoundCut));
    center = p1 + ((d1 + d2) / 2).direction * centerDistance;
    final ci0 = p1 + d1 * actualRoundCut;
    final ci2 = p1 + d2 * actualRoundCut;
    final flanking0 =
        _flankingCurve(actualRoundCut, s0, p1, p0, ci0, ci2, center, actualR);
    final flanking2 =
        _flankingCurve(actualRoundCut, s1, p1, p2, ci2, ci0, center, actualR)
            .reverse();
    return [
      flanking0,
      Cubic.circularArc(center.x, center.y, flanking0.anchor1X,
          flanking0.anchor1Y, flanking2.anchor0X, flanking2.anchor0Y),
      flanking2,
    ];
  }

  double _actualSmoothing(double allowedCut) {
    if (allowedCut > expectedCut) return smoothing;
    if (allowedCut > expectedRoundCut) {
      return smoothing *
          (allowedCut - expectedRoundCut) /
          (expectedCut - expectedRoundCut);
    }
    return 0;
  }

  Cubic _flankingCurve(
      double actualRoundCut,
      double smoothingValue,
      M3EPoint corner,
      M3EPoint sideStart,
      M3EPoint circleSegmentIntersection,
      M3EPoint otherCircleSegmentIntersection,
      M3EPoint circleCenter,
      double actualR) {
    final sideDirection = (sideStart - corner).direction;
    final curveStart =
        corner + sideDirection * actualRoundCut * (1 + smoothingValue);
    final p = interpolatePoint(
        circleSegmentIntersection,
        (circleSegmentIntersection + otherCircleSegmentIntersection) / 2,
        smoothingValue);
    final curveEnd = circleCenter +
        directionVector(p.x - circleCenter.x, p.y - circleCenter.y) * actualR;
    final circleTangent = (curveEnd - circleCenter).rotate90();
    final anchorEnd =
        _lineIntersection(sideStart, sideDirection, curveEnd, circleTangent) ??
            circleSegmentIntersection;
    final anchorStart = (curveStart + anchorEnd * 2) / 3;
    return Cubic.fromPoints(curveStart, anchorStart, anchorEnd, curveEnd);
  }

  M3EPoint? _lineIntersection(
      M3EPoint p0, M3EPoint d0, M3EPoint p1, M3EPoint d1) {
    final rotatedD1 = d1.rotate90();
    final den = d0.dot(rotatedD1);
    if (den.abs() < distanceEpsilon) return null;
    final num = (p1 - p0).dot(rotatedD1);
    if (den.abs() < distanceEpsilon * num.abs()) return null;
    return p0 + d0 * (num / den);
  }
}
