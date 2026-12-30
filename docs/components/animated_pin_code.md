# Animated PIN

![Animated PIN Showcase](../gifs/animated_pin_code.gif)

Tap **Enter code** and the little lock opens into six slots. As soon as
you fill the last one, the slots fold back into a single **Verifying** pill.

#### Key Features

- **One field, separate slots**: Type a digit at a time, backspace or paste the whole code. Use `length` for anything from four to eight digits.
- **A second try**: A wrong code shakes, then the digits drop out from right to left. The first slot is ready for another attempt.
- **Verified state**: Once the code is accepted, the pill turns green and stays that way until you start a new challenge.

#### Integration

```dart
import 'package:flutter/material.dart';
import 'package:portal_labs/portal_labs.dart';

Widget pinForChallenge({
  required String challengeId,
  required Future<bool> Function(String code) verifyCode,
}) {
  return AnimatedPinCode(
    key: ValueKey(challengeId),
    length: 6,
    onVerify: verifyCode,
  );
}
```

Return `true` from `onVerify` for a match and `false` for a wrong code.
If the request fails, throw instead. That way, the user gets a retry
without being told their code was wrong. Use a new key when you issue
a new challenge.

Digits are hidden by default. The [Inputs > Animated PIN demo](../../example/lib/showcases/confirmation_showcases.dart)
sets `obscureText: false` so you can see the animation. Try `213212` first,
then `123456`. Only the demo checks a fixed code locally. In your app,
check the code and enforce attempt limits on the server.
