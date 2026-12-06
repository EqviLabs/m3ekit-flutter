// Keep the SDK Material types for Flutter 3.27 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/m3e_theme.dart';

/// Color style of an [M3EButton].
enum M3EButtonVariant {
  /// Primary container: the highest emphasis.
  filled,

  /// Secondary container: medium emphasis.
  tonal,

  /// Low surface with a shadow.
  elevated,

  /// Transparent with an outline.
  outlined,

  /// Transparent with no outline: the lowest emphasis.
  text,
}

/// Resting corner shape of an [M3EButton].
enum M3EButtonShape {
  /// Fully rounded (pill) corners.
  round,

  /// Small rounded corners; see [M3EButtonSize.squareRadius].
  square,
}

/// Animates a double toward [target] with an M3 spring. Rebuilds [builder] only while moving.
class _Spring extends StatefulWidget {
  const _Spring(
      {required this.target, required this.spring, required this.builder});

  final double target;
  final M3ESpring spring;
  final Widget Function(BuildContext context, double value) builder;

  @override
  State<_Spring> createState() => _SpringState();
}

class _SpringState extends State<_Spring> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController.unbounded(vsync: this, value: widget.target);

  @override
  void didUpdateWidget(_Spring old) {
    super.didUpdateWidget(old);
    if (widget.target != old.target) {
      _c.animateWith(
          widget.spring.simulate(_c.value, widget.target, _c.velocity));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c,
      builder: (context, _) => widget.builder(context, _c.value));
}

(Color, Color, Color?) _colors(
    ColorScheme s, M3EButtonVariant v, bool checked, bool toggle) {
  // (container, content, border)
  switch (v) {
    case M3EButtonVariant.filled:
      return toggle && !checked
          ? (s.surfaceContainer, s.onSurfaceVariant, null)
          : (s.primary, s.onPrimary, null);
    case M3EButtonVariant.tonal:
      return toggle && checked
          ? (s.secondary, s.onSecondary, null)
          : (s.secondaryContainer, s.onSecondaryContainer, null);
    case M3EButtonVariant.elevated:
      return toggle && checked
          ? (s.primary, s.onPrimary, null)
          : (s.surfaceContainerLow, s.primary, null);
    case M3EButtonVariant.outlined:
      return toggle && checked
          ? (s.inverseSurface, s.onInverseSurface, null)
          : (Colors.transparent, s.onSurfaceVariant, s.outlineVariant);
    case M3EButtonVariant.text:
      return (Colors.transparent, s.primary, null);
  }
}

/// Material 3 Expressive button: five sizes, five variants, round or square, with the spring
/// shape morph on press. Pass [checked] (and [onCheckedChange]) for a toggle button.
///
/// ```dart
/// M3EButton(label: 'Continue', icon: Icons.arrow_forward, size: M3EButtonSize.medium, onPressed: next)
/// M3EButton.toggle(label: 'Bold', icon: Icons.format_bold, checked: bold, onCheckedChange: (v) => ...)
/// ```
class M3EButton extends StatefulWidget {
  /// Creates a push button. Pass [onPressed] = null to disable it.
  const M3EButton({
    super.key,
    this.label,
    this.icon,
    this.trailingIcon,
    this.size = M3EButtonSize.small,
    this.variant = M3EButtonVariant.filled,
    this.shape = M3EButtonShape.round,
    this.onPressed,
    this.fillWidth = false,
    this.containerColor,
    this.contentColor,
  })  : checked = null,
        onCheckedChange = null;

  /// Creates a toggle button that shows [checked] and reports taps through [onCheckedChange].
  const M3EButton.toggle({
    super.key,
    this.label,
    this.icon,
    this.trailingIcon,
    this.size = M3EButtonSize.small,
    this.variant = M3EButtonVariant.filled,
    this.shape = M3EButtonShape.round,
    required bool this.checked,
    required this.onCheckedChange,
    this.fillWidth = false,
    this.containerColor,
    this.contentColor,
  }) : onPressed = null;

  /// Text shown in the button. Null for an icon-only button.
  final String? label;

  /// Icon shown before the [label].
  final IconData? icon;

  /// Icon shown after the [label].
  final IconData? trailingIcon;

  /// Height, padding, icon and text size. Defaults to [M3EButtonSize.small].
  final M3EButtonSize size;

  /// Color style. Defaults to [M3EButtonVariant.filled].
  final M3EButtonVariant variant;

  /// Resting corner shape. Defaults to [M3EButtonShape.round].
  final M3EButtonShape shape;

  /// Called on tap. Null disables a push button.
  final VoidCallback? onPressed;

  /// Toggle state. Null for a push button.
  final bool? checked;

  /// Called with the new state when a toggle button is tapped. Null disables it.
  final ValueChanged<bool>? onCheckedChange;

  /// Stretches the button to the full available width.
  final bool fillWidth;

  /// Overrides for the token colors.
  final Color? containerColor;

  /// Overrides the label and icon color.
  final Color? contentColor;

  bool get _enabled =>
      checked == null ? onPressed != null : onCheckedChange != null;

  @override
  State<M3EButton> createState() => _M3EButtonState();
}

class _M3EButtonState extends State<M3EButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final scheme = Theme.of(context).colorScheme;
    final motion = M3ETheme.of(context).motion;
    final toggle = w.checked != null;
    final checked = w.checked ?? false;
    var (container, content, border) =
        _colors(scheme, w.variant, checked, toggle);
    container = w.containerColor ?? container;
    content = w.contentColor ?? content;
    if (!w._enabled) {
      container = w.variant == M3EButtonVariant.text ||
              w.variant == M3EButtonVariant.outlined
          ? Colors.transparent
          : scheme.onSurface.withValues(alpha: 0.1);
      content = scheme.onSurface.withValues(alpha: 0.38);
    }
    final full = w.size.height / 2;
    // Round buttons become square when checked; square ones become round. Pressing morphs to a tighter corner.
    final rest = toggle && checked
        ? (w.shape == M3EButtonShape.round ? w.size.squareRadius : full)
        : (w.shape == M3EButtonShape.round ? full : w.size.squareRadius);
    final target = _pressed ? w.size.pressedRadius : rest;

    final text = w.label == null
        ? null
        : Text(w.label!,
            maxLines: 1,
            style: TextStyle(
                fontSize: w.size.fontSize,
                fontWeight: FontWeight.w500,
                color: content,
                height: 1.2));
    final row = Row(
      mainAxisSize: w.fillWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (w.icon != null) Icon(w.icon, size: w.size.iconSize, color: content),
        if (w.icon != null && text != null)
          SizedBox(width: w.size.height >= 96 ? 12 : 8),
        if (text != null) Flexible(child: text),
        if (w.trailingIcon != null) ...[
          const SizedBox(width: 8),
          Icon(w.trailingIcon, size: w.size.iconSize, color: content),
        ],
      ],
    );

    return Semantics(
      button: true,
      toggled: toggle ? checked : null,
      enabled: w._enabled,
      child: _Spring(
        target: target,
        spring: motion.fastSpatial,
        builder: (context, radius) => Material(
          color: container,
          elevation:
              w.variant == M3EButtonVariant.elevated && w._enabled ? 1 : 0,
          shadowColor: scheme.shadow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius.clamp(0, full)),
            side: border == null ? BorderSide.none : BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: !w._enabled
                ? null
                : () => toggle ? w.onCheckedChange!(!checked) : w.onPressed!(),
            onHighlightChanged: (v) => setState(() => _pressed = v),
            splashColor: content.withValues(alpha: 0.1),
            highlightColor: content.withValues(alpha: 0.08),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: w.size.height, minWidth: w.size.height),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: w.label == null ? 0 : w.size.padding),
                child: Center(widthFactor: 1, child: row),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One item in an [M3EButtonGroup].
@immutable
class M3EButtonGroupItem {
  /// Creates a group item with a [label], an [icon], or both.
  const M3EButtonGroupItem({this.label, this.icon});

  /// Text shown in the item.
  final String? label;

  /// Icon shown before the [label].
  final IconData? icon;
}

/// Connected button group (segmented selection) with M3E shape morphing: the selected item
/// becomes fully round, the others keep small inner corners.
class M3EButtonGroup extends StatelessWidget {
  /// Creates a connected button group.
  const M3EButtonGroup({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelectionChanged,
    this.multiSelect = false,
    this.size = M3EButtonSize.small,
    this.variant = M3EButtonVariant.filled,
  });

  /// The items, in order.
  final List<M3EButtonGroupItem> items;

  /// Indexes of the selected items.
  final Set<int> selected;

  /// Called with the new set of selected indexes when an item is tapped.
  final ValueChanged<Set<int>> onSelectionChanged;

  /// Lets more than one item be selected. Defaults to single selection.
  final bool multiSelect;

  /// Size of every item.
  final M3EButtonSize size;

  /// Color style of every item.
  final M3EButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motion = M3ETheme.of(context).motion;
    final full = size.height / 2;
    final inner = size.height <= 40 ? 8.0 : (size.height <= 56 ? 8.0 : 16.0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          Builder(builder: (context) {
            final on = selected.contains(i);
            final (container, content, _) = _colors(scheme, variant, on, true);
            final first = i == 0, last = i == items.length - 1;
            return _Spring(
              target: on ? 1 : 0,
              spring: motion.fastSpatial,
              builder: (context, t) {
                double r(bool outer) =>
                    outer ? full : inner + (full - inner) * t.clamp(0.0, 1.0);
                return Material(
                  color: container,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(r(first)),
                      right: Radius.circular(r(last)),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      final next =
                          multiSelect ? ({...selected}..toggle(i)) : {i};
                      onSelectionChanged(next);
                    },
                    child: SizedBox(
                      height: size.height,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: size.padding),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (items[i].icon != null)
                            Icon(items[i].icon,
                                size: size.iconSize, color: content),
                          if (items[i].icon != null && items[i].label != null)
                            const SizedBox(width: 8),
                          if (items[i].label != null)
                            Text(items[i].label!,
                                style: TextStyle(
                                    fontSize: size.fontSize,
                                    fontWeight: FontWeight.w500,
                                    color: content)),
                        ]),
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ],
    );
  }
}

extension on Set<int> {
  void toggle(int v) => contains(v) ? remove(v) : add(v);
}

/// Material 3 Expressive split button: a primary action plus a menu trigger that turns round and
/// flips its chevron while the menu is open.
class M3ESplitButton extends StatefulWidget {
  /// Creates a split button.
  const M3ESplitButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    required this.menuItems,
    this.size = M3EButtonSize.small,
    this.variant = M3EButtonVariant.filled,
  });

  /// Text of the primary action.
  final String label;

  /// Icon shown before the [label].
  final IconData? icon;

  /// Called when the primary action is tapped.
  final VoidCallback onPressed;

  /// Typically [MenuItemButton]s.
  final List<Widget> menuItems;

  /// Size of both segments.
  final M3EButtonSize size;

  /// Color style of both segments.
  final M3EButtonVariant variant;

  @override
  State<M3ESplitButton> createState() => _M3ESplitButtonState();
}

class _M3ESplitButtonState extends State<M3ESplitButton> {
  final _menu = MenuController();
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motion = M3ETheme.of(context).motion;
    final (container, content, border) =
        _colors(scheme, widget.variant, false, false);
    final h = widget.size.height;
    final full = h / 2;
    const inner = 4.0;
    final side = border == null ? BorderSide.none : BorderSide(color: border);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Material(
        color: container,
        shape: RoundedRectangleBorder(
            side: side,
            borderRadius: BorderRadius.horizontal(
                left: Radius.circular(full),
                right: const Radius.circular(inner))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onPressed,
          child: SizedBox(
            height: h,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.size.padding),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: widget.size.iconSize, color: content),
                  const SizedBox(width: 8)
                ],
                Text(widget.label,
                    style: TextStyle(
                        fontSize: widget.size.fontSize,
                        fontWeight: FontWeight.w500,
                        color: content)),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(width: 2),
      MenuAnchor(
        controller: _menu,
        onOpen: () => setState(() => _open = true),
        onClose: () => setState(() => _open = false),
        menuChildren: widget.menuItems,
        builder: (context, controller, _) => _Spring(
          target: _open ? 1 : 0,
          spring: motion.fastSpatial,
          builder: (context, t) => Material(
            color: container,
            shape: RoundedRectangleBorder(
                side: side,
                borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(
                        inner + (full - inner) * t.clamp(0.0, 1.0)),
                    right: Radius.circular(full))),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              child: SizedBox(
                height: h,
                width: h * 0.9,
                child: Transform.rotate(
                  angle: t * 3.141592653589793,
                  child: Icon(Icons.keyboard_arrow_down,
                      size: widget.size.iconSize, color: content),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// One action in an [M3EFabMenu].
@immutable
class M3EFabMenuItem {
  /// Creates a FAB menu action.
  const M3EFabMenuItem(
      {required this.label, this.icon, required this.onPressed});

  /// Text shown in the item.
  final String label;

  /// Icon shown before the [label].
  final IconData? icon;

  /// Called when the item is tapped. The menu closes first.
  final VoidCallback onPressed;
}

/// Material 3 Expressive FAB menu: the FAB morphs into a round close button and the items spring
/// out above it with a stagger. Place it with `Scaffold.floatingActionButton`.
class M3EFabMenu extends StatefulWidget {
  /// Creates a FAB menu.
  const M3EFabMenu(
      {super.key,
      required this.items,
      this.icon = Icons.add,
      this.expanded,
      this.onExpandedChange});

  /// The actions, listed bottom-up from the FAB.
  final List<M3EFabMenuItem> items;

  /// Icon of the closed FAB. It rotates 45 degrees when open.
  final IconData icon;

  /// Controlled open state (optional).
  final bool? expanded;

  /// Called with the new open state when the FAB or an item is tapped.
  final ValueChanged<bool>? onExpandedChange;

  @override
  State<M3EFabMenu> createState() => _M3EFabMenuState();
}

class _M3EFabMenuState extends State<M3EFabMenu> {
  bool _open = false;

  bool get open => widget.expanded ?? _open;

  void _set(bool v) {
    setState(() => _open = v);
    widget.onExpandedChange?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motion = M3ETheme.of(context).motion;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < widget.items.length; i++)
          _Spring(
            // Items closest to the FAB come first.
            target: open ? 1 : 0,
            spring: M3ESpring(
                motion.fastSpatial.dampingRatio,
                motion.fastSpatial.stiffness -
                    60.0 * (widget.items.length - 1 - i)),
            builder: (context, t) {
              final v = t.clamp(0.0, 1.0);
              if (v == 0) return const SizedBox.shrink();
              final item = widget.items[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Opacity(
                  opacity: v,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 24),
                    child: Material(
                      color: scheme.primaryContainer,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () {
                          _set(false);
                          item.onPressed();
                        },
                        child: SizedBox(
                          height: 56,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              if (item.icon != null) ...[
                                Icon(item.icon,
                                    color: scheme.onPrimaryContainer),
                                const SizedBox(width: 12)
                              ],
                              Text(item.label,
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: scheme.onPrimaryContainer)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 4),
        _Spring(
          target: open ? 1 : 0,
          spring: motion.fastSpatial,
          builder: (context, t) {
            final v = t.clamp(0.0, 1.0);
            return Material(
              color: Color.lerp(scheme.primaryContainer, scheme.primary, v),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16 + 12 * v)),
              elevation: 3,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _set(!open),
                child: SizedBox.square(
                  dimension: 56,
                  child: Transform.rotate(
                    angle: v * 3.141592653589793 / 4,
                    child: Icon(widget.icon,
                        color: Color.lerp(
                            scheme.onPrimaryContainer, scheme.onPrimary, v)),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
