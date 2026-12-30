# Playback Controls

![Playback Controls interaction reference](../gifs/playback_controls.gif)

Drag across the timeline and the track opens up under your finger. The pins
fade away, the playhead grows taller and the little coloured sections spread
out. Lift your finger to jump to that spot.

#### Key Features

- **Segments and pins**: Give each speaker a colour, or pin the moments you want to revisit.
- **Playback controls**: Skip in either direction, change the speed or switch between play and pause.
- **Scrubbing**: Use `onScrub` for a live preview. Keep the actual seek in `onSeek` so the player doesn't jump on every frame.

#### Integration

```dart
import 'package:flutter/material.dart';
import 'package:portal_labs/portal_labs.dart';

PlaybackControls(
  position: position,
  duration: duration,
  isPlaying: isPlaying,
  onPlayPause: togglePlayback,
  onSeek: player.seek,
  onPin: addBookmark,
  onScrub: previewTranscript,
  onScrubCancel: clearPreview,
  speed: speed,
  onSpeedTap: cycleSpeed,
  onSettingsTap: showPlaybackSettings,
  segments: const [
    TimelineSegment(
      start: Duration(seconds: 51),
      end: Duration(seconds: 90),
      color: Color(0xFFCB87E3),
    ),
  ],
  pins: const [Duration(seconds: 15)],
)
```

The [showcase](../../example/lib/showcases/playback_controls_showcase.dart)
uses a timer and a sample conversation. Tap a line to jump to that part
of the conversation. Hold anywhere on the track to pin a moment, even
between speakers. Tap the pin above the track to get back there, or open
**Pins** to browse and remove bookmarks.

The demo keeps pins only while the screen is open. In your app, save the
time from `onPin` against the recording and pass a new list back in `pins`.
Clear the transcript preview on both seek and cancellation.
Tap the settings icon to change the skip interval. In your app, pass in
the position, duration and playing state from your player.

Just need the timeline? Use `SegmentedScrubber` on its own. You can tweak
the zoom and timing with `PlaybackControlsStyle.scrubZoom` and `expandDuration`.
