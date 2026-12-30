import 'package:flutter/material.dart';

/// Theme overrides for the voice note controls.
@immutable
class VoiceNotePillStyle {
  /// Creates a style with automatic light and dark foregrounds.
  const VoiceNotePillStyle({
    this.accent = const Color(0xFFFF332B),
    this.foreground,
    this.outline,
    this.enableHaptics = true,
  });

  /// Waveform, progress stroke and active playback color.
  final Color accent;

  /// Optional text and icon color.
  final Color? foreground;

  /// Optional control border color.
  final Color? outline;

  /// Whether taps provide selection feedback.
  final bool enableHaptics;
}
