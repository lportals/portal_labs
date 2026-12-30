import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portal_labs_example/showcases/playback_controls_showcase.dart';

void main() {
  testWidgets('pin a moment, seek by transcript, revisit and remove the pin', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PlaybackControlsShowcase()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pin current moment'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('There it is.'));
    await tester.pumpAndSettle();
    expect(find.text('-03:36'), findsOneWidget);
    await tester.tap(find.text('Pins (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('01:50'));
    await tester.pumpAndSettle();
    expect(find.text('-03:24'), findsOneWidget);
    await tester.tap(find.text('Pins (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove pin at 01:50'));
    await tester.pumpAndSettle();
    expect(find.text('Pins (2)'), findsOneWidget);
  });

  testWidgets('skip interval and speed control the demo timeline', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: PlaybackControlsShowcase()),
    );

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    for (final seconds in [5, 10, 30]) {
      expect(find.text('$seconds seconds'), findsOneWidget);
    }
    await tester.tap(find.text('10 seconds'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.forward_10_rounded));
    await tester.pumpAndSettle();
    expect(find.text('02:00'), findsOneWidget);

    await tester.tap(find.text('1x'));
    await tester.pumpAndSettle();
    expect(find.text('1.5x'), findsOneWidget);
    await tester.tap(find.byType(AnimatedIcon));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('02:03'), findsOneWidget);
    await tester.tap(find.byType(AnimatedIcon));
    await tester.pumpAndSettle();
  });
}
