import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'portal_animations.dart';

/// Shared shell for compact actions that expand in place.
class ActionPill extends StatelessWidget {
  /// The child's key identifies a change of content, not a progress update.
  const ActionPill({super.key, required this.width, required this.child});

  /// Target width including the raised rim.
  final double width;

  /// The current action, field or status.
  final Widget child;

  /// Warm neutral used behind both actions and individual digits.
  static Color surface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF363533)
      : const Color(0xFFEDEBE6);

  /// Text and outline color.
  static Color ink(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFF8F7F4)
      : const Color(0xFF1C1B19);

  static Widget _transition(Widget child, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        // Keep the editable subtree mounted when the blur finishes.
        final blur = (1 - animation.value) * 5;
        return Opacity(
          opacity: animation.value,
          child: ImageFiltered(
            enabled: blur > 0,
            imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: AnimatedContainer(
        width: width,
        height: 64,
        duration: reduced ? Duration.zero : const Duration(milliseconds: 590),
        curve: const PortalSpringCurve(stiffness: 250, damping: 21),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          color: dark ? const Color(0xFF222120) : Colors.white,
          boxShadow: const [
            BoxShadow(
              color: Color(0x16000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 18,
              offset: Offset(0, 9),
            ),
          ],
        ),
        padding: const EdgeInsets.all(5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Material(
            type: MaterialType.transparency,
            child: AnimatedSwitcher(
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 190),
              transitionBuilder: _transition,
              layoutBuilder: (current, past) => Stack(
                fit: StackFit.expand,
                children: [
                  for (final item in past)
                    ExcludeSemantics(child: IgnorePointer(child: item)),
                  ?current,
                ],
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon and text that stay centered during width transitions.
class PillLabel extends StatelessWidget {
  /// Creates a centered action label.
  const PillLabel(this.icon, this.text, this.color, {super.key});

  /// Leading glyph or progress ring.
  final Widget icon;

  /// Short action or status.
  final String text;

  /// Label foreground color.
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 10),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
