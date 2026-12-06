// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:m3ekit/m3ekit.dart';

void main() => runApp(const ExampleApp());

/// Minimal m3ekit example: theme, a morphing shape, a loading indicator,
/// wavy progress and expressive buttons.
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6750A4);
    return MaterialApp(
      theme: m3eTheme(seed: seed),
      darkTheme: m3eTheme(seed: seed, brightness: Brightness.dark),
      home: const ExamplePage(),
    );
  }
}

class ExamplePage extends StatefulWidget {
  const ExamplePage({super.key});

  @override
  State<ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<ExamplePage> {
  static const _shapes = [
    M3EShape.cookie9Sided,
    M3EShape.flower,
    M3EShape.softBurst
  ];
  int _shape = 0;
  bool _bold = false;
  Set<int> _range = {0};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('m3ekit')),
      floatingActionButton: M3EFabMenu(items: [
        M3EFabMenuItem(label: 'Reply', icon: Icons.reply, onPressed: () {}),
        M3EFabMenuItem(label: 'Share', icon: Icons.share, onPressed: () {}),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Tap to morph to the next shape with a spring.
          Center(
            child: GestureDetector(
              onTap: () =>
                  setState(() => _shape = (_shape + 1) % _shapes.length),
              child: M3EMaterialShape(_shapes[_shape], size: 120),
            ),
          ),
          const SizedBox(height: 32),
          const Center(child: M3ELoadingIndicator()),
          const SizedBox(height: 32),
          M3ELinearWavyProgressIndicator(progress: 0.6),
          const SizedBox(height: 32),
          Wrap(spacing: 12, runSpacing: 12, children: [
            M3EButton(
                label: 'Continue', icon: Icons.arrow_forward, onPressed: () {}),
            M3EButton.toggle(
              label: 'Bold',
              icon: Icons.format_bold,
              variant: M3EButtonVariant.tonal,
              checked: _bold,
              onCheckedChange: (v) => setState(() => _bold = v),
            ),
            M3EButtonGroup(
              items: const [
                M3EButtonGroupItem(label: 'Day'),
                M3EButtonGroupItem(label: 'Week'),
                M3EButtonGroupItem(label: 'Month'),
              ],
              selected: _range,
              onSelectionChanged: (s) => setState(() => _range = s),
            ),
          ]),
        ],
      ),
    );
  }
}
