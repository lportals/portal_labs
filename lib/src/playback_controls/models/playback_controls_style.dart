import 'package:flutter/material.dart';

/// Visual configuration for the playback controls and their scrubber.
class PlaybackControlsStyle {
  /// Creates a style. The defaults suit a black background.
  const PlaybackControlsStyle({
    this.trackColor = const Color(0xFF39373A),
    this.playheadColor = const Color(0xFFFFFFFF),
    this.buttonColor = const Color(0xFF1C1B1D),
    this.foregroundColor = const Color(0xFFFFFFFF),
    this.mutedColor = const Color(0xFF9A9A9E),
    this.trackInset = 24.0,
    this.scrubZoom = 1.45,
    this.expandDuration = const Duration(milliseconds: 260),
    this.enableHaptics = true,
  });

  /// Colour of the track behind the segments.
  final Color trackColor;

  /// Colour of the vertical playhead.
  final Color playheadColor;

  /// Fill of the skip and play/pause buttons.
  final Color buttonColor;

  /// Colour of button icons.
  final Color foregroundColor;

  /// Colour of time labels, speed text, settings icon and pins.
  final Color mutedColor;

  /// Horizontal space between the widget edge and the resting track. The
  /// zoomed track bleeds into this space while scrubbing.
  final double trackInset;

  /// How much the timeline magnifies while scrubbing. `1` disables zoom.
  final double scrubZoom;

  /// Duration of the expand and collapse transition.
  final Duration expandDuration;

  /// Whether to give haptic feedback.
  final bool enableHaptics;
}
