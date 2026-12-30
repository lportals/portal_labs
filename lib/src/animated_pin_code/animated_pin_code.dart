import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/action_pill.dart';

enum _Phase { idle, typing, verifying, rejected, verified }

/// A lock pill that opens into a numeric field and verifies a complete code.
///
/// Supply the verifier from your app. Use a new key to start a new session.
class AnimatedPinCode extends StatefulWidget {
  /// Creates a PIN entry control with four to eight slots.
  const AnimatedPinCode({
    super.key,
    required this.onVerify,
    this.length = 6,
    this.obscureText = true,
    this.label = 'Enter code',
    this.errorColor = const Color(0xFFE54B50),
    this.successColor = const Color(0xFF19A653),
    this.enableHaptics = true,
  }) : assert(length >= 4 && length <= 8);

  /// Returns true when the code is accepted. Throw for a service error.
  final Future<bool> Function(String code) onVerify;

  /// Number of digits before automatic verification.
  final int length;

  /// Masks digits by default. Disable only for non-sensitive codes.
  final bool obscureText;

  /// The button label before editing.
  final String label;

  /// Digit and slot tint on rejection.
  final Color errorColor;

  /// Verified pill background.
  final Color successColor;

  /// Enables selection and success feedback.
  final bool enableHaptics;

  @override
  State<AnimatedPinCode> createState() => _PinState();
}

class _PinState extends State<AnimatedPinCode> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  _Phase _phase = _Phase.idle;
  int _session = 0;
  Timer? _reset;
  bool _unavailable = false;

  @override
  void didUpdateWidget(AnimatedPinCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.length != oldWidget.length) {
      _reset?.cancel();
      _session++;
      _phase = _Phase.idle;
      _unavailable = false;
      _input.clear();
      _focus.unfocus();
    }
  }

  @override
  void dispose() {
    _reset?.cancel();
    _focus.dispose();
    _input.dispose();
    super.dispose();
  }

  void _open() {
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    setState(() {
      _unavailable = false;
      _phase = _Phase.typing;
    });
    _focus.requestFocus();
  }

  Future<void> _changed(String code) async {
    if (_phase != _Phase.typing || code.length != widget.length) return;
    final session = _session;
    _focus.unfocus();
    setState(() => _phase = _Phase.verifying);
    bool accepted;
    try {
      accepted = await widget.onVerify(code);
    } catch (_) {
      if (!mounted || session != _session) return;
      _input.clear();
      setState(() {
        _unavailable = true;
        _phase = _Phase.idle;
      });
      return;
    }
    if (!mounted || session != _session) return;
    if (accepted) {
      _input.clear();
      if (widget.enableHaptics) HapticFeedback.mediumImpact();
      setState(() => _phase = _Phase.verified);
      return;
    }

    if (widget.enableHaptics) HapticFeedback.lightImpact();
    setState(() => _phase = _Phase.rejected);
    _reset = Timer(const Duration(milliseconds: 760), () {
      _input.clear();
      setState(() => _phase = _Phase.typing);
      if (ModalRoute.isCurrentOf(context) != false) _focus.requestFocus();
    });
  }

  Widget _editor(BuildContext context, bool reduced) {
    final rejected = _phase == _Phase.rejected;
    return Stack(
      key: const ValueKey('slots'),
      fit: StackFit.expand,
      children: [
        if (!rejected)
          Opacity(
            opacity: 0,
            alwaysIncludeSemantics: true,
            child: TextField(
              controller: _input,
              focusNode: _focus,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              obscureText: widget.obscureText,
              enableSuggestions: false,
              autocorrect: false,
              enableIMEPersonalizedLearning: false,
              showCursor: false,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(widget.length),
              ],
              decoration: InputDecoration(
                border: InputBorder.none,
                labelText: widget.label,
                floatingLabelBehavior: FloatingLabelBehavior.never,
              ),
              onTap: () => _input.selection = TextSelection.collapsed(
                offset: _input.text.length,
              ),
              onChanged: _changed,
              onTapOutside: (_) {
                if (_phase != _Phase.typing) return;
                _focus.unfocus();
                if (_input.text.isEmpty) setState(() => _phase = _Phase.idle);
              },
            ),
          ),
        if (rejected)
          Semantics(liveRegion: true, label: 'Incorrect code. Try again.'),
        IgnorePointer(
          child: ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([_input, _focus]),
              builder: (context, _) => TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: rejected ? 1 : 0),
                duration: reduced || !rejected
                    ? Duration.zero
                    : const Duration(milliseconds: 700),
                builder: (context, t, _) {
                  final shake = reduced
                      ? 0.0
                      : 6 * math.sin(t * 6 * math.pi) * (1 - t);
                  return Transform.translate(
                    offset: Offset(shake, 0),
                    child: Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        for (var i = 0; i < widget.length; i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          Expanded(child: _slot(context, i, t, reduced)),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _slot(BuildContext context, int i, double t, bool reduced) {
    final rejected = _phase == _Phase.rejected;
    final active =
        !rejected && _focus.hasFocus && i == _input.selection.extentOffset;
    final filled = i < _input.text.length;
    final digit = !filled
        ? ''
        : widget.obscureText
        ? '\u2022'
        : _input.text[i];
    final ink = ActionPill.ink(context);
    const small = Radius.circular(14);
    const large = Radius.circular(27);
    // Drop the last digit first, then sweep toward the start of the code.
    final delay = (widget.length - 1 - i) / (widget.length - 1);
    final drop = !rejected || reduced
        ? 0.0
        : ((t - 0.38 - 0.39 * delay) / 0.22).clamp(0.0, 1.0);
    final motion = reduced ? Duration.zero : const Duration(milliseconds: 145);
    return AnimatedContainer(
      duration: motion,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.horizontal(
          left: i == 0 ? large : small,
          right: i == widget.length - 1 ? large : small,
        ),
        border: Border.all(width: 2, color: active ? ink : Colors.transparent),
        color: rejected
            ? widget.errorColor.withValues(alpha: 0.14)
            : ActionPill.surface(context),
      ),
      alignment: Alignment.center,
      child: Transform.translate(
        offset: Offset(0, drop * 28),
        child: Opacity(
          opacity: 1 - drop,
          child: AnimatedSwitcher(
            duration: motion,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 0.65, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: filled
                ? FittedBox(
                    key: ValueKey(i),
                    fit: BoxFit.scaleDown,
                    child: Text(
                      digit,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: rejected ? widget.errorColor : ink,
                      ),
                    ),
                  )
                : active
                ? Container(width: 2, height: 21, color: ink)
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final ink = ActionPill.ink(context);
    final surface = ActionPill.surface(context);
    return ActionPill(
      width: switch (_phase) {
        _Phase.idle => 178,
        _Phase.typing || _Phase.rejected => 10 + widget.length * 52.0,
        _Phase.verifying => 166,
        _Phase.verified => 154,
      },
      child: switch (_phase) {
        _Phase.idle => FilledButton(
          key: const ValueKey('open'),
          onPressed: _open,
          style: FilledButton.styleFrom(
            backgroundColor: surface,
            padding: EdgeInsets.zero,
          ),
          child: PillLabel(
            Icon(
              _unavailable ? Icons.refresh_rounded : Icons.lock_outline_rounded,
              color: ink,
              size: 19,
            ),
            _unavailable ? 'Retry' : widget.label,
            ink,
          ),
        ),
        _Phase.typing || _Phase.rejected => _editor(context, reduced),
        _Phase.verifying => ColoredBox(
          key: const ValueKey('verifying'),
          color: surface,
          child: Semantics(
            liveRegion: true,
            child: PillLabel(
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  value: reduced ? 0.7 : null,
                  strokeWidth: 2,
                  color: ink,
                  backgroundColor: ink.withValues(alpha: 0.18),
                ),
              ),
              'Verifying',
              ink,
            ),
          ),
        ),
        _Phase.verified => ColoredBox(
          key: const ValueKey('verified'),
          color: widget.successColor,
          child: Semantics(
            liveRegion: true,
            child: const PillLabel(
              Icon(Icons.check_rounded, color: Colors.white, size: 21),
              'Verified',
              Colors.white,
            ),
          ),
        ),
      },
    );
  }
}
