import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../main.dart';

class DocsWidget extends StatefulWidget {
  const DocsWidget({super.key});

  @override
  State<DocsWidget> createState() => _DocsWidgetState();
}

class _DocsWidgetState extends State<DocsWidget> {
  late final Box box;
  late final TextEditingController controller;
  String title = 'Untitled';
  bool bold = false;
  bool italic = false;
  bool underline = false;

  @override
  void initState() {
    super.initState();
    box = Hive.box('pocketdex_notes');
    title = box.get('currentDoc', defaultValue: 'Untitled') as String;
    final docs = Map<String, String>.from(
      box.get('docs', defaultValue: <String, String>{}),
    );
    controller = TextEditingController(text: docs[title] ?? '');
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _save() {
    final docs = Map<String, String>.from(
      box.get('docs', defaultValue: <String, String>{}),
    );
    docs[title] = controller.text;
    box.put('docs', docs);
    box.put('currentDoc', title);
  }

  @override
  Widget build(BuildContext context) {
    final docs = Map<String, String>.from(
      box.get('docs', defaultValue: <String, String>{}),
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                hint: Text(title),
                value: docs.containsKey(title) ? title : null,
                items: docs.keys
                    .map(
                      (key) => DropdownMenuItem(value: key, child: Text(key)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _save();
                    title = value;
                    controller.text = docs[value] ?? '';
                  });
                },
              ),
            ),
            IconButton(
              tooltip: 'New document',
              onPressed: () => setState(() {
                _save();
                title = 'Untitled';
                controller.clear();
              }),
              icon: const Icon(Icons.add, color: gold),
            ),
            IconButton(
              tooltip: 'Save document',
              onPressed: _save,
              icon: const Icon(Icons.save, color: gold),
            ),
          ],
        ),
        Wrap(
          children: [
            _tool('B', bold, () => setState(() => bold = !bold)),
            _tool('I', italic, () => setState(() => italic = !italic)),
            _tool('U', underline, () => setState(() => underline = !underline)),
            TextButton(
              onPressed: () => controller.text = '# ${controller.text}',
              child: const Text('H1'),
            ),
            TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'PDF export is unavailable in this build; save copies text in Hive.',
                  ),
                ),
              ),
              child: const Text('Export PDF'),
            ),
          ],
        ),
        Expanded(
          child: TextField(
            controller: controller,
            maxLines: null,
            expands: true,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              decoration: underline ? TextDecoration.underline : TextDecoration.none,
            ),
            onChanged: (_) => _save(),
            decoration: const InputDecoration(
              hintText: 'Document text',
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _tool(String label, bool active, VoidCallback onPressed) => TextButton(
        onPressed: onPressed,
        child: Text(
          label,
          style: TextStyle(
            color: active ? gold : Colors.white,
            fontWeight: label == 'B' ? FontWeight.bold : null,
            fontStyle: label == 'I' ? FontStyle.italic : null,
            decoration: label == 'U' ? TextDecoration.underline : null,
          ),
        ),
      );
}
