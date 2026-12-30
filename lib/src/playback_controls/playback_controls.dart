import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/playback_controls_style.dart';
import 'models/timeline_segment.dart';
import 'widgets/segmented_scrubber.dart';

export 'models/playback_controls_style.dart';
export 'models/timeline_segment.dart';
export 'widgets/segmented_scrubber.dart';

/// Audio or podcast transport: a segmented scrubber with speed, skip,
/// play/pause and settings buttons.
///
/// The widget does not play media. Pass the player's state in and react to the
/// callbacks.
class PlaybackControls extends StatelessWidget {
  /// Creates the controls.
  const PlaybackControls({
    super.key,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.onPlayPause,
    required this.onSeek,
    this.onScrub,
    this.onScrubCancel,
    this.onPin,
    this.segments = const <TimelineSegment>[],
    this.pins = const <Duration>[],
    this.speed = 1,
    this.onSpeedTap,
    this.onSettingsTap,
    this.skipSeconds = 5,
    this.style = const PlaybackControlsStyle(),
  });

  /// Current playback position.
  final Duration position;

  /// Total media length.
  final Duration duration;

  /// Whether media is playing.
  final bool isPlaying;

  /// Toggles playback.
  final VoidCallback onPlayPause;

  /// Seek request from the scrubber or skip buttons.
  final ValueChanged<Duration> onSeek;

  /// Live position while dragging.
  final ValueChanged<Duration>? onScrub;

  /// Discard an external preview when a drag ends without a seek.
  final VoidCallback? onScrubCancel;

  /// Requests a bookmark at the held position. Supply the updated [pins].
  final ValueChanged<Duration>? onPin;

  /// Coloured spans on the timeline.
  final List<TimelineSegment> segments;

  /// Bookmarked moments.
  final List<Duration> pins;

  /// Playback rate shown on the speed button.
  final double speed;

  /// Speed button action. The button is disabled when null.
  final VoidCallback? onSpeedTap;

  /// Settings button action. The button is disabled when null.
  final VoidCallback? onSettingsTap;

  /// Seconds moved by the skip buttons.
  final int skipSeconds;

  /// Visual configuration.
  final PlaybackControlsStyle style;

  void _skip(int seconds) {
    final Duration next = position + Duration(seconds: seconds);
    onSeek(
      next < Duration.zero
          ? Duration.zero
          : (next > duration ? duration : next),
    );
  }

  IconData get _replayIcon => switch (skipSeconds) {
    5 => Icons.replay_5_rounded,
    10 => Icons.replay_10_rounded,
    30 => Icons.replay_30_rounded,
    _ => Icons.replay_rounded,
  };

  IconData get _forwardIcon => switch (skipSeconds) {
    5 => Icons.forward_5_rounded,
    10 => Icons.forward_10_rounded,
    30 => Icons.forward_30_rounded,
    _ => Icons.fast_forward_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final String speedText = speed == speed.roundToDouble()
        ? '${speed.round()}x'
        : '${speed}x';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SegmentedScrubber(
          position: position,
          duration: duration,
          onChanged: onScrub,
          onScrubCancel: onScrubCancel,
          onPin: onPin,
          onChangeEnd: onSeek,
          segments: segments,
          pins: pins,
          style: style,
        ),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _PressableButton(
                  label: 'Playback speed $speedText',
                  onTap: onSpeedTap,
                  style: style,
                  width: 48,
                  height: 48,
                  child: Text(
                    speedText,
                    style: TextStyle(
                      color: style.mutedColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                _PressableButton(
                  label: 'Back $skipSeconds seconds',
                  onTap: duration > Duration.zero
                      ? () => _skip(-skipSeconds)
                      : null,
                  style: style,
                  width: 60,
                  height: 60,
                  color: style.buttonColor,
                  child: Icon(
                    _replayIcon,
                    color: style.foregroundColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 8),
                _PressableButton(
                  label: isPlaying ? 'Pause' : 'Play',
                  onTap: onPlayPause,
                  style: style,
                  width: 98,
                  height: 72,
                  radius: 22,
                  color: style.buttonColor,
                  child: _PlayPauseIcon(
                    isPlaying: isPlaying,
                    color: style.foregroundColor,
                  ),
                ),
                const SizedBox(width: 8),
                _PressableButton(
                  label: 'Forward $skipSeconds seconds',
                  onTap: duration > Duration.zero
                      ? () => _skip(skipSeconds)
                      : null,
                  style: style,
                  width: 60,
                  height: 60,
                  color: style.buttonColor,
                  child: Icon(
                    _forwardIcon,
                    color: style.foregroundColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                _PressableButton(
                  label: 'Playback settings',
                  onTap: onSettingsTap,
                  style: style,
                  width: 48,
                  height: 48,
                  child: Icon(Icons.tune_rounded, color: style.mutedColor),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PressableButton extends StatefulWidget {
  const _PressableButton({
    required this.label,
    required this.onTap,
    required this.style,
    required this.width,
    required this.height,
    required this.child,
    this.color = Colors.transparent,
    this.radius = 999,
  });

  final String label;
  final VoidCallback? onTap;
  final PlaybackControlsStyle style;
  final double width;
  final double height;
  final Widget child;
  final Color color;
  final double radius;

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap != null) {
      setState(() => _pressed = value);
    }
  }

  void _tap() {
    if (widget.style.enableHaptics) {
      HapticFeedback.lightImpact();
    }
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onTap = widget.onTap == null ? null : _tap;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: widget.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: Container(
            width: widget.width,
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _PlayPauseIcon extends StatefulWidget {
  const _PlayPauseIcon({required this.isPlaying, required this.color});

  final bool isPlaying;
  final Color color;

  @override
  State<_PlayPauseIcon> createState() => _PlayPauseIconState();
}

class _PlayPauseIconState extends State<_PlayPauseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: widget.isPlaying ? 1 : 0,
  );

  @override
  void didUpdateWidget(_PlayPauseIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = widget.isPlaying ? 1 : 0;
      } else {
        widget.isPlaying ? _controller.forward() : _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedIcon(
    icon: AnimatedIcons.play_pause,
    progress: _controller,
    color: widget.color,
    size: 38,
  );
}
