# M3EKit for Flutter

**Material 3 Expressive for Flutter.** The 35 M3E shapes with spring morphing, the morphing loading indicator,
wavy progress, and the expressive buttons, all in pure Dart. Runs everywhere Flutter runs: Android, iOS, web,
macOS, **Windows** and Linux. No platform channels, no native code, no dependencies besides Flutter.

[Flutter documentation](https://m3ekit.eqvilabs.com/docs/flutter) · [Component library](https://m3ekit.eqvilabs.com/components) · [SwiftUI package](https://github.com/EqviLabs/m3ekit-swift)

![M3EKit Flutter gallery](https://raw.githubusercontent.com/EqviLabs/m3ekit-flutter/main/.github/assets/hero.png)

## Install

```bash
flutter pub add m3ekit
```

## Use

```dart
import 'package:m3ekit/m3ekit.dart';

MaterialApp(
  theme: m3eTheme(seed: const Color(0xFF6750A4)),
  darkTheme: m3eTheme(seed: const Color(0xFF6750A4), brightness: Brightness.dark),
  home: const MyHome(),
);

// Shapes: morph with a spring when `shape` changes, spin for free.
M3EMaterialShape(M3EShape.cookie9Sided, size: 96)
M3EMaterialShape(M3EShape.softBurst, size: 48, spinDuration: const Duration(seconds: 20))
ClipPath(clipper: const M3EShapeClipper(M3EShape.flower), child: Image.network(url))

// Loading and progress
const M3ELoadingIndicator()                         // indeterminate morphing shape
const M3ELoadingIndicator(contained: true)
M3ELoadingIndicator(progress: 0.4)                 // determinate
M3ELinearWavyProgressIndicator(progress: 0.6)
const M3ECircularWavyProgressIndicator()

// Buttons
M3EButton(label: 'Continue', icon: Icons.arrow_forward, size: M3EButtonSize.medium, onPressed: next)
M3EButton.toggle(label: 'Bold', icon: Icons.format_bold, checked: bold, onCheckedChange: (v) => setState(() => bold = v))
M3EButtonGroup(
  items: const [M3EButtonGroupItem(label: 'Day'), M3EButtonGroupItem(label: 'Week'), M3EButtonGroupItem(label: 'Month')],
  selected: range,
  onSelectionChanged: (s) => setState(() => range = s),
)
M3ESplitButton(label: 'Send', icon: Icons.send, onPressed: send, menuItems: [
  MenuItemButton(onPressed: schedule, child: const Text('Schedule send')),
])

// FAB menu (Scaffold.floatingActionButton)
M3EFabMenu(items: [
  M3EFabMenuItem(label: 'Reply', icon: Icons.reply, onPressed: reply),
  M3EFabMenuItem(label: 'Share', icon: Icons.share, onPressed: share),
])
```

| Widget | Notes |
| --- | --- |
| `M3EMaterialShape` | 35 shapes, spring morph on change, `spinDuration`, `rotation` |
| `M3EShape`, `MaterialShapes`, `M3EShapeClipper` | The shape library: polygons, cached morphs, clipping |
| `RoundedPolygon`, `Morph` | Dart port of `androidx.graphics.shapes`, for your own shapes |
| `M3ELoadingIndicator` | Indeterminate, determinate, contained; the M3E morph sequence and timing |
| `M3ELinearWavyProgressIndicator`, `M3ECircularWavyProgressIndicator` | Determinate / indeterminate, `flat`, amplitude, wavelength, speed |
| `M3EButton`, `M3EButton.toggle` | Sizes XS–XL, filled / tonal / elevated / outlined / text, round / square, press morph |
| `M3EButtonGroup` | Connected group, single or multi select, selected items turn round |
| `M3ESplitButton` | Trailing segment turns round and flips its chevron while the menu is open |
| `M3EFabMenu` | FAB morphs to close; items spring out with a stagger |

### Theming

`m3eTheme()` builds a Material 3 `ThemeData` from a seed color (`DynamicSchemeVariant`, contrast) and adds the
M3E motion scheme as a `ThemeExtension`. Already have a theme? Add the extension:

```dart
ThemeData(colorScheme: myScheme, extensions: const [M3ETheme.expressive]) // or M3ETheme.standard
```

Every component reads colors from `Theme.of(context).colorScheme` and springs from `M3ETheme.of(context).motion`.

## Performance

Designed so adding M3EKit never makes an app slower. Measured with release builds (macOS, Apple silicon):

- **Idle costs nothing.** Settled shapes, determinate indicators, flat bars and buttons schedule no frames: a static
  screen measures **0% CPU** (46 MB for the whole app). Tests assert that settled widgets stop scheduling frames.
- **No rebuilds while animating.** Every continuous animation drives a `CustomPainter` directly (paint phase only)
  inside a `RepaintBoundary`. Spinning is a compositing transform over a cached layer, so a spinning shape is never
  repainted.
- **Wavy progress ticks only while something moves** (indeterminate, a travelling wave, or a transition), then stops.
- Polygons are built once per shape and morphs are matched once per pair (`MaterialShapes` caches both).
- Animations stop when their route is hidden (`TickerMode`) and respect "reduce motion" (`MediaQuery.disableAnimations`).
- Any running animation makes Flutter render frames (≈6% CPU on a Mac for the frame pipeline itself); five loading
  indicators plus two moving waves add only ~1% on top.

## Platform notes

- Pure Dart: Android, iOS, web, macOS, Windows, Linux.
- Requires Flutter 3.27+ (Dart 3.5+).
- `m3ekit` 0.1 uses Flutter's bundled `package:flutter/material.dart` types for compatibility with Flutter 3.27.
  Use those types in your app when passing `m3eTheme()` to `MaterialApp`.
- Colors use Flutter's built-in Material Color Utilities (`ColorScheme.fromSeed`).

## License

MIT © 2026 [EqviLabs](https://eqvilabs.com). Code ported from AndroidX graphics-shapes keeps its
Apache 2.0 license headers; see [NOTICE](NOTICE).

Material Design is a trademark of Google LLC. This project is not affiliated with or endorsed by Google.

"M3EKit" and the M3EKit logo are trademarks of EqviLabs. The MIT License covers the code, not the name: forks are
welcome, but please publish them under a different name and don't imply they are official.
