import 'dart:async';

import 'package:flutter/material.dart';
import 'package:portal_labs/portal_labs.dart';

import '../showcase_shell.dart';

class PlaybackControlsShowcase extends StatefulWidget {
  const PlaybackControlsShowcase({super.key});

  @override
  State<PlaybackControlsShowcase> createState() =>
      _PlaybackControlsShowcaseState();
}

class _PlaybackControlsShowcaseState extends State<PlaybackControlsShowcase> {
  static const Duration _total = Duration(seconds: 314);
  static const Color _purple = Color(0xFFCB87E3);
  static const Color _green = Color(0xFFD9F2A0);

  static final _segments = [
    _Cue(
      0,
      12,
      _purple,
      'What does a city sound like before anyone opens their doors?',
    ),
    _Cue(
      15,
      23,
      _green,
      'At five in the morning, the first thing you hear is the bakery.',
    ),
    _Cue(
      31,
      42,
      _purple,
      'I thought that low rumble was a train. Is that actually the oven?',
    ),
    _Cue(
      51,
      65,
      _green,
      'The mixer. We left the microphone on a flour sack, so you can hear the floor shaking.',
    ),
    _Cue(
      72,
      87,
      _green,
      'Then someone rolls the shutters up across the street. Listen for the little click at the end.',
    ),
    _Cue(
      98,
      108,
      _purple,
      'There it is. And just behind it, something that sounds like a bell.',
    ),
    _Cue(
      108,
      119,
      _green,
      'That bell is the first bicycle of the day. You can follow it all the way down the street.',
    ),
    _Cue(
      119,
      133,
      _purple,
      'I love how the sound gets smaller and smaller until the whole street goes quiet again.',
    ),
    _Cue(
      135,
      148,
      _green,
      'That quiet part nearly got cut. We kept it because of what happens next.',
    ),
    _Cue(
      158,
      176,
      _purple,
      'Now I can hear footsteps coming in from both sides. Where were you standing?',
    ),
    _Cue(
      180,
      198,
      _green,
      'Under the arch by the market. The stone makes one person sound like a crowd.',
    ),
    _Cue(
      204,
      222,
      _green,
      'We tried recording the same walk at noon, but the traffic covered every step.',
    ),
    _Cue(222, 235, _purple, 'Can we hear the morning recording one more time?'),
    _Cue(
      261,
      278,
      _green,
      'This time, listen past the footsteps. The radio in the shop is just starting up.',
    ),
    _Cue(
      284,
      298,
      _purple,
      'I missed that completely the first time. It feels like the street is waking up.',
    ),
    _Cue(
      303,
      314,
      _green,
      'And that is where we left the recorder until sunrise.',
    ),
  ];

  List<Duration> _pins = const [Duration(seconds: 15), Duration(seconds: 31)];
  Duration? _preview;

  void _seek(Duration position) => setState(() {
    _preview = null;
    _position = position;
  });

  void _pin(Duration time) {
    if (_pins.contains(time)) return;
    setState(() => _pins = [..._pins, time]..sort());
  }

  Future<void> _showPins() async {
    final time = await showModalBottomSheet<Duration>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: const Color(0xff1c1b1d),
      builder: (context) => StatefulBuilder(
        builder: (context, updateSheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text(
                  'Pinned moments',
                  style: TextStyle(color: Colors.white, fontSize: 20),
                ),
              ),
              if (_pins.isEmpty)
                const ListTile(
                  title: Text(
                    'No pinned moments',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              for (final pin in _pins)
                ListTile(
                  leading: Text(
                    _stamp(pin),
                    style: const TextStyle(color: _green),
                  ),
                  title: Text(
                    _cueAt(pin)?.text ?? 'Between speakers',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.pop(context, pin),
                  trailing: IconButton(
                    tooltip: 'Remove pin at ${_stamp(pin)}',
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      setState(() => _pins = [..._pins]..remove(pin));
                      updateSheet(() {});
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && time != null) _seek(time);
  }

  _Cue? _cueAt(Duration time) {
    for (final cue in _segments) {
      if (time >= cue.start && time < cue.end) return cue;
    }
    return null;
  }

  Duration _position = const Duration(seconds: 110);
  bool _playing = false;
  double _speed = 1;
  int _skipSeconds = 5;
  Timer? _timer;

  Future<void> _showSettings() async {
    final seconds = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(
                'Skip interval',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final value in [5, 10, 30])
              ListTile(
                title: Text('$value seconds'),
                selected: value == _skipSeconds,
                trailing: value == _skipSeconds
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    );
    if (mounted && seconds != null) setState(() => _skipSeconds = seconds);
  }

  void _toggle() {
    setState(() => _playing = !_playing);
    _timer?.cancel();
    if (_playing) {
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        final Duration next =
            _position + Duration(milliseconds: (100 * _speed).round());
        setState(() => _position = next > _total ? Duration.zero : next);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShowcaseShell(
      title: 'Playback Controls',
      description:
          'Tap a line to seek, or hold the track to pin any moment. The sample transcript runs without audio.',
      backgroundColor: Colors.black,
      codeSnippet: '''
PlaybackControls(
  position: position,
  duration: duration,
  isPlaying: isPlaying,
  onPlayPause: togglePlayback,
  onSeek: player.seek,
  segments: segments,
  pins: pins,
  onPin: addBookmark,
  onScrub: previewTranscript,
  onScrubCancel: clearPreview,
)
''',
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final time = _preview ?? _position;
                final compact = bounds.maxHeight < 320;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Transcript',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _showPins,
                            style: TextButton.styleFrom(
                              foregroundColor: _green,
                            ),
                            icon: const Icon(Icons.push_pin_rounded, size: 17),
                            label: Text('Pins (${_pins.length})'),
                          ),
                          IconButton(
                            tooltip: 'Pin current moment',
                            onPressed: _pins.contains(time)
                                ? null
                                : () => _pin(time),
                            disabledColor: _green,
                            color: Colors.white,
                            icon: Icon(
                              _pins.contains(time)
                                  ? Icons.check_rounded
                                  : Icons.add_circle_outline_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _Transcript(
                        cues: _segments,
                        active: _cueAt(time),
                        position: time,
                        onSeek: _seek,
                      ),
                    ),
                    if (!compact)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PlaybackControls(
                          position: _position,
                          duration: _total,
                          isPlaying: _playing,
                          onPlayPause: _toggle,
                          onSeek: _seek,
                          onPin: _pin,
                          onScrub: (time) => setState(() => _preview = time),
                          onScrubCancel: () => setState(() => _preview = null),
                          segments: _segments,
                          pins: _pins,
                          speed: _speed,
                          skipSeconds: _skipSeconds,
                          onSettingsTap: _showSettings,
                          onSpeedTap: () => setState(
                            () => _speed = _speed >= 2 ? 1 : _speed + 0.5,
                          ),
                        ),
                      )
                    else
                      SegmentedScrubber(
                        position: _position,
                        duration: _total,
                        segments: _segments,
                        pins: _pins,
                        onPin: _pin,
                        onChangeEnd: _seek,
                        onChanged: (time) => setState(() => _preview = time),
                        onScrubCancel: () => setState(() => _preview = null),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

String _stamp(Duration time) =>
    '${time.inMinutes.toString().padLeft(2, '0')}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

class _Cue extends TimelineSegment {
  _Cue(int from, int to, Color color, this.text)
    : super(
        start: Duration(seconds: from),
        end: Duration(seconds: to),
        color: color,
      );

  final String text;
  String get speaker =>
      color == _PlaybackControlsShowcaseState._green ? 'Sam' : 'Maya';
}

class _Transcript extends StatefulWidget {
  const _Transcript({
    required this.cues,
    required this.active,
    required this.position,
    required this.onSeek,
  });

  final List<_Cue> cues;
  final _Cue? active;
  final Duration position;
  final ValueChanged<Duration> onSeek;

  @override
  State<_Transcript> createState() => _TranscriptState();
}

class _TranscriptState extends State<_Transcript> {
  final _anchor = GlobalKey();

  // In a silent gap, keep the previous speaker in view without highlighting it.
  _Cue _current(Duration position) => widget.cues.lastWhere(
    (cue) => cue.start <= position,
    orElse: () => widget.cues.first,
  );

  @override
  void initState() {
    super.initState();
    _follow(animate: false);
  }

  @override
  void didUpdateWidget(_Transcript oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_current(oldWidget.position) != _current(widget.position)) {
      _follow(animate: true);
    }
  }

  void _follow({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _anchor.currentContext;
      if (row == null) return;
      Scrollable.ensureVisible(
        row,
        alignment: 0.45,
        curve: Curves.easeOutCubic,
        duration: animate && !MediaQuery.disableAnimationsOf(row)
            ? const Duration(milliseconds: 240)
            : Duration.zero,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = _current(widget.position);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
        stops: [0, 0.09, 0.84, 1],
      ).createShader,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 24, bottom: 48),
        child: Column(
          children: [
            for (final cue in widget.cues)
              InkWell(
                key: cue == current ? _anchor : null,
                onTap: () => widget.onSeek(cue.start),
                child: AnimatedOpacity(
                  opacity: widget.active == null
                      ? 0.74
                      : widget.active == cue
                      ? 1
                      : 0.6,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              cue.speaker,
                              style: TextStyle(
                                color: cue.color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _stamp(cue.start),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cue.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
