import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/portal_animations.dart';
import 'models/voice_note_pill_style.dart';

/// The state reported by the host recorder and player.
enum VoiceNotePhase {
  /// Ready to request microphone access.
  idle,

  /// Capturing audio.
  recording,

  /// A draft is available to play, discard or send.
  preview,

  /// The draft is playing.
  playing,
}

/// A controlled voice note recorder and preview. Audio stays with the host.
///
/// Change [phase] only after the corresponding audio operation succeeds.
/// Set [busy] during permission requests, transitions and uploads.
class VoiceNotePill extends StatelessWidget {
  /// Creates a voice note pill.
  const VoiceNotePill({
    super.key,
    required this.phase,
    required this.onRecord,
    required this.onDiscard,
    required this.onConfirm,
    required this.onPlay,
    required this.onStop,
    required this.onSend,
    this.duration = Duration.zero,
    this.position = Duration.zero,
    this.maxDuration = const Duration(seconds: 10),
    this.level = 0.6,
    this.busy = false,
    this.style = const VoiceNotePillStyle(),
  }) : assert(level >= 0 && level <= 1);

  /// Current mode of the audio session.
  final VoiceNotePhase phase;

  /// Elapsed recording time or total length of the draft.
  final Duration duration;

  /// Current playback position.
  final Duration position;

  /// Recording length represented by one complete outline. Enforced by the host.
  final Duration maxDuration;

  /// Normalized microphone amplitude from silence (0) to peak (1).
  final double level;

  /// Locks all controls while the host processes a request.
  final bool busy;

  /// Requests a new recording.
  final VoidCallback onRecord;

  /// Cancels recording or discards the draft, including during playback.
  final VoidCallback onDiscard;

  /// Finishes recording and prepares a preview.
  final VoidCallback onConfirm;

  /// Starts playback from the beginning.
  final VoidCallback onPlay;

  /// Stops playback and returns to the preview.
  final VoidCallback onStop;

  /// Accepts the draft, stopping playback if needed.
  final VoidCallback onSend;

  /// Colors and interaction preferences.
  final VoiceNotePillStyle style;

  @override
  Widget build(BuildContext context) {
    final idle = phase == VoiceNotePhase.idle;
    final recording = phase == VoiceNotePhase.recording;
    final playing = phase == VoiceNotePhase.playing;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink =
        style.foreground ?? (dark ? Colors.white : const Color(0xFF202020));
    final border =
        style.outline ?? (dark ? Colors.white24 : const Color(0xFFE3E3E9));
    final accent = style.accent;
    final remaining = playing ? duration - position : duration;
    final seconds = math.max(0, (remaining.inMilliseconds / 1000).ceil());
    final label = '${seconds.toString().padLeft(2, '0')}s';
    final transition = reduced
        ? Duration.zero
        : const Duration(milliseconds: 170);

    VoidCallback? action(VoidCallback callback) {
      if (busy) return null;
      return () {
        if (style.enableHaptics) HapticFeedback.selectionClick();
        callback();
      };
    }

    Widget button(String tooltip, Widget icon, VoidCallback? callback) {
      return IconButton(
        tooltip: tooltip,
        onPressed: callback,
        color: ink,
        disabledColor: ink,
        style: IconButton.styleFrom(
          shape: const StadiumBorder(),
          side: BorderSide(color: border, width: 1.4),
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: icon,
      );
    }

    final center = switch (phase) {
      VoiceNotePhase.idle => button(
        'Record voice note',
        const Icon(Icons.mic_rounded),
        action(onRecord),
      ),
      VoiceNotePhase.recording => Semantics(
        label: 'Recording',
        value: '$seconds seconds',
        child: _Waveform(
          accent: accent,
          border: border,
          level: level,
          progress:
              (duration.inMicroseconds /
                      math.max(1, maxDuration.inMicroseconds))
                  .clamp(0.0, 1.0),
          reduced: reduced,
        ),
      ),
      _ => button(
        playing ? 'Stop playback' : 'Play voice note',
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: 26,
                  color: playing ? accent : ink,
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                    color: playing ? accent : ink,
                  ),
                ),
              ],
            ),
          ),
        ),
        action(playing ? onStop : onPlay),
      ),
    };

    return RepaintBoundary(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: idle ? 0 : 1),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 680),
          curve: const PortalSpringCurve(stiffness: 215, damping: 18),
          builder: (context, expansion, child) {
            final offset = 76 * expansion;
            final opacity = (expansion * 2).clamp(0.0, 1.0);
            return SizedBox(
              width: 216,
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (opacity > 0)
                    Opacity(
                      opacity: opacity,
                      child: IgnorePointer(
                        ignoring: idle,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Transform.translate(
                              offset: Offset(84 - offset, 0),
                              child: button(
                                'Discard voice note',
                                const Icon(Icons.close_rounded),
                                action(onDiscard),
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(offset - 84, 0),
                              child: button(
                                recording
                                    ? 'Finish recording'
                                    : 'Send voice note',
                                AnimatedSwitcher(
                                  duration: transition,
                                  child: recording
                                      ? const Icon(
                                          Icons.check_rounded,
                                          key: ValueKey('finish'),
                                        )
                                      : const Icon(
                                          Icons.near_me_rounded,
                                          key: ValueKey('send'),
                                        ),
                                ),
                                action(recording ? onConfirm : onSend),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SizedBox(
                    width: 48 + 44 * expansion.clamp(0, 1),
                    height: 48,
                    child: child,
                  ),
                ],
              ),
            );
          },
          child: AnimatedSwitcher(
            duration: transition,
            layoutBuilder: (current, past) => Stack(
              fit: StackFit.expand,
              children: [
                for (final item in past)
                  ExcludeSemantics(child: IgnorePointer(child: item)),
                ?current,
              ],
            ),
            transitionBuilder: (child, animation) => AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                final blur = (1 - animation.value) * 4;
                return Opacity(
                  opacity: animation.value,
                  child: blur == 0
                      ? child
                      : ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: blur,
                            sigmaY: blur,
                          ),
                          child: child,
                        ),
                );
              },
              child: child,
            ),
            child: KeyedSubtree(
              key: ValueKey(phase),
              child: busy
                  ? Center(
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ink,
                          value: reduced ? 0.65 : null,
                        ),
                      ),
                    )
                  : center,
            ),
          ),
        ),
      ),
    );
  }
}

class _Waveform extends StatefulWidget {
  const _Waveform({
    required this.accent,
    required this.border,
    required this.level,
    required this.progress,
    required this.reduced,
  });

  final Color accent;
  final Color border;
  final double level;
  final double progress;
  final bool reduced;

  @override
  State<_Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<_Waveform>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.reduced) _pulse.repeat();
  }

  @override
  void didUpdateWidget(_Waveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reduced != widget.reduced) {
      widget.reduced ? _pulse.stop() : _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _WavePainter(widget, _pulse));
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.wave, this.pulse) : super(repaint: pulse);

  final _Waveform wave;
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1);
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(24));
    final paint = Paint()..color = wave.accent.withValues(alpha: 0.12);
    canvas.drawRRect(shape, paint);
    final t = pulse.value * 2 * math.pi;
    if (!wave.reduced) {
      final center = rect.center + Offset(math.sin(t) * 30, math.cos(t) * 10);
      paint.shader = ui.Gradient.radial(center, 28, [
        Colors.white.withValues(alpha: 0.28),
        Colors.transparent,
      ]);
      canvas.drawRRect(shape, paint);
      paint.shader = null;
    }
    paint
      ..style = PaintingStyle.stroke
      ..color = wave.border
      ..strokeWidth = 1.4;
    canvas.drawRRect(shape, paint);

    // Start at three o'clock, then trace the lower edge clockwise.
    final radius = rect.height / 2;
    final right = Rect.fromCircle(
      center: rect.centerRight - Offset(radius, 0),
      radius: radius,
    );
    final left = Rect.fromCircle(
      center: rect.centerLeft + Offset(radius, 0),
      radius: radius,
    );
    final outline = Path()
      ..arcTo(right, 0, math.pi / 2, true)
      ..arcTo(left, math.pi / 2, math.pi, false)
      ..arcTo(right, -math.pi / 2, math.pi / 2, false);
    final metric = outline.computeMetrics().first;
    paint
      ..color = wave.accent
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;
    canvas.drawPath(
      metric.extractPath(0, wave.progress * metric.length),
      paint,
    );
    paint.strokeWidth = 4;
    for (var i = -2; i <= 2; i++) {
      final energy = wave.reduced
          ? 0.9 - i.abs() * 0.3
          : 0.5 + 0.3 * math.sin(4 * t + i * 1.7) + 0.2 * math.cos(7 * t - i);
      final dy = Offset(0, 0.4 + energy * (wave.reduced ? 9 : 11 * wave.level));
      final center = rect.center + Offset(8.5 * i, 0);
      canvas.drawLine(center - dy, center + dy, paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => oldDelegate.wave != wave;
}
