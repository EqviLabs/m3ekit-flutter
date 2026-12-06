// Dart port of androidx.graphics.shapes.Morph, PolygonMeasure, FeatureMapping and FloatMapping.
// Licensed under the Apache License, Version 2.0.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'cubic.dart';
import 'geometry.dart';
import 'rounded_polygon.dart';

/// Interpolates between two [RoundedPolygon]s. Both ends have the same number of cubics,
/// so `asCubics(t)` is a plain linear interpolation of matched curve pairs.
class Morph {
  /// Creates a morph from [start] to [end]. Matching runs once, here.
  Morph(this.start, this.end) : _match = _matchPolygons(start, end);

  /// The shape at progress 0.
  final RoundedPolygon start;

  /// The shape at progress 1.
  final RoundedPolygon end;
  final List<(Cubic, Cubic)> _match;

  /// The outline at [progress] (0 = [start], 1 = [end]).
  List<Cubic> asCubics(double progress) {
    final out = <Cubic>[];
    Cubic? first;
    Cubic? last;
    for (final (a, b) in _match) {
      final cubic = Cubic.lerp(a, b, progress);
      first ??= cubic;
      if (last != null) out.add(last);
      last = cubic;
    }
    if (last != null && first != null) {
      out.add(last.withEnd(first.anchor0X, first.anchor0Y));
    }
    return out;
  }

  /// Writes the morph at [progress] into [path] (cleared first), scaled to [size] and centered.
  void toPath(double progress, ui.Path path, ui.Size size) {
    path.reset();
    final cubics = asCubics(progress);
    if (cubics.isEmpty) return;
    final sx = size.width, sy = size.height;
    path.moveTo(cubics.first.anchor0X * sx, cubics.first.anchor0Y * sy);
    for (final c in cubics) {
      path.cubicTo(c.control0X * sx, c.control0Y * sy, c.control1X * sx,
          c.control1Y * sy, c.anchor1X * sx, c.anchor1Y * sy);
    }
    path.close();
  }

  static List<(Cubic, Cubic)> _matchPolygons(
      RoundedPolygon p1, RoundedPolygon p2) {
    final measured1 = _MeasuredPolygon.measure(p1);
    final measured2 = _MeasuredPolygon.measure(p2);
    final mapper = _featureMapper(measured1.features, measured2.features);
    final cut = mapper.map(0);
    final bs1 = measured1;
    final bs2 = measured2.cutAndShift(cut);

    final ret = <(Cubic, Cubic)>[];
    var i1 = 0, i2 = 0;
    _MeasuredCubic? get(_MeasuredPolygon m, int i) =>
        i < m.cubics.length ? m.cubics[i] : null;
    var b1 = get(bs1, i1++);
    var b2 = get(bs2, i2++);
    while (b1 != null && b2 != null) {
      final c1 = b1, c2 = b2;
      final b1a = i1 == bs1.cubics.length ? 1.0 : c1.endOutlineProgress;
      final b2a = i2 == bs2.cubics.length
          ? 1.0
          : mapper.mapBack(positiveModulo(c2.endOutlineProgress + cut, 1));
      final minb = math.min(b1a, b2a);
      _MeasuredCubic seg1, seg2;
      _MeasuredCubic? newb1, newb2;
      if (b1a > minb + angleEpsilon) {
        (seg1, newb1) = c1.cutAtProgress(minb);
      } else {
        seg1 = c1;
        newb1 = get(bs1, i1++);
      }
      if (b2a > minb + angleEpsilon) {
        (seg2, newb2) =
            c2.cutAtProgress(positiveModulo(mapper.map(minb) - cut, 1));
      } else {
        seg2 = c2;
        newb2 = get(bs2, i2++);
      }
      ret.add((seg1.cubic, seg2.cubic));
      b1 = newb1;
      b2 = newb2;
    }
    assert(b1 == null && b2 == null,
        "Expected both Polygon's Cubic to be fully matched");
    return ret;
  }
}

class _MeasuredCubic {
  _MeasuredCubic(this.cubic, this.startOutlineProgress, this.endOutlineProgress)
      : measuredSize = _LengthMeasurer.measureCubic(cubic);

  final Cubic cubic;
  double startOutlineProgress;
  double endOutlineProgress;
  final double measuredSize;

  (_MeasuredCubic, _MeasuredCubic) cutAtProgress(double cutOutlineProgress) {
    final bounded = cutOutlineProgress
        .clamp(startOutlineProgress, endOutlineProgress)
        .toDouble();
    final size = endOutlineProgress - startOutlineProgress;
    final relative = (bounded - startOutlineProgress) / size;
    final t = _LengthMeasurer.findCubicCutPoint(cubic, relative * measuredSize);
    final (a, b) = cubic.split(t);
    return (
      _MeasuredCubic(a, startOutlineProgress, bounded),
      _MeasuredCubic(b, bounded, endOutlineProgress)
    );
  }
}

class _ProgressableFeature {
  const _ProgressableFeature(this.progress, this.feature);
  final double progress;
  final Feature feature;
}

class _MeasuredPolygon {
  _MeasuredPolygon(
      this.features, List<Cubic> cubics, List<double> outlineProgress)
      : cubics = [] {
    assert(outlineProgress.length == cubics.length + 1);
    var start = 0.0;
    for (var i = 0; i < cubics.length; i++) {
      if (outlineProgress[i + 1] - outlineProgress[i] > distanceEpsilon) {
        this
            .cubics
            .add(_MeasuredCubic(cubics[i], start, outlineProgress[i + 1]));
        start = outlineProgress[i + 1];
      }
    }
    this.cubics.last.endOutlineProgress = 1;
  }

  final List<_MeasuredCubic> cubics;
  final List<_ProgressableFeature> features;

  _MeasuredPolygon cutAndShift(double cuttingPoint) {
    if (cuttingPoint < distanceEpsilon) return this;
    final targetIndex = cubics.indexWhere((c) =>
        cuttingPoint >= c.startOutlineProgress &&
        cuttingPoint <= c.endOutlineProgress);
    final (b1, b2) = cubics[targetIndex].cutAtProgress(cuttingPoint);
    final retCubics = <Cubic>[b2.cubic];
    for (var i = 1; i < cubics.length; i++) {
      retCubics.add(cubics[(i + targetIndex) % cubics.length].cubic);
    }
    retCubics.add(b1.cubic);
    final retOutline = <double>[];
    for (var index = 0; index < cubics.length + 2; index++) {
      if (index == 0) {
        retOutline.add(0);
      } else if (index == cubics.length + 1) {
        retOutline.add(1);
      } else {
        final ci = (targetIndex + index - 1) % cubics.length;
        retOutline.add(
            positiveModulo(cubics[ci].endOutlineProgress - cuttingPoint, 1));
      }
    }
    final newFeatures = features
        .map((f) => _ProgressableFeature(
            positiveModulo(f.progress - cuttingPoint, 1), f.feature))
        .toList();
    return _MeasuredPolygon(newFeatures, retCubics, retOutline);
  }

  static _MeasuredPolygon measure(RoundedPolygon polygon) {
    final cubics = <Cubic>[];
    final featureToCubic = <(Feature, int)>[];
    for (final feature in polygon.features) {
      for (var ci = 0; ci < feature.cubics.length; ci++) {
        if (feature.isCorner && ci == feature.cubics.length ~/ 2) {
          featureToCubic.add((feature, cubics.length));
        }
        cubics.add(feature.cubics[ci]);
      }
    }
    final measures = <double>[0];
    for (final c in cubics) {
      measures.add(measures.last + _LengthMeasurer.measureCubic(c));
    }
    final total = measures.last;
    final outline = measures.map((m) => m / total).toList();
    final features = [
      for (final (f, ix) in featureToCubic)
        _ProgressableFeature(
            positiveModulo((outline[ix] + outline[ix + 1]) / 2, 1), f),
    ];
    return _MeasuredPolygon(features, cubics, outline);
  }
}

class _LengthMeasurer {
  static const _segments = 3;

  static double measureCubic(Cubic c) => _closest(c, double.infinity).$2;
  static double findCubicCutPoint(Cubic c, double m) => _closest(c, m).$1;

  static (double, double) _closest(Cubic cubic, double threshold) {
    var total = 0.0;
    var remainder = threshold;
    var prev = M3EPoint(cubic.anchor0X, cubic.anchor0Y);
    for (var i = 1; i <= _segments; i++) {
      final progress = i / _segments;
      final point = cubic.pointOnCurve(progress);
      final segment = (point - prev).distance;
      if (segment >= remainder) {
        return (progress - (1.0 - remainder / segment) / _segments, threshold);
      }
      remainder -= segment;
      total += segment;
      prev = point;
    }
    return (1.0, total);
  }
}

class _DoubleMapper {
  _DoubleMapper(List<(double, double)> mappings)
      : _source = [for (final m in mappings) m.$1],
        _target = [for (final m in mappings) m.$2];

  final List<double> _source;
  final List<double> _target;

  double map(double x) => _linearMap(_source, _target, x);
  double mapBack(double x) => _linearMap(_target, _source, x);

  static double _linearMap(List<double> xs, List<double> ys, double x) {
    var start = 0;
    for (var i = 0; i < xs.length; i++) {
      if (progressInRange(x, xs[i], xs[(i + 1) % xs.length])) {
        start = i;
        break;
      }
    }
    final end = (start + 1) % xs.length;
    final sizeX = positiveModulo(xs[end] - xs[start], 1);
    final sizeY = positiveModulo(ys[end] - ys[start], 1);
    final pos = sizeX < 0.001 ? 0.5 : positiveModulo(x - xs[start], 1) / sizeX;
    return positiveModulo(ys[start] + sizeY * pos, 1);
  }
}

M3EPoint _representative(Feature f) => M3EPoint(
      (f.cubics.first.anchor0X + f.cubics.last.anchor1X) / 2,
      (f.cubics.first.anchor0Y + f.cubics.last.anchor1Y) / 2,
    );

double _featureDistSquared(Feature f1, Feature f2) {
  if (f1.isCorner && f2.isCorner && f1.convex != f2.convex) {
    return double.maxFinite;
  }
  return (_representative(f1) - _representative(f2)).distanceSquared;
}

class _DistanceVertex {
  const _DistanceVertex(this.distance, this.i1, this.f1, this.i2, this.f2);
  final double distance;
  final int i1, i2;
  final _ProgressableFeature f1, f2;
}

_DoubleMapper _featureMapper(List<_ProgressableFeature> features1,
    List<_ProgressableFeature> features2) {
  final list = <_DistanceVertex>[];
  for (var i1 = 0; i1 < features1.length; i1++) {
    if (!features1[i1].feature.isCorner) continue;
    for (var i2 = 0; i2 < features2.length; i2++) {
      if (!features2[i2].feature.isCorner) continue;
      final d =
          _featureDistSquared(features1[i1].feature, features2[i2].feature);
      if (d != double.maxFinite) {
        list.add(_DistanceVertex(d, i1, features1[i1], i2, features2[i2]));
      }
    }
  }
  // Stable sort by distance (Kotlin's sortedBy is stable).
  final indexed = list.asMap().entries.toList()
    ..sort((a, b) => a.value.distance == b.value.distance
        ? a.key.compareTo(b.key)
        : a.value.distance.compareTo(b.value.distance));
  final sorted = [for (final e in indexed) e.value];

  List<(double, double)> mapping;
  if (sorted.isEmpty) {
    mapping = [(0, 0), (0.5, 0.5)];
  } else if (sorted.length == 1) {
    final f1 = sorted[0].f1.progress, f2 = sorted[0].f2.progress;
    mapping = [(f1, f2), ((f1 + 0.5).remainder(1), (f2 + 0.5).remainder(1))];
  } else {
    final m = <(double, double)>[];
    final usedF1 = <int>{}, usedF2 = <int>{};
    for (final dv in sorted) {
      if (usedF1.contains(dv.i1) || usedF2.contains(dv.i2)) continue;
      var lo = 0, hi = m.length - 1;
      while (lo <= hi) {
        final mid = (lo + hi) >> 1;
        if (m[mid].$1 < dv.f1.progress) {
          lo = mid + 1;
        } else if (m[mid].$1 > dv.f1.progress) {
          hi = mid - 1;
        } else {
          break;
        }
      }
      final insertionIndex = lo;
      final n = m.length;
      if (n >= 1) {
        final before = m[(insertionIndex + n - 1) % n];
        final after = m[insertionIndex % n];
        if (progressDistance(dv.f1.progress, before.$1) < distanceEpsilon ||
            progressDistance(dv.f1.progress, after.$1) < distanceEpsilon ||
            progressDistance(dv.f2.progress, before.$2) < distanceEpsilon ||
            progressDistance(dv.f2.progress, after.$2) < distanceEpsilon) {
          continue;
        }
        if (n > 1 && !progressInRange(dv.f2.progress, before.$2, after.$2)) {
          continue;
        }
      }
      m.insert(insertionIndex, (dv.f1.progress, dv.f2.progress));
      usedF1.add(dv.i1);
      usedF2.add(dv.i2);
    }
    mapping = m;
  }
  return _DoubleMapper(mapping);
}
