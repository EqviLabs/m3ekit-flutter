// Keep ThemeData compatible with apps using Flutter's bundled Material library.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// A physics spring matching Compose `spring(dampingRatio, stiffness)` (mass = 1).
@immutable
class M3ESpring {
  /// Creates a spring with a [dampingRatio] and a [stiffness].
  const M3ESpring(this.dampingRatio, this.stiffness);

  /// 1 is critically damped (no overshoot); lower values bounce.
  final double dampingRatio;

  /// Higher values move faster.
  final double stiffness;

  /// The Flutter [SpringDescription] for this spring.
  SpringDescription get description => SpringDescription.withDampingRatio(
      mass: 1, stiffness: stiffness, ratio: dampingRatio);

  /// A spring simulation from [from] to [to] with an initial [velocity].
  SpringSimulation simulate(double from, double to, [double velocity = 0]) =>
      SpringSimulation(description, from, to, velocity,
          tolerance: const Tolerance(distance: 0.001, velocity: 0.01));

  @override
  bool operator ==(Object other) =>
      other is M3ESpring &&
      other.dampingRatio == dampingRatio &&
      other.stiffness == stiffness;

  @override
  int get hashCode => Object.hash(dampingRatio, stiffness);
}

/// M3 motion scheme. Spatial springs move things and may overshoot; effects springs animate color/opacity.
@immutable
class M3EMotion {
  /// Creates a motion scheme from six springs.
  const M3EMotion({
    required this.defaultSpatial,
    required this.fastSpatial,
    required this.slowSpatial,
    required this.defaultEffects,
    required this.fastEffects,
    required this.slowEffects,
  });

  /// Spring for most movement: position, size and shape morphs.
  final M3ESpring defaultSpatial;

  /// Spring for small, quick movement such as button presses.
  final M3ESpring fastSpatial;

  /// Spring for large movement such as full-screen transitions.
  final M3ESpring slowSpatial;

  /// Spring for color and opacity changes (no overshoot).
  final M3ESpring defaultEffects;

  /// Spring for quick color and opacity changes.
  final M3ESpring fastEffects;

  /// Spring for slow color and opacity changes.
  final M3ESpring slowEffects;

  /// `MotionScheme.expressive()`: bouncy, the M3E default.
  static const expressive = M3EMotion(
    defaultSpatial: M3ESpring(0.8, 380),
    fastSpatial: M3ESpring(0.6, 800),
    slowSpatial: M3ESpring(0.8, 200),
    defaultEffects: M3ESpring(1, 1600),
    fastEffects: M3ESpring(1, 3800),
    slowEffects: M3ESpring(1, 800),
  );

  /// `MotionScheme.standard()`: calmer, for utilitarian apps.
  static const standard = M3EMotion(
    defaultSpatial: M3ESpring(0.9, 700),
    fastSpatial: M3ESpring(0.9, 1400),
    slowSpatial: M3ESpring(0.9, 300),
    defaultEffects: M3ESpring(1, 1600),
    fastEffects: M3ESpring(1, 3800),
    slowEffects: M3ESpring(1, 800),
  );
}

/// M3E tokens that Flutter's [ThemeData] does not have: the motion scheme.
/// Add it with `ThemeData(extensions: [M3ETheme.expressive])`, or build everything with [m3eTheme].
@immutable
class M3ETheme extends ThemeExtension<M3ETheme> {
  /// Creates the extension with a [motion] scheme.
  const M3ETheme({this.motion = M3EMotion.expressive});

  /// The springs the M3E components use.
  final M3EMotion motion;

  /// The expressive (bouncy) motion scheme.
  static const expressive = M3ETheme();

  /// The standard (calmer) motion scheme.
  static const standard = M3ETheme(motion: M3EMotion.standard);

  /// The nearest M3ETheme, or the expressive default.
  static M3ETheme of(BuildContext context) =>
      Theme.of(context).extension<M3ETheme>() ?? expressive;

  @override
  M3ETheme copyWith({M3EMotion? motion}) =>
      M3ETheme(motion: motion ?? this.motion);

  @override
  M3ETheme lerp(M3ETheme? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// A Material 3 [ThemeData] with a seed-color scheme and the M3E motion scheme.
///
/// ```dart
/// MaterialApp(theme: m3eTheme(seed: const Color(0xFF6750A4)),
///             darkTheme: m3eTheme(seed: const Color(0xFF6750A4), brightness: Brightness.dark));
/// ```
ThemeData m3eTheme({
  required Color seed,
  Brightness brightness = Brightness.light,
  DynamicSchemeVariant variant = DynamicSchemeVariant.tonalSpot,
  double contrast = 0,
  M3EMotion motion = M3EMotion.expressive,
  String? fontFamily,
}) {
  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: variant,
      contrastLevel: contrast,
    ),
    extensions: [M3ETheme(motion: motion)],
  );
}

/// Material 3 Expressive button sizes (container heights 32 / 40 / 56 / 96 / 136).
enum M3EButtonSize {
  /// 32 dp tall.
  extraSmall(32, 12, 20, 12),

  /// 40 dp tall.
  small(40, 16, 20, 14),

  /// 56 dp tall.
  medium(56, 24, 24, 16),

  /// 96 dp tall.
  large(96, 48, 32, 24),

  /// 136 dp tall.
  extraLarge(136, 64, 40, 32);

  const M3EButtonSize(this.height, this.padding, this.iconSize, this.fontSize);

  /// Container height in logical pixels.
  final double height;

  /// Horizontal padding in logical pixels.
  final double padding;

  /// Icon size in logical pixels.
  final double iconSize;

  /// Label font size in logical pixels.
  final double fontSize;

  /// Corner radius of the square shape at this size.
  double get squareRadius => switch (this) {
        M3EButtonSize.extraSmall || M3EButtonSize.small => 12,
        M3EButtonSize.medium => 16,
        M3EButtonSize.large || M3EButtonSize.extraLarge => 28,
      };

  /// Corner radius while pressed (the M3E "shape morph" on press).
  double get pressedRadius => switch (this) {
        M3EButtonSize.extraSmall || M3EButtonSize.small => 8,
        M3EButtonSize.medium => 12,
        M3EButtonSize.large || M3EButtonSize.extraLarge => 16,
      };
}
