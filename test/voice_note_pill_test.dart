import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portal_labs/portal_labs.dart';

void main() {
  late List<String> events;

  setUp(() => events = []);

  Widget pill(
    VoiceNotePhase phase, {
    bool busy = false,
    bool reduced = false,
    double width = 320,
    Duration position = Duration.zero,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: SizedBox(
              width: width,
              child: VoiceNotePill(
                phase: phase,
                duration: const Duration(milliseconds: 2990),
                position: position,
                busy: busy,
                onRecord: () => events.add('record'),
                onConfirm: () => events.add('finish'),
                onDiscard: () => events.add('discard'),
                onPlay: () => events.add('play'),
                onStop: () => events.add('stop'),
                onSend: () => events.add('send'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('records, confirms, previews, stops, replays and sends', (
    tester,
  ) async {
    await tester.pumpWidget(pill(VoiceNotePhase.idle));
    expect(find.byTooltip('Discard voice note'), findsNothing);
    await tester.tap(find.byTooltip('Record voice note'));
    await tester.pumpWidget(pill(VoiceNotePhase.recording));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.bySemanticsLabel('Recording'), findsOneWidget);
    await tester.tap(find.byTooltip('Finish recording'));
    await tester.pumpWidget(pill(VoiceNotePhase.preview));
    await tester.pumpAndSettle();
    expect(find.text('03s'), findsOneWidget);
    await tester.tap(find.byTooltip('Play voice note'));
    await tester.pumpWidget(
      pill(VoiceNotePhase.playing, position: const Duration(seconds: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.text('02s'), findsOneWidget);
    await tester.tap(find.byTooltip('Stop playback'));
    await tester.pumpWidget(pill(VoiceNotePhase.preview));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Play voice note'));
    await tester.pumpWidget(
      pill(VoiceNotePhase.playing, position: const Duration(seconds: 4)),
    );
    await tester.pumpAndSettle();
    expect(find.text('00s'), findsOneWidget);
    await tester.tap(find.byTooltip('Send voice note'));
    expect(events, ['record', 'finish', 'play', 'stop', 'play', 'send']);
  });

  testWidgets('discard works in every expanded phase and returns to the mic', (
    tester,
  ) async {
    for (final phase in VoiceNotePhase.values.skip(1)) {
      await tester.pumpWidget(pill(phase));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.tap(find.byTooltip('Discard voice note'));
      await tester.pumpWidget(pill(VoiceNotePhase.idle));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Record voice note'), findsOneWidget);
      expect(find.byTooltip('Discard voice note'), findsNothing);
    }
    expect(events, ['discard', 'discard', 'discard']);
  });

  testWidgets('pending operation suppresses repeated actions', (tester) async {
    await tester.pumpWidget(pill(VoiceNotePhase.preview, busy: true));
    await tester.tap(find.byTooltip('Send voice note'));
    await tester.tap(find.byTooltip('Discard voice note'));
    expect(find.byTooltip('Play voice note'), findsNothing);
    expect(events, isEmpty);
  });

  testWidgets(
    'narrow layout settles without a continuous ticker in reduced motion',
    (tester) async {
      await tester.pumpWidget(pill(VoiceNotePhase.recording, width: 160));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(
        pill(VoiceNotePhase.recording, reduced: true, width: 160),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Finish recording'));
      expect(events, ['finish']);
      expect(tester.takeException(), isNull);
    },
  );
}
