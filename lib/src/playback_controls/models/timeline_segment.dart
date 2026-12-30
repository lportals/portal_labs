import 'package:flutter/material.dart';

/// A coloured span on the playback timeline, such as one speaker's turn.
class TimelineSegment {
  /// Creates a segment from [start] to [end].
  const TimelineSegment({
    required this.start,
    required this.end,
    required this.color,
  });

  /// Where the segment begins.
  final Duration start;

  /// Where the segment ends. Very short segments are drawn as dots.
  final Duration end;

  /// Fill colour of the segment.
  final Color color;
}
