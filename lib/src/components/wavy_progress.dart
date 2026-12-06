import 'dart:math' as math;
import 'dart:ui' as ui;

// Keep the SDK Material types for Flutter 3.27 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Material 3 Expressive linear wavy progress indicator.
///
/// ```dart
/// M3ELinearWavyProgressIndicator(progress: 0.6)
/// const M3ELinearWavyProgressIndicator()            // indeterminate
/// M3ELinearWavyProgressIndicator(progress: 0.6, flat: true)
/// ```
class M3ELinearWavyProgressIndicator extends StatelessWidget {
  /// Creates a linear wavy progress indicator.
  const M3ELinearWavyProgressIndicator({
    super.key,
    this.progress,
    this.color,
    this.trackColor,
    this.amplitude,
    this.wavelength,
    this.waveSpeed,
    this.thickness = 4,
    this.trackThickness = 4,
    this.gapSize = 4,
    this.showStopIndicator = true,
    this.flat = false,
  });

  /// 0..1 for determinate, null for indeterminate.
  final double? progress;

  /// Indicator color. Defaults to `colorScheme.primary`.
  final Color? color;

  /// Track color. Defaults to `colorScheme.secondaryContainer`.
  final Color? trackColor;

  /// 0..1 wave height multiplier. Defaults to 1 (0 near 0% and 100%, like Compose).
  final double? amplitude;

  /// Wavelength in logical pixels. Defaults to 40 (determinate) / 20 (indeterminate).
  final double? wavelength;

  /// Logical pixels per second the wave travels. Defaults to one wavelength per second; 0 stops it.
  final double? waveSpeed;

  /// Stroke width of the indicator in logical pixels.
  final double thickness;

  /// Stroke width of the track in logical pixels.
  final double trackThickness;

  /// Gap between the indicator and the track in logical pixels.
  final double gapSize;

  /// Shows a dot at the end of the track (determinate only).
  final bool showStopIndicator;

  /// Draws a straight line instead of a wave.
  final bool flat;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: math.max(thickness, trackThickness) +
            2 * _WavyTokens.linearAmplitude +
            2,
        child: _WavyProgress(
          config: _WavyConfig(
              false,
              progress,
              color,
              trackColor,
              amplitude,
              wavelength,
              waveSpeed,
              thickness,
              trackThickness,
              gapSize,
              showStopIndicator,
              flat),
        ),
      );
}

/// Material 3 Expressive circular wavy progress indicator.
class M3ECircularWavyProgressIndicator extends StatelessWidget {
  /// Creates a circular wavy progress indicator.
  const M3ECircularWavyProgressIndicator({
    super.key,
    this.progress,
    this.size = 48,
    this.color,
    this.trackColor,
    this.amplitude,
    this.wavelength,
    this.waveSpeed,
    this.thickness = 4,
    this.trackThickness = 4,
    this.gapSize = 4,
    this.flat = false,
  });

  /// 0..1 for determinate, null for indeterminate.
  final double? progress;

  /// Diameter in logical pixels. Defaults to 48.
  final double size;

  /// Indicator color. Defaults to `colorScheme.primary`.
  final Color? color;

  /// Track color. Defaults to `colorScheme.secondaryContainer`.
  final Color? trackColor;

  /// 0..1 wave height multiplier. Defaults to 1.
  final double? amplitude;

  /// Wavelength in logical pixels along the circle.
  final double? wavelength;

  /// Logical pixels per second the wave travels; 0 stops it.
  final double? waveSpeed;

  /// Stroke width of the indicator in logical pixels.
  final double thickness;

  /// Stroke width of the track in logical pixels.
  final double trackThickness;

  /// Gap between the indicator and the track in logical pixels.
  final double gapSize;

  /// Draws a plain arc instead of a wave.
  final bool flat;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: _WavyProgress(
          config: _WavyConfig(
              true,
              progress,
              color,
              trackColor,
              amplitude,
              wavelength,
              waveSpeed,
              thickness,
              trackThickness,
              gapSize,
              false,
              flat),
        ),
      );
}

abstract final class _WavyTokens {
  static const linearAmplitude = 3.0;
  static const linearDeterminateWavelength = 40.0;
  static const linearIndeterminateWavelength = 20.0;
  static const circularAmplitude = 1.6;
  static const circularWavelength = 15.0;
  static const stopSize = 4.0;
  static const progressDuration = 0.5;
  static const amplitudeDuration = 0.5;
}

@immutable
class _WavyConfig {
  const _WavyConfig(
      this.circular,
      this.progress,
      this.color,
      this.trackColor,
      this.amplitude,
      this.wavelength,
      this.waveSpeed,
      this.thickness,
      this.trackThickness,
      this.gapSize,
      this.showStopIndicator,
      this.flat);

  final bool circular;
  final double? progress;
  final Color? color;
  final Color? trackColor;
  final double? amplitude;
  final double? wavelength;
  final double? waveSpeed;
  final double thickness;
  final double trackThickness;
  final double gapSize;
  final bool showStopIndicator;
  final bool flat;

  bool get determinate => progress != null;
}

class _WavyProgress extends StatefulWidget {
  const _WavyProgress({required this.config});

  final _WavyConfig config;

  @override
  State<_WavyProgress> createState() => _WavyProgressState();
}

/// Drives the painter with a raw [Ticker] that runs only while something moves: an indeterminate
/// indicator, a travelling wave, or a progress/amplitude transition. A static bar costs nothing.
class _WavyProgressState extends State<_WavyProgress>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<double> _time = ValueNotifier(0); // seconds since start
  double _elapsedBeforeStart = 0;

  double _progressFrom = 0, _progressTo = 0, _progressStart = -1e9;
  double _ampFrom = 0, _ampTo = 0, _ampStart = -1e9;

  _WavyConfig get c => widget.config;

  double _targetAmplitude(double p) {
    if (c.flat) return 0;
    if (c.amplitude != null) return c.amplitude!;
    if (!c.determinate) return 1;
    return (p <= 0.1 || p >= 0.95) ? 0 : 1;
  }

  @override
  void initState() {
    super.initState();
    final p = (c.progress ?? 0).clamp(0.0, 1.0);
    _progressFrom = _progressTo = p;
    _ampFrom = _ampTo = _targetAmplitude(p);
  }

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncTicker();
  }

  @override
  void didUpdateWidget(_WavyProgress old) {
    super.didUpdateWidget(old);
    final now = _time.value;
    final p = (c.progress ?? 0).clamp(0.0, 1.0);
    if (p != _progressTo) {
      _progressFrom = currentProgress(now);
      _progressTo = p;
      _progressStart = now;
    }
    final a = _targetAmplitude(p);
    if (a != _ampTo) {
      _ampFrom = currentAmplitude(now);
      _ampTo = a;
      _ampStart = now;
    }
    _syncTicker();
  }

  double currentProgress(double t) {
    final f =
        ((t - _progressStart) / _WavyTokens.progressDuration).clamp(0.0, 1.0);
    return _progressFrom + (_progressTo - _progressFrom) * f;
  }

  double currentAmplitude(double t) {
    final f = ((t - _ampStart) / _WavyTokens.amplitudeDuration).clamp(0.0, 1.0);
    final eased = _ampTo > _ampFrom
        ? Curves.easeInOutCubicEmphasized.transform(f)
        : Curves.easeInCubic.transform(f);
    return _ampFrom + (_ampTo - _ampFrom) * eased;
  }

  bool _isMoving(double t) {
    if (!c.determinate) return true;
    if (t - _progressStart < _WavyTokens.progressDuration ||
        t - _ampStart < _WavyTokens.amplitudeDuration) {
      return true;
    }
    return !_reduceMotion && c.waveSpeed != 0 && currentAmplitude(t) > 0;
  }

  void _syncTicker() {
    final moving = _isMoving(_time.value);
    if (moving && !_ticker.isActive) {
      _elapsedBeforeStart = _time.value;
      _ticker.start();
    } else if (!moving && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    _time.value = _elapsedBeforeStart + elapsed.inMicroseconds / 1e6;
    if (!_isMoving(_time.value)) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = _reduceMotion;
    return Semantics(
      label: 'Progress',
      value: c.progress == null
          ? 'In progress'
          : '${(c.progress!.clamp(0, 1) * 100).round()}%',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _WavyPainter(this, _time, c, c.color ?? scheme.primary,
              c.trackColor ?? scheme.secondaryContainer, reduceMotion),
        ),
      ),
    );
  }
}

class _WavyPainter extends CustomPainter {
  _WavyPainter(
      this.state, this.time, this.c, this.color, this.track, this.reduceMotion)
      : super(repaint: time);

  final _WavyProgressState state;
  final ValueNotifier<double> time;
  final _WavyConfig c;
  final Color color;
  final Color track;
  final bool reduceMotion;
  final ui.Path _path = ui.Path();
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    c.circular ? _circular(canvas, size, t) : _linear(canvas, size, t);
  }

  void _line(
      Canvas canvas, double x0, double x1, double y, Color color, double w) {
    if (x1 - x0 <= 0.0001) return;
    canvas.drawLine(
        Offset(x0, y),
        Offset(x1, y),
        _stroke
          ..color = color
          ..strokeWidth = w);
  }

  void _linear(Canvas canvas, Size size, double t) {
    final stroke = c.thickness;
    final wavelength = c.wavelength ??
        (c.determinate
            ? _WavyTokens.linearDeterminateWavelength
            : _WavyTokens.linearIndeterminateWavelength);
    final speed = c.waveSpeed ?? wavelength;
    final amp = state.currentAmplitude(t) *
        math.min(_WavyTokens.linearAmplitude,
            math.max(0, size.height / 2 - stroke / 2));
    final phase = reduceMotion ? 0.0 : (t * speed) % wavelength;
    final midY = size.height / 2;
    final inset = stroke / 2;
    final usable = math.max(0.0, size.width - 2 * inset);
    final gap = (c.gapSize + stroke) / math.max(usable, 1);
    double x(double f) => inset + f * usable;

    void wave(double a, double b) {
      if (b - a <= 0.0001) return;
      final x0 = x(a), x1 = x(b);
      _path.reset();
      if (amp == 0) {
        _path
          ..moveTo(x0, midY)
          ..lineTo(x1, midY);
      } else {
        var px = x0;
        _path.moveTo(
            px,
            midY +
                amp *
                    math.sin(2 * math.pi * (px - inset - phase) / wavelength));
        while (px < x1) {
          px = math.min(px + 2,
              x1); // 2 px steps: smooth at these amplitudes, half the points of 1 px
          _path.lineTo(
              px,
              midY +
                  amp *
                      math.sin(
                          2 * math.pi * (px - inset - phase) / wavelength));
        }
      }
      canvas.drawPath(
          _path,
          _stroke
            ..color = color
            ..strokeWidth = stroke);
    }

    if (c.determinate) {
      final p = state.currentProgress(t);
      if (p < 1 - gap) {
        _line(canvas, x(p > 0 ? p + gap : 0), x(1), midY, track,
            c.trackThickness);
      }
      wave(0, p);
      if (c.showStopIndicator) {
        final s = math.min(_WavyTokens.stopSize, c.trackThickness);
        canvas.drawCircle(
            Offset(size.width - inset, midY), s / 2, Paint()..color = color);
      }
      return;
    }
    // Indeterminate: two lines with the M3 keyframes (1750 ms cycle).
    final ms = (t * 1000) % 1750;
    double kf(double delay, double dur) =>
        Curves.easeInCubic.transform(((ms - delay) / dur).clamp(0.0, 1.0));
    final h1 = kf(0, 1000),
        t1 = kf(250, 1000),
        h2 = kf(650, 850),
        t2 = kf(900, 850);
    if (h1 < 1 - gap) {
      _line(canvas, x(h1 > 0 ? h1 + gap : 0), x(1), midY, track,
          c.trackThickness);
    }
    if (h1 - t1 > 0) wave(t1, h1);
    if (t1 > gap) {
      _line(canvas, x(h2 > 0 ? h2 + gap : 0), x(t1 < 1 ? t1 - gap : 1), midY,
          track, c.trackThickness);
    }
    if (h2 - t2 > 0) wave(t2, h2);
    if (t2 > gap) {
      _line(canvas, x(0), x(t2 < 1 ? t2 - gap : 1), midY, track,
          c.trackThickness);
    }
  }

  void _circular(Canvas canvas, Size size, double t) {
    final stroke = c.thickness;
    final side = size.shortestSide;
    final center = size.center(Offset.zero);
    const ampMax = _WavyTokens.circularAmplitude;
    final radius = side / 2 - stroke / 2 - ampMax;
    if (radius <= 0) return;
    final amp = state.currentAmplitude(t) * ampMax;
    final circumference = 2 * math.pi * radius;
    final baseWavelength = c.wavelength ?? _WavyTokens.circularWavelength;
    final waves = math.max(1, (circumference / baseWavelength).roundToDouble());
    final speed = c.waveSpeed ?? baseWavelength;
    final phaseRad =
        reduceMotion ? 0.0 : (t * speed / circumference) * 2 * math.pi;

    double startDeg, sweep;
    if (c.determinate) {
      startDeg = -90;
      sweep = state.currentProgress(t);
    } else {
      final ms = (t * 1000) % 6000;
      final step = (ms / 1500).floorToDouble();
      startDeg = 1080 * ms / 6000 +
          step * 90 +
          math.min((ms - step * 1500) / 300, 1) * 90 +
          90;
      sweep = ms < 3000
          ? 0.1 + (0.87 - 0.1) * (ms / 3000)
          : 0.87 +
              (0.1 - 0.87) *
                  Curves.easeInOutCubicEmphasized.transform((ms - 3000) / 3000);
    }
    final gapDeg = (c.gapSize + stroke) / circumference * 360;
    final sweepDeg = sweep * 360;
    final trackStart = startDeg + sweepDeg + math.min(sweepDeg, gapDeg);
    final trackSweep = 360 - sweepDeg - math.min(sweepDeg, gapDeg) * 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (trackSweep > 0) {
      canvas.drawArc(
          rect,
          trackStart * math.pi / 180,
          trackSweep * math.pi / 180,
          false,
          _stroke
            ..color = track
            ..strokeWidth = c.trackThickness);
    }
    if (sweepDeg <= 0.01) return;
    _stroke
      ..color = color
      ..strokeWidth = stroke;
    if (amp == 0) {
      canvas.drawArc(rect, startDeg * math.pi / 180, sweepDeg * math.pi / 180,
          false, _stroke);
      return;
    }
    // ~8 points per wavelength by arc length: smooth on big rings, cheap on small ones.
    final stepLength = math.max(1.5, circumference / waves / 8);
    final steps = math.max(12, (circumference * sweep / stepLength).floor());
    _path.reset();
    for (var i = 0; i <= steps; i++) {
      final rad = (startDeg + sweepDeg * i / steps) * math.pi / 180;
      final r = radius + amp * math.sin(waves * rad - phaseRad);
      final pt =
          Offset(center.dx + r * math.cos(rad), center.dy + r * math.sin(rad));
      i == 0 ? _path.moveTo(pt.dx, pt.dy) : _path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(_path, _stroke);
  }

  @override
  bool shouldRepaint(_WavyPainter old) =>
      old.color != color ||
      old.track != track ||
      old.reduceMotion != reduceMotion ||
      old.c.circular != c.circular ||
      old.c.determinate != c.determinate ||
      old.c.wavelength != c.wavelength ||
      old.c.waveSpeed != c.waveSpeed ||
      old.c.thickness != c.thickness ||
      old.c.trackThickness != c.trackThickness ||
      old.c.gapSize != c.gapSize ||
      old.c.showStopIndicator != c.showStopIndicator;
}
