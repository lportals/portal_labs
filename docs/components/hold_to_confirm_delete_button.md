# Hold to Delete

![Hold to Delete Showcase](../gifs/hold_to_confirm_delete_button.gif)

Press and hold **Delete project**. As the red fill sweeps across the button,
the icon and label turn white. Let go halfway and the fill slides back.
Hold all the way and the button makes room for **Undo**.

#### Key Features

- **Hold to confirm**: It takes a full second by default, even with reduced motion. Release early or drag away to cancel.
- **Inline undo**: The ring beside **Undo** counts down the five seconds you have to change your mind. Tap in time and the button waits for the restore to finish.
- **Keyboard support**: Focus the button and hold Space or Enter.

#### Integration

```dart
import 'package:flutter/material.dart';
import 'package:portal_labs/portal_labs.dart';

Widget deleteProjectButton({
  required String projectId,
  required Future<bool> Function() moveToTrash,
  required Future<bool> Function() restore,
  required VoidCallback removeRow,
}) {
  return HoldToConfirmDeleteButton(
    key: ValueKey(projectId),
    onDelete: moveToTrash,
    onUndo: restore,
    onExpired: removeRow,
  );
}
```

Keep the row in the list until `onExpired` fires. If you remove it in
`onDelete`, the **Undo** button goes with it. For a permanent action,
leave out `onUndo`.

Both callbacks can return a `bool` or a `Future<bool>`. Return `true` when
the operation succeeds. If a restore fails, you can try again with whatever
time is left on the ring. Adjust `holdDuration` and `undoDuration` to suit
the action.

Try it in [Interactions > Hold to Delete](../../example/lib/showcases/confirmation_showcases.dart).
The sample project resets itself. No files are deleted.
