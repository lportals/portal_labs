import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../models/playback_controls_style.dart';
import '../models/timeline_segment.dart';

/// Paints the timeline. [expansion] goes from 0 (resting) to 1 (scrubbing).
class ScrubberPainter extends CustomPainter {
  /// Creates the painter.
  ScrubberPainter({
    required this.fraction,
    required this.expansion,
    required this.duration,
    required this.segments,
    required this.pins,
    required this.style,
  });

  /// Playhead position from 0 to 1.
  final double fraction;

  /// Scrub transition progress.
  final double expansion;

  /// Total media length.
  final Duration duration;

  /// Coloured spans.
  final List<TimelineSegment> segments;

  /// Bookmarked moments.
  final List<Duration> pins;

  /// Visual configuration.
  final PlaybackControlsStyle style;

  double _fractionOf(Duration time) => duration <= Duration.zero
      ? 0
      : (time.inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final double width = math.max(0, size.width - style.trackInset * 2);
    final double centerY = size.height / 2;
    final double headX = style.trackInset + fraction * width;
    final double zoom = lerpDouble(1, style.scrubZoom, expansion)!;
    final double trackHeight = lerpDouble(11, 16, expansion)!;

    // Zoom around the playhead, so the finger stays on the same moment.
    double xOf(double f) => headX + (f - fraction) * width * zoom;

    final Rect bounds = Offset.zero & size;
    if (expansion > 0) {
      canvas.save();
      canvas.clipRect(bounds);
      canvas.saveLayer(bounds, Paint());
    }

    final Rect track = Rect.fromLTRB(
      xOf(0),
      centerY - trackHeight / 2,
      xOf(1),
      centerY + trackHeight / 2,
    );
    final RRect trackShape = RRect.fromRectAndRadius(
      track,
      Radius.circular(trackHeight / 2),
    );
    canvas.drawRRect(trackShape, Paint()..color = style.trackColor);

    canvas.save();
    canvas.clipRRect(trackShape);
    final double barHeight = trackHeight - 3;
    for (final TimelineSegment segment in segments) {
      final double left = xOf(_fractionOf(segment.start));
      final double right = math.max(
        xOf(_fractionOf(segment.end)),
        left + barHeight,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          centerY - barHeight / 2,
          right,
          centerY + barHeight / 2,
          Radius.circular(barHeight / 2),
        ),
        Paint()..color = segment.color,
      );
    }
    canvas.restore();

    // Gap that opens around the playhead while scrubbing.
    if (expansion > 0) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(headX, centerY),
          width: 13 * expansion,
          height: trackHeight + 2,
        ),
        Paint()..blendMode = BlendMode.clear,
      );
    }

    // Soft edges for the magnified track.
    if (expansion > 0 && size.width > 0) {
      final double edge =
          (style.trackInset * 2 / size.width).clamp(0.0, 0.3) * expansion;
      canvas.drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(
            colors: const <Color>[
              Color(0x00FFFFFF),
              Color(0xFFFFFFFF),
              Color(0xFFFFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: <double>[0, edge, 1 - edge, 1],
          ).createShader(bounds),
      );
    }
    if (expansion > 0) {
      canvas.restore();
      canvas.restore();
    }

    _paintPins(canvas, width, centerY);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(headX, centerY),
          width: lerpDouble(3.5, 5, expansion)!,
          height: lerpDouble(32, 64, expansion)!,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = style.playheadColor,
    );
  }

  void _paintPins(Canvas canvas, double width, double centerY) {
    final double opacity = (1 - expansion * 2).clamp(0.0, 1.0);
    if (opacity == 0) {
      return;
    }
    const IconData icon = Icons.push_pin;
    for (final Duration pin in pins) {
      final TextPainter painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: 14,
            color: style.mutedColor.withValues(alpha: opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          style.trackInset + _fractionOf(pin) * width - painter.width / 2,
          centerY - 32,
        ),
      );
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(ScrubberPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.expansion != expansion ||
      oldDelegate.duration != duration ||
      oldDelegate.segments != segments ||
      oldDelegate.pins != pins ||
      oldDelegate.style != style;
}
