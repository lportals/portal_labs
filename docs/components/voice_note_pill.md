# Voice Note Pill

Tap the mic and the pill opens into a waveform. Tap the check mark to
keep the take, play it back, or use the cross to start over.

The [showcase](../../example/lib/showcases/voice_note_pill_showcase.dart)
uses a ten-second clock. It never opens your microphone or sends audio.

The widget is controlled: connect the following values and callbacks to your
audio service, and rebuild when they change.

```dart
VoiceNotePill(
  phase: phase,
  busy: busy,
  duration: duration,
  position: position,
  level: level,
  maxDuration: const Duration(seconds: 10),
  onRecord: startRecording,
  onConfirm: finishRecording,
  onPlay: playDraft,
  onStop: stopPlayback,
  onDiscard: discardDraft,
  onSend: sendDraft,
)
```

| VoiceNotePhase | Host behavior |
| --- | --- |
| idle | Ask for permission on tap. Stay idle if denied. |
| recording | Pass elapsed time and amplitude (0 to 1). The outline shows elapsed time divided by maxDuration; the host enforces the limit. |
| preview | Pass the total duration. Play starts from zero. |
| playing | Update position for the remaining time. Return to preview on completion or stop. |

Set `busy` during asynchronous operations. Stop any active audio before discarding
or sending. Return to idle on success and keep the draft on upload failure.
Release the microphone, player and temporary recording when leaving the screen.

Use `VoiceNotePillStyle` to override the accent, foreground, outline and haptics.
Allow 216 by 48 logical pixels for the animation. The pill scales down if space
is constrained. With reduced motion, the waveform is static and progress remains visible.
