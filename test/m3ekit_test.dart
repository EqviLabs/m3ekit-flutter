import 'dart:typed_data';
import 'dart:ui' as ui;

// Exercise the same Material types used by apps on Flutter 3.27.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3ekit/m3ekit.dart';

void main() {
  test('every shape builds and is normalized into the unit square', () {
    for (final s in M3EShape.values) {
      final b = s.polygon.calculateBounds();
      expect(b[0], greaterThanOrEqualTo(-1e-6), reason: s.name);
      expect(b[1], greaterThanOrEqualTo(-1e-6), reason: s.name);
      expect(b[2], lessThanOrEqualTo(1 + 1e-6), reason: s.name);
      expect(b[3], lessThanOrEqualTo(1 + 1e-6), reason: s.name);
    }
  });

  test('every shape pair morphs, with matching ends', () {
    for (final a in M3EShape.values) {
      for (final b in [
        M3EShape.circle,
        M3EShape.cookie9Sided,
        M3EShape.heart
      ]) {
        final m = MaterialShapes.morph(a, b);
        final start = m.asCubics(0), end = m.asCubics(1);
        expect(start.length, end.length, reason: '${a.name} -> ${b.name}');
        expect(start.first.anchor0X, closeTo(start.last.anchor1X, 1e-6));
      }
    }
  });

  testWidgets('components render in light and dark without errors',
      (tester) async {
    for (final b in Brightness.values) {
      await tester.pumpWidget(MaterialApp(
        theme: m3eTheme(seed: const Color(0xFF6750A4), brightness: b),
        home: Scaffold(
          floatingActionButton: M3EFabMenu(
              items: [M3EFabMenuItem(label: 'Reply', onPressed: () {})]),
          body: SingleChildScrollView(
            child: Column(children: [
              M3EMaterialShape(M3EShape.cookie9Sided,
                  size: 64, spinDuration: const Duration(seconds: 10)),
              const M3ELoadingIndicator(),
              const M3ELoadingIndicator(progress: 0.4, contained: true),
              const SizedBox(
                  width: 300,
                  child: M3ELinearWavyProgressIndicator(progress: 0.5)),
              const M3ECircularWavyProgressIndicator(),
              M3EButton(label: 'Go', icon: Icons.send, onPressed: () {}),
              M3EButton.toggle(
                  label: 'Bold', checked: true, onCheckedChange: (_) {}),
              M3EButtonGroup(
                items: const [
                  M3EButtonGroupItem(label: 'Day'),
                  M3EButtonGroupItem(label: 'Week')
                ],
                selected: const {0},
                onSelectionChanged: (_) {},
              ),
              M3ESplitButton(
                  label: 'Send', onPressed: () {}, menuItems: const []),
            ]),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a static determinate wavy bar stops ticking', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(
          child: SizedBox(
              width: 200,
              child:
                  M3ELinearWavyProgressIndicator(progress: 0.5, flat: true))),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a settled wavy bar repaints when the stop indicator is hidden',
      (tester) async {
    final boundaryKey = GlobalKey();
    Widget app(bool showStopIndicator) => MaterialApp(
          home: Center(
              child: RepaintBoundary(
            key: boundaryKey,
            child: SizedBox(
                width: 200,
                child: M3ELinearWavyProgressIndicator(
                  progress: 0.5,
                  flat: true,
                  showStopIndicator: showStopIndicator,
                )),
          )),
        );

    Future<Uint8List> pixels() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final image = boundary.toImageSync();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List();
    }

    await tester.pumpWidget(app(true));
    final before = (await tester.runAsync(pixels))!;
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    final after = (await tester.runAsync(pixels))!;
    expect(after, isNot(equals(before)));
  });

  testWidgets('the indeterminate loader follows changes to Reduce Motion',
      (tester) async {
    Widget app(bool disableAnimations) => MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: const Center(child: M3ELoadingIndicator()),
        ));

    await tester.pumpWidget(app(true));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(app(false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pumpWidget(app(true));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a morph settles and stops scheduling frames', (tester) async {
    Widget app(M3EShape s) =>
        MaterialApp(home: Center(child: M3EMaterialShape(s, size: 80)));
    await tester.pumpWidget(app(M3EShape.circle));
    await tester.pumpWidget(app(M3EShape.heart));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
