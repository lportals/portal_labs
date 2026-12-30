import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/playback_controls_style.dart';
import '../models/timeline_segment.dart';
import 'scrubber_painter.dart';

/// A timeline that magnifies and grows while being scrubbed.
///
/// This is a controlled widget: update [position] from [onChangeEnd].
class SegmentedScrubber extends StatefulWidget {
  /// Creates a scrubber.
  const SegmentedScrubber({
    super.key,
    required this.position,
    required this.duration,
    required this.onChangeEnd,
    this.onChanged,
    this.onScrubCancel,
    this.onPin,
    this.segments = const <TimelineSegment>[],
    this.pins = const <Duration>[],
    this.style = const PlaybackControlsStyle(),
  });

  /// Current playback position.
  final Duration position;

  /// Total media length.
  final Duration duration;

  /// Called once when a drag or tap finishes. Seek here.
  final ValueChanged<Duration> onChangeEnd;

  /// Called continuously while dragging.
  final ValueChanged<Duration>? onChanged;

  /// Called when a drag is interrupted instead of committed.
  final VoidCallback? onScrubCancel;

  /// Requests a pin on long press. The caller owns the list of [pins].
  final ValueChanged<Duration>? onPin;

  /// Coloured spans.
  final List<TimelineSegment> segments;

  /// Bookmarked moments, shown above the resting track.
  final List<Duration> pins;

  /// Visual configuration.
  final PlaybackControlsStyle style;

  @override
  State<SegmentedScrubber> createState() => _SegmentedScrubberState();
}

class _SegmentedScrubberState extends State<SegmentedScrubber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.style.expandDuration,
  );
  late final CurvedAnimation _expansion = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  Duration? _dragPosition;

  Duration get _shown => _dragPosition ?? widget.position;

  double get _fraction => widget.duration <= Duration.zero
      ? 0
      : (_shown.inMicroseconds / widget.duration.inMicroseconds).clamp(
          0.0,
          1.0,
        );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateDuration();
  }

  @override
  void didUpdateWidget(SegmentedScrubber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style.expandDuration != widget.style.expandDuration) {
      _updateDuration();
    }
    if (widget.duration <= Duration.zero && _dragPosition != null) {
      _dragPosition = null;
      _controller.reset();
    }
  }

  void _updateDuration() {
    _controller.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.style.expandDuration;
  }

  @override
  void dispose() {
    _expansion.dispose();
    _controller.dispose();
    super.dispose();
  }

  Duration _positionAt(double dx) {
    final double width =
        (context.size?.width ?? 0) - widget.style.trackInset * 2;
    if (width <= 0) {
      return widget.position;
    }
    final double f = ((dx - widget.style.trackInset) / width).clamp(0.0, 1.0);
    return widget.duration * f;
  }

  void _tap(TapUpDetails details) {
    final point = details.localPosition;
    final width = context.size!.width - 2 * widget.style.trackInset;
    var target = _positionAt(point.dx);
    // Only snap in the marker lane. The bar below stays precise.
    if (point.dy < 24 && width > 0) {
      var nearest = 14.0;
      for (final pin in widget.pins) {
        final dx =
            widget.style.trackInset +
            width * (pin.inMicroseconds / widget.duration.inMicroseconds);
        final distance = (dx - point.dx).abs();
        if (distance < nearest) {
          nearest = distance;
          target = pin;
        }
      }
    }
    widget.onChangeEnd(_clamp(target));
  }

  void _pin(Duration time) {
    if (widget.style.enableHaptics) HapticFeedback.selectionClick();
    widget.onPin?.call(_clamp(time));
  }

  int _segmentAt(Duration time) => widget.segments.indexWhere(
    (TimelineSegment s) => time >= s.start && time <= s.end,
  );

  void _update(double dx) {
    final Duration next = _positionAt(dx);
    final int segment = _segmentAt(next);
    if (widget.style.enableHaptics &&
        segment >= 0 &&
        segment != _segmentAt(_shown)) {
      HapticFeedback.selectionClick();
    }
    setState(() => _dragPosition = next);
    widget.onChanged?.call(next);
  }

  void _start(DragStartDetails details) {
    if (widget.style.enableHaptics) {
      HapticFeedback.lightImpact();
    }
    _controller.forward();
    _update(details.localPosition.dx);
  }

  void _finish({required bool commit}) {
    final Duration? target = _dragPosition;
    if (target == null) {
      return;
    }
    _controller.reverse();
    setState(() => _dragPosition = null);
    if (commit) {
      widget.onChangeEnd(_clamp(target));
    } else {
      widget.onScrubCancel?.call();
    }
  }

  Duration _clamp(Duration time) => time < Duration.zero
      ? Duration.zero
      : (time > widget.duration ? widget.duration : time);

  static String _format(Duration time) {
    String two(int n) => n.toString().padLeft(2, '0');
    final String base =
        '${two(time.inMinutes.remainder(60))}:${two(time.inSeconds.remainder(60))}';
    return time.inHours > 0 ? '${time.inHours}:$base' : base;
  }

  @override
  Widget build(BuildContext context) {
    final canSeek = widget.duration > Duration.zero;
    final canPin = canSeek && widget.onPin != null;
    final Duration shown = _clamp(_shown);
    final TextStyle timeStyle = TextStyle(
      color: widget.style.mutedColor,
      fontSize: 12,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          slider: true,
          enabled: canSeek,
          label: 'Playback position',
          onLongPress: canPin ? () => _pin(shown) : null,
          hint: canPin ? 'Hold to pin a moment' : null,
          value: _format(shown),
          increasedValue: _format(_clamp(shown + const Duration(seconds: 5))),
          decreasedValue: _format(_clamp(shown - const Duration(seconds: 5))),
          onIncrease: !canSeek
              ? null
              : () => widget.onChangeEnd(
                  _clamp(shown + const Duration(seconds: 5)),
                ),
          onDecrease: !canSeek
              ? null
              : () => widget.onChangeEnd(
                  _clamp(shown - const Duration(seconds: 5)),
                ),
          // Flutter can deliver drag end after a system pointer cancellation.
          child: Listener(
            onPointerCancel: (_) => _finish(commit: false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: canSeek ? _tap : null,
              onLongPressStart: canPin
                  ? (details) => _pin(_positionAt(details.localPosition.dx))
                  : null,
              onHorizontalDragStart: canSeek ? _start : null,
              onHorizontalDragUpdate: !canSeek
                  ? null
                  : (DragUpdateDetails d) => _update(d.localPosition.dx),
              onHorizontalDragEnd: !canSeek
                  ? null
                  : (_) => _finish(commit: true),
              onHorizontalDragCancel: !canSeek
                  ? null
                  : () => _finish(commit: false),
              child: AnimatedBuilder(
                animation: _expansion,
                builder: (BuildContext context, _) => CustomPaint(
                  size: const Size(double.infinity, 72),
                  painter: ScrubberPainter(
                    fraction: _fraction,
                    expansion: _expansion.value,
                    duration: widget.duration,
                    segments: widget.segments,
                    pins: widget.pins,
                    style: widget.style,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.style.trackInset),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(_format(shown), style: timeStyle),
              Text('-${_format(widget.duration - shown)}', style: timeStyle),
            ],
          ),
        ),
      ],
    );
  }
}
