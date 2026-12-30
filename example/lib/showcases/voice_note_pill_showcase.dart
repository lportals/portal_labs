import 'package:flutter/material.dart';
import 'package:portal_labs/portal_labs.dart';

import '../showcase_shell.dart';

class VoiceNotePillShowcase extends StatefulWidget {
  const VoiceNotePillShowcase({super.key});

  @override
  State<VoiceNotePillShowcase> createState() => _VoiceNotePillShowcaseState();
}

class _VoiceNotePillShowcaseState extends State<VoiceNotePillShowcase>
    with SingleTickerProviderStateMixin {
  static const _limit = Duration(seconds: 10);
  VoiceNotePhase _phase = VoiceNotePhase.idle;
  Duration _duration = Duration.zero;
  late final AnimationController _clock =
      AnimationController(
        vsync: this,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _preview();
      });

  void _start(VoiceNotePhase phase) {
    setState(() => _phase = phase);
    _clock.duration = phase == VoiceNotePhase.recording ? _limit : _duration;
    _clock.forward(from: 0);
  }

  void _preview() {
    _clock.stop();
    if (_phase == VoiceNotePhase.recording) {
      _duration = _limit * _clock.value;
    }
    setState(() => _phase = VoiceNotePhase.preview);
  }

  void _reset() {
    _clock.reset();
    setState(() {
      _duration = Duration.zero;
      _phase = VoiceNotePhase.idle;
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ShowcaseShell(
    title: 'Voice Note Pill',
    description:
        'Try recording, previewing and discarding a voice note. The clock simulates audio without using your microphone.',
    codeSnippet: '''VoiceNotePill(
  phase: phase,
  duration: duration,
  position: position,
  level: microphoneLevel,
  onRecord: record,
  onConfirm: finish,
  onDiscard: discard,
  onPlay: play,
  onStop: stop,
  onSend: send,
)''',
    child: Center(
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) => VoiceNotePill(
          phase: _phase,
          duration: _phase == VoiceNotePhase.recording
              ? _limit * _clock.value
              : _duration,
          maxDuration: _limit,
          position: _duration * _clock.value,
          onRecord: () => _start(VoiceNotePhase.recording),
          onConfirm: _preview,
          onDiscard: _reset,
          onPlay: () => _start(VoiceNotePhase.playing),
          onStop: _preview,
          onSend: _reset,
        ),
      ),
    ),
  );
}
