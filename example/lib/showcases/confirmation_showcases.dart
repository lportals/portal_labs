import 'dart:async';

import 'package:flutter/material.dart';
import 'package:portal_labs/portal_labs.dart';

import '../showcase_shell.dart';

class HoldDeleteShowcase extends StatefulWidget {
  const HoldDeleteShowcase({super.key});

  @override
  State<HoldDeleteShowcase> createState() => _HoldDeleteShowcaseState();
}

class _HoldDeleteShowcaseState extends State<HoldDeleteShowcase> {
  int _demo = 0;

  @override
  Widget build(BuildContext context) => ShowcaseShell(
    title: 'Hold to Delete',
    description:
        'Hold for one second to delete a sample project. Release early to cancel, or undo within five seconds. No files are changed.',
    backgroundColor: const Color(0xFFF8F7F4),
    codeSnippet: '''HoldToConfirmDeleteButton(
  onDelete: deleteProject,
  onUndo: restoreProject,
)''',
    child: Center(
      child: HoldToConfirmDeleteButton(
        key: ValueKey(_demo),
        onDelete: () =>
            Future<bool>.delayed(const Duration(milliseconds: 340), () => true),
        onUndo: () => true,
        onExpired: () => setState(() => _demo++),
      ),
    ),
  );
}

class AnimatedPinShowcase extends StatefulWidget {
  const AnimatedPinShowcase({super.key});

  @override
  State<AnimatedPinShowcase> createState() => _AnimatedPinShowcaseState();
}

class _AnimatedPinShowcaseState extends State<AnimatedPinShowcase> {
  int _demo = 0;
  Timer? _reset;

  Future<bool> _verify(String code) async {
    await Future<void>.delayed(const Duration(milliseconds: 1050));
    if (!mounted || code != '123456') return false;
    _reset = Timer(const Duration(seconds: 2), () => setState(() => _demo++));
    return true;
  }

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ShowcaseShell(
    title: 'Animated PIN',
    description:
        'The demo code is 123456. Other codes clear from right to left. No code is saved or sent.',
    backgroundColor: const Color(0xFFF5F3EF),
    codeSnippet: '''AnimatedPinCode(
  length: 6,
  onVerify: verifyCode,
)''',
    child: Center(
      child: AnimatedPinCode(
        key: ValueKey(_demo),
        obscureText: false,
        onVerify: _verify,
      ),
    ),
  );
}
