import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portal_labs/portal_labs.dart';

void main() {
  final field = find.byType(TextField);

  Future<void> open(
    WidgetTester tester,
    Future<bool> Function(String) verify, {
    bool masked = false,
    bool reduced = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: SizedBox(
                width: 260,
                child: Center(
                  child: AnimatedPinCode(obscureText: masked, onVerify: verify),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Enter code'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
  }

  testWidgets('closing during the rejection animation cancels the reset', (
    tester,
  ) async {
    await open(tester, (_) async => false);
    await tester.enterText(field, '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing challenge length ignores a previous response', (
    tester,
  ) async {
    final pending = Completer<bool>();
    Widget challenge(int length) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: AnimatedPinCode(
            length: length,
            onVerify: (_) => pending.future,
          ),
        ),
      ),
    );
    await tester.pumpWidget(challenge(4));
    await tester.tap(find.text('Enter code'));
    await tester.pumpAndSettle();
    await tester.enterText(field, '1234');
    await tester.pump();
    await tester.pumpWidget(challenge(8));
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Verified'), findsNothing);
    expect(find.text('Enter code'), findsOneWidget);
  });

  testWidgets('pasted digits are filtered and submitted exactly once', (
    tester,
  ) async {
    final seen = <String>[];
    final result = Completer<bool>();
    await open(tester, (code) {
      seen.add(code);
      return result.future;
    });
    await tester.enterText(field, '1a23-45 678');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(seen, ['123456']);
    expect(find.text('Verifying'), findsOneWidget);
    expect(field, findsNothing);
    result.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Verified'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('rejected PIN clears and immediately accepts a retry', (
    tester,
  ) async {
    await open(tester, (value) async => value == '123456');
    await tester.enterText(field, '213212');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.bySemanticsLabel('Incorrect code. Try again.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(field, '123456');
    await tester.pumpAndSettle();
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('masked digits remain private and errors are retryable', (
    tester,
  ) async {
    await open(
      tester,
      (_) async => throw StateError('unavailable'),
      masked: true,
      reduced: true,
    );
    await tester.enterText(field, '12');
    await tester.pump();
    expect(find.text('1'), findsNothing);
    expect(tester.widget<TextField>(field).obscureText, isTrue);
    await tester.enterText(field, '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('late verification after disposal does not update the field', (
    tester,
  ) async {
    final result = Completer<bool>();
    await open(tester, (_) => result.future);
    await tester.enterText(field, '123456');
    await tester.pumpWidget(const SizedBox());
    result.complete(false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
