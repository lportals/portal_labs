import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/action_pill.dart';

enum _Phase { ready, deleting, undoable, restoring, deleted }

/// A destructive action requiring an uninterrupted hold, with optional undo.
///
/// Key the button by the item's identity when it is used in a changing list.
/// Return true from callbacks only when the operation has succeeded.
class HoldToConfirmDeleteButton extends StatefulWidget {
  /// Creates a hold-to-confirm button.
  const HoldToConfirmDeleteButton({
    super.key,
    required this.onDelete,
    this.onUndo,
    this.onExpired,
    this.label = 'Delete project',
    this.holdDuration = const Duration(seconds: 1),
    this.undoDuration = const Duration(seconds: 5),
    this.accent = const Color(0xFFE54B50),
    this.enabled = true,
    this.enableHaptics = true,
  });

  /// Called once at the end of a full hold. A failure allows another try.
  final FutureOr<bool> Function() onDelete;

  /// Restores the item within the undo window. Omit to disable undo.
  final FutureOr<bool> Function()? onUndo;

  /// Called once after a successful deletion can no longer be undone.
  final VoidCallback? onExpired;

  /// Idle action text.
  final String label;

  /// Physical time required, including with reduced motion.
  final Duration holdDuration;

  /// Time available to undo a successful action.
  final Duration undoDuration;

  /// Progress and confirmation color.
  final Color accent;

  /// Whether new holds are accepted.
  final bool enabled;

  /// Whether completing the hold provides tactile feedback.
  final bool enableHaptics;

  @override
  State<HoldToConfirmDeleteButton> createState() => _HoldState();
}

class _HoldState extends State<HoldToConfirmDeleteButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _progress = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  _Phase _phase = _Phase.ready;
  Timer? _timer;
  Object? _source;
  Offset? _origin;
  bool _failed = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(HoldToConfirmDeleteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || widget.holdDuration != oldWidget.holdDuration) {
      _cancel();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false ||
        !TickerMode.valuesOf(context).enabled) {
      _cancel();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  void _start(Object source, [Offset? origin]) {
    if (!widget.enabled ||
        _phase != _Phase.ready ||
        _source != null ||
        widget.holdDuration <= Duration.zero) {
      return;
    }
    _source = source;
    _origin = origin;
    if (_failed) setState(() => _failed = false);
    _progress.duration = widget.holdDuration;
    _progress.forward(from: 0);
    // Never tie destructive behavior to frame rate or animation preferences.
    _timer = Timer(widget.holdDuration, () {
      if (ModalRoute.isCurrentOf(context) == false ||
          !TickerMode.valuesOf(context).enabled) {
        _cancel();
        return;
      }
      _source = null;
      _progress.value = 1;
      if (widget.enableHaptics) HapticFeedback.mediumImpact();
      _perform(undo: false);
    });
  }

  void _cancel() {
    if (_source == null) return;
    _source = null;
    _timer?.cancel();
    _progress.animateBack(0, duration: const Duration(milliseconds: 140));
  }

  void _expire() {
    setState(() => _phase = _Phase.deleted);
    widget.onExpired?.call();
  }

  Future<void> _perform({required bool undo}) async {
    setState(() {
      _phase = undo ? _Phase.restoring : _Phase.deleting;
      _failed = false;
    });
    bool ok;
    try {
      ok = await (undo ? widget.onUndo!() : widget.onDelete());
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    // An in-flight restore may finish late, but failure never buys more time.
    if (undo && !ok) {
      if (_timer!.isActive) {
        setState(() {
          _phase = _Phase.undoable;
          _failed = true;
        });
      } else {
        _expire();
      }
      return;
    }
    _timer?.cancel();
    _progress.reset();
    if (undo || !ok) {
      setState(() {
        _phase = _Phase.ready;
        _failed = !ok;
      });
    } else if (widget.onUndo == null || widget.undoDuration <= Duration.zero) {
      _expire();
    } else {
      setState(() {
        _phase = _Phase.undoable;
        _failed = !ok;
      });
      _progress.duration = widget.undoDuration;
      _progress.forward();
      _timer = Timer(widget.undoDuration, () {
        if (_phase == _Phase.undoable) _expire();
      });
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.space && key != LogicalKeyboardKey.enter) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) _start(key);
    if (event is KeyUpEvent && _source == key) _cancel();
    return KeyEventResult.handled;
  }

  Widget _hold(BuildContext context) {
    final ink = ActionPill.ink(context);
    final label = _failed ? 'Try again' : widget.label;
    Widget content(bool filled) => PillLabel(
      Icon(
        Icons.delete_outline_rounded,
        size: 22,
        color: filled ? Colors.white : ink.withValues(alpha: 0.55),
      ),
      label,
      filled ? Colors.white : ink,
    );
    return Semantics(
      key: const ValueKey('hold'),
      button: true,
      enabled: widget.enabled,
      label: label,
      hint: 'Hold to confirm. Release to cancel.',
      excludeSemantics: true,
      onLongPress: widget.enabled ? () => _start('accessibility') : null,
      child: Focus(
        canRequestFocus: widget.enabled,
        onFocusChange: (value) {
          if (!value) _cancel();
          if (mounted) setState(() => _focused = value);
        },
        onKeyEvent: _key,
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              if (event.buttons == kPrimaryButton) {
                _start(event.pointer, event.position);
              }
            },
            onPointerMove: (event) {
              if (_source == event.pointer &&
                  ((event.position - _origin!).distance > kTouchSlop ||
                      !(Offset.zero & context.size!).contains(
                        event.localPosition,
                      ))) {
                _cancel();
              }
            },
            onPointerCancel: (event) {
              if (_source == event.pointer) _cancel();
            },
            onPointerUp: (event) {
              if (_source == event.pointer) _cancel();
            },
            child: Opacity(
              opacity: widget.enabled ? 1 : 0.45,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: ActionPill.surface(context),
                  shape: StadiumBorder(
                    side: _focused
                        ? BorderSide(color: ink, width: 2)
                        : BorderSide.none,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    content(false),
                    AnimatedBuilder(
                      animation: _progress,
                      child: ColoredBox(
                        color: widget.accent,
                        child: content(true),
                      ),
                      builder: (context, child) => ClipPath(
                        clipper: _FillClipper(_progress.value),
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _result(BuildContext context) {
    final showUndo = _phase == _Phase.undoable && widget.onUndo != null;
    final ink = ActionPill.ink(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Row(
      key: ValueKey(showUndo),
      children: [
        Expanded(
          flex: 6,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: widget.accent.withValues(alpha: 0.12),
            ),
            child: Semantics(
              liveRegion: true,
              child: PillLabel(
                Icon(Icons.check_rounded, color: widget.accent),
                'Deleted',
                widget.accent,
              ),
            ),
          ),
        ),
        if (showUndo) ...[
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: FilledButton(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: ink,
                foregroundColor: ActionPill.surface(context),
              ),
              onPressed: () {
                if (_phase == _Phase.undoable && widget.onUndo != null) {
                  _perform(undo: true);
                }
              },
              child: PillLabel(
                SizedBox.square(
                  dimension: 17,
                  child: AnimatedBuilder(
                    animation: _progress,
                    builder: (context, _) => CircularProgressIndicator(
                      strokeCap: StrokeCap.round,
                      strokeWidth: 2.4,
                      value: reduced ? 1 : 1 - _progress.value,
                      backgroundColor: ActionPill.surface(
                        context,
                      ).withValues(alpha: 0.3),
                      color: ActionPill.surface(context),
                    ),
                  ),
                ),
                _failed ? 'Retry undo' : 'Undo',
                ActionPill.surface(context),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ActionPill(
    width: switch (_phase) {
      _Phase.undoable => 306,
      _Phase.deleted => 166,
      _ => 224,
    },
    child: switch (_phase) {
      _Phase.ready => _hold(context),
      _Phase.deleting || _Phase.restoring => ColoredBox(
        key: ValueKey(_phase),
        color: widget.accent,
        child: PillLabel(
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              value: MediaQuery.disableAnimationsOf(context) ? 0.7 : null,
              color: Colors.white,
              strokeWidth: 2,
            ),
          ),
          _phase == _Phase.deleting ? 'Deleting' : 'Restoring',
          Colors.white,
        ),
      ),
      _ => _result(context),
    },
  );
}

class _FillClipper extends CustomClipper<Path> {
  const _FillClipper(this.progress);
  final double progress;

  @override
  Path getClip(Size size) {
    final radius = size.height / 2;
    return Path()..addRRect(
      RRect.fromLTRBR(
        -size.height,
        0,
        size.width * progress,
        size.height,
        Radius.circular(radius),
      ),
    );
  }

  @override
  bool shouldReclip(_FillClipper oldClipper) => oldClipper.progress != progress;
}
