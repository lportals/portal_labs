import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portal_labs/portal_labs.dart';

void main() {
  Widget host({
    VoidCallback? onPlayPause,
    ValueChanged<Duration>? onSeek,
    Duration duration = const Duration(seconds: 314),
    ValueChanged<Duration>? onScrub,
    ValueChanged<Duration>? onPin,
    List<Duration> pins = const [],
  }) {
    return MaterialApp(
      home: Scaffold(
        body: PlaybackControls(
          position: const Duration(seconds: 110),
          duration: duration,
          onScrub: onScrub,
          onPin: onPin,
          pins: pins,
          isPlaying: true,
          onPlayPause: onPlayPause ?? () {},
          onSeek: onSeek ?? (_) {},
        ),
      ),
    );
  }

  testWidgets(
    'holding creates a pin without seeking, tapping it seeks exactly',
    (tester) async {
      final pins = <Duration>[];
      final seeks = <Duration>[];
      await tester.pumpWidget(host(onPin: pins.add, onSeek: seeks.add));
      final rect = tester.getRect(find.byType(SegmentedScrubber));
      final point = Offset(rect.center.dx, rect.top + 36);
      await tester.longPressAt(point);
      expect(pins, const [Duration(seconds: 157)]);
      expect(seeks, isEmpty);
      await tester.pumpWidget(host(pins: pins, onSeek: seeks.add));
      await tester.tapAt(point + const Offset(8, -25));
      expect(seeks.single, pins.single);
      await tester.tapAt(point + const Offset(8, 0));
      expect(seeks.last, greaterThan(pins.single));
    },
  );

  testWidgets('shows elapsed and remaining time', (WidgetTester tester) async {
    await tester.pumpWidget(host());
    expect(find.text('01:50'), findsOneWidget);
    expect(find.text('-03:24'), findsOneWidget);
  });

  testWidgets('play button and skip buttons fire', (WidgetTester tester) async {
    int toggles = 0;
    final List<Duration> seeks = <Duration>[];
    await tester.pumpWidget(
      host(onPlayPause: () => toggles++, onSeek: seeks.add),
    );

    await tester.tap(find.byIcon(Icons.forward_5_rounded));
    await tester.tap(find.byIcon(Icons.replay_5_rounded));
    await tester.tap(find.byType(AnimatedIcon));
    await tester.pumpAndSettle();

    expect(toggles, 1);
    expect(seeks, const <Duration>[
      Duration(seconds: 115),
      Duration(seconds: 105),
    ]);
  });

  testWidgets('cancelling a drag discards its preview without seeking', (
    tester,
  ) async {
    final previews = <Duration>[];
    final seeks = <Duration>[];
    await tester.pumpWidget(host(onScrub: previews.add, onSeek: seeks.add));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SegmentedScrubber)),
    );
    await gesture.moveBy(const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(previews, isNotEmpty);
    expect(find.text('01:50'), findsNothing);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(seeks, isEmpty);
    expect(find.text('01:50'), findsOneWidget);
  });

  testWidgets('unknown duration disables seeking until media is ready', (
    tester,
  ) async {
    final seeks = <Duration>[];
    await tester.pumpWidget(host(duration: Duration.zero, onSeek: seeks.add));
    await tester.tap(find.byIcon(Icons.forward_5_rounded));
    await tester.tap(find.byType(SegmentedScrubber));
    expect(seeks, isEmpty);
  });

  testWidgets('dragging seeks once, on release', (WidgetTester tester) async {
    final List<Duration> seeks = <Duration>[];
    await tester.pumpWidget(host(onSeek: seeks.add));

    final Rect rect = tester.getRect(find.byType(SegmentedScrubber));
    final TestGesture gesture = await tester.startGesture(
      Offset(rect.center.dx, rect.top + 36),
    );
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveTo(Offset(rect.right, rect.top + 36));
    await tester.pump();
    expect(seeks, isEmpty);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(seeks, const <Duration>[Duration(seconds: 314)]);
  });
}
