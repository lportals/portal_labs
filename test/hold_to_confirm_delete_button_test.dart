import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portal_labs/portal_labs.dart';

void main() {
  late int deletes;
  late int restores;
  late int expired;

  setUp(() {
    deletes = restores = expired = 0;
  });

  Widget demo({
    bool reduced = false,
    bool enabled = true,
    Future<bool> Function()? remove,
    FutureOr<bool> Function()? restore,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: HoldToConfirmDeleteButton(
              enabled: enabled,
              onDelete:
                  remove ??
                  () {
                    deletes++;
                    return true;
                  },
              onUndo:
                  restore ??
                  () {
                    restores++;
                    return true;
                  },
              onExpired: () => expired++,
            ),
          ),
        ),
      ),
    );
  }

  Future<TestGesture> press(WidgetTester tester) => tester.startGesture(
    tester.getCenter(find.byType(HoldToConfirmDeleteButton)),
  );

  testWidgets('failed undo does not restart the five-second window', (
    tester,
  ) async {
    await tester.pumpWidget(demo(restore: () => false));
    final gesture = await press(tester);
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Retry undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(expired, 1);
    await tester.pumpAndSettle();
    expect(find.text('Retry undo'), findsNothing);
  });

  for (final success in [true, false]) {
    testWidgets('late undo result is respected (success: $success)', (
      tester,
    ) async {
      final request = Completer<bool>();
      await tester.pumpWidget(demo(restore: () => request.future));
      final gesture = await press(tester);
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(seconds: 2));
      expect(expired, 0);
      request.complete(success);
      await tester.pumpAndSettle();
      expect(expired, success ? 0 : 1);
      expect(find.text('Retry undo'), findsNothing);
    });
  }

  testWidgets('keyboard release cancels, full hold confirms without undo', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HoldToConfirmDeleteButton(
              onDelete: () {
                deletes++;
                return true;
              },
              onExpired: () => expired++,
            ),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(deletes, 0);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(deletes, 1);
    expect(expired, 1);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('a short hold, drag or cancelled pointer never deletes', (
    tester,
  ) async {
    await tester.pumpWidget(demo());
    final early = await press(tester);
    await tester.pump(const Duration(milliseconds: 990));
    await early.up();
    await tester.pumpAndSettle();
    final moved = await press(tester);
    await moved.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(seconds: 2));
    await moved.up();
    await (await press(tester)).cancel();
    await tester.pump(const Duration(seconds: 2));
    expect(deletes, 0);
  });

  testWidgets('full hold fires once and undo restores the action', (
    tester,
  ) async {
    await tester.pumpWidget(demo());
    final gesture = await press(tester);
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 700));
    expect(deletes, 1);
    expect(find.text('Deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(restores, 1);
    expect(find.text('Undo'), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    expect(expired, 0);
  });

  testWidgets('reduced motion preserves hold and undo deadlines', (
    tester,
  ) async {
    await tester.pumpWidget(demo(reduced: true));
    final gesture = await press(tester);
    await tester.pump(const Duration(milliseconds: 999));
    expect(deletes, 0);
    await tester.pump(const Duration(milliseconds: 1));
    await gesture.up();
    expect(deletes, 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(expired, 1);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('disable, route changes and disposal invalidate a hold', (
    tester,
  ) async {
    await tester.pumpWidget(demo());
    final gesture = await press(tester);
    await tester.pumpWidget(demo(enabled: false));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpWidget(demo());
    final second = await press(tester);
    Navigator.of(
      tester.element(find.byType(HoldToConfirmDeleteButton)),
    ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await second.up();
    await tester.pumpWidget(const SizedBox());
    expect(deletes, 0);
  });

  testWidgets('busy state blocks repeats and failed delete never offers undo', (
    tester,
  ) async {
    final result = Completer<bool>();
    await tester.pumpWidget(
      demo(
        remove: () {
          deletes++;
          return result.future;
        },
      ),
    );
    final gesture = await press(tester);
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pump();
    final again = await press(tester);
    await tester.pump(const Duration(seconds: 1));
    await again.up();
    result.complete(false);
    await tester.pumpAndSettle();
    expect(deletes, 1);
    expect(find.text('Try again'), findsWidgets);
    expect(find.text('Undo'), findsNothing);
  });
}
