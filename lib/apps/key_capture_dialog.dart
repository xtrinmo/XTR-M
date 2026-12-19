import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Waits for a physical or Bluetooth keyboard key and returns its label.
class KeyCaptureDialog extends StatefulWidget {
  const KeyCaptureDialog({super.key});

  @override
  State<KeyCaptureDialog> createState() => _KeyCaptureDialogState();
}

class _KeyCaptureDialogState extends State<KeyCaptureDialog> {
  String keyName = '';

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        for (final key in LogicalKeyboardKey.knownLogicalKeys)
          SingleActivator(key): () {
            setState(() => keyName = key.keyLabel);
            Navigator.pop(context, key.keyLabel);
          },
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          title: const Text('Press a keyboard key'),
          content: Text(keyName.isEmpty ? 'Waiting for key…' : keyName),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
