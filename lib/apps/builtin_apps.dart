import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

// XTR-M retains existing Hive box names to preserve existing user data.
import '../desktop/desktop_home.dart' show desktopWallpaper, requestGameBooster;
import '../desktop/resource_monitor.dart';
import '../desktop/resource_settings.dart';
import '../main.dart';
import '../utils/calculator.dart';
import 'browser_widget.dart';
import 'docs_widget.dart';
import 'key_capture_dialog.dart';
import 'resource_settings_screen.dart';

class BuiltinApp extends StatefulWidget {
  const BuiltinApp({
    super.key,
    required this.name,
    this.onOpen,
    this.onFocusChanged,
  });

  final String name;
  final ValueChanged<String>? onOpen;
  final ValueChanged<bool>? onFocusChanged;

  @override
  State<BuiltinApp> createState() => _BuiltinAppState();
}

class _BuiltinAppState extends State<BuiltinApp> {
  late final Box box;
  late final TextEditingController notes;
  final toController = TextEditingController();
  final subjectController = TextEditingController();
  final bodyController = TextEditingController();
  final searchController = TextEditingController();
  final amountController = TextEditingController();
  final expenseNoteController = TextEditingController();
  final aiInputController = TextEditingController();

  String expression = '';
  String folder = '';
  String expenseType = 'Expense';
  String keyMapperPreset = 'FPS / Battle Royale';
  int month = DateTime.now().month;
  int year = DateTime.now().year;
  int seconds = 1500;
  bool running = false;
  bool composingEmail = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    box = Hive.box('pocketdex_notes');
    notes = TextEditingController(
      text: box.get('text', defaultValue: '') as String,
    );
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (running && seconds > 0) {
        setState(() => seconds--);
      } else if (seconds == 0 && running) {
        setState(() => running = false);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    notes.dispose();
    toController.dispose();
    subjectController.dispose();
    bodyController.dispose();
    searchController.dispose();
    amountController.dispose();
    expenseNoteController.dispose();
    aiInputController.dispose();
    super.dispose();
  }

  Widget _button(String text, VoidCallback action) => Padding(
        padding: const EdgeInsets.all(3),
        child: OutlinedButton(
          onPressed: action,
          child: Text(text, style: const TextStyle(color: gold)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    switch (widget.name) {
      case 'KeyMapper':
        return _keyMapper();
      case 'AI Copilot':
        return _copilot();
      case 'Games':
        return _games();
      case 'Expense Tracker':
        return _expenses();
      case 'Browser':
        return const BrowserWidget();
      case 'Settings':
        return _settings();
      case 'Notes':
        return Padding(
          padding: const EdgeInsets.all(14),
          child: TextField(
            controller: notes,
            maxLines: null,
            expands: true,
            onChanged: (value) => box.put('text', value),
            decoration: const InputDecoration(
              hintText: 'Write a note…',
              border: InputBorder.none,
            ),
          ),
        );
      case 'Docs':
      case 'DOCS':
        return const DocsWidget();
      case 'Sheets':
      case 'SHEETS':
        return _sheets();
      case 'Calendar':
        return _calendar();
      case 'Email':
      case 'EMAIL':
        return _email();
      case 'File Manager':
      case 'Files':
        return _files();
      case 'Focus Mode':
      case 'FOCUS MODE':
        return _focus();
      case 'Calculator':
        return _calculator();
      default:
        return const Center(child: Text('XTR-M'));
    }
  }

  Widget _sheets() {
    final data = Map<String, String>.from(
      box.get('sheet', defaultValue: <String, String>{}),
    );
    return Column(
      children: [
        Row(
          children: [
            _button('Save', () => box.put('sheet', data)),
            _button('=SUM all cells', () {
              final sum = data.values
                  .map((v) => double.tryParse(v) ?? 0)
                  .fold<double>(0, (a, b) => a + b);
              data['A1'] = sum.toString();
              box.put('sheet', data);
              setState(() {});
            }),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: List.generate(
                20,
                (row) => Row(
                  children: List.generate(10, (col) {
                    final key = '${String.fromCharCode(65 + col)}${row + 1}';
                    return Expanded(
                      child: InkWell(
                        onTap: () async {
                          final controller =
                              TextEditingController(text: data[key] ?? '');
                          final value = await showDialog<String>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: Text('Cell $key'),
                              content: TextField(controller: controller),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(
                                    dialogContext,
                                    controller.text,
                                  ),
                                  child: const Text('Save'),
                                ),
                              ],
                            ),
                          );
                          controller.dispose();
                          if (value != null) {
                            setState(() {
                              data[key] = value;
                              box.put('sheet', data);
                            });
                          }
                        },
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xff333333)),
                          ),
                          child: Text(
                            data[key] ?? '',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _calendar() {
    final tasks = List<Map<String, dynamic>>.from(
      (box.get('todos', defaultValue: []) as List)
          .map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() {
                if (month == 1) {
                  month = 12;
                  year--;
                } else {
                  month--;
                }
              }),
              icon: const Icon(Icons.chevron_left, color: gold),
            ),
            Expanded(
              child: Center(
                child: Text('$year-${month.toString().padLeft(2, '0')}'),
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                if (month == 12) {
                  month = 1;
                  year++;
                } else {
                  month++;
                }
              }),
              icon: const Icon(Icons.chevron_right, color: gold),
            ),
          ],
        ),
        Wrap(
          children: List.generate(
            daysInMonth,
            (index) => TextButton(
              onPressed: () => _addTask(tasks, index + 1),
              child: Text(
                '${index + 1}',
                style: const TextStyle(color: gold),
              ),
            ),
          ),
        ),
        Row(
          children: [
            _button('Add task', () => _addTask(tasks, DateTime.now().day)),
            _button('Plan My Day', () {
              setState(() {
                tasks.addAll(
                  ['Review priorities', 'Deep work session', 'Take a short walk']
                      .map(
                        (text) => {
                          'text': text,
                          'done': false,
                          'day': DateTime.now().day,
                        },
                      ),
                );
                box.put('todos', tasks);
              });
            }),
          ],
        ),
        Expanded(
          child: ListView(
            children: tasks
                .map(
                  (task) => CheckboxListTile(
                    value: task['done'] == true,
                    title: Text('${task['text'] ?? ''}'),
                    activeColor: gold,
                    onChanged: (value) => setState(() {
                      task['done'] = value ?? false;
                      box.put('todos', tasks);
                    }),
                    secondary: IconButton(
                      onPressed: () => setState(() {
                        tasks.remove(task);
                        box.put('todos', tasks);
                      }),
                      icon: const Icon(Icons.delete, color: gold),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Future<void> _addTask(List<Map<String, dynamic>> tasks, int day) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Task for $month/$day'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text != null && text.trim().isNotEmpty) {
      setState(() {
        tasks.add({'text': text.trim(), 'done': false, 'day': day});
        box.put('todos', tasks);
      });
    }
  }

  Widget _email() {
    final sent = List<Map<String, String>>.from(
      (box.get('sent', defaultValue: []) as List)
          .map((e) => Map<String, String>.from(e as Map)),
    );
    if (composingEmail) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(
            controller: toController,
            decoration: const InputDecoration(labelText: 'To'),
          ),
          TextField(
            controller: subjectController,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          TextField(
            controller: bodyController,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Body'),
          ),
          FilledButton(
            onPressed: () {
              if (toController.text.trim().isEmpty) return;
              setState(() {
                sent.add({
                  'to': toController.text.trim(),
                  'subject': subjectController.text.trim(),
                  'body': bodyController.text,
                });
                box.put('sent', sent);
                composingEmail = false;
                toController.clear();
                subjectController.clear();
                bodyController.clear();
              });
            },
            child: const Text('Save to outbox'),
          ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Outbox entries are stored locally in Hive; no SMTP account is configured.',
              style: TextStyle(color: Color(0xff8A8A8A), fontSize: 12),
            ),
          ),
        ],
      );
    }
    const sampleInbox = [
      {'from': 'Alex Morgan', 'subject': 'Project update', 'body': 'The project is on track.'},
      {'from': 'Jordan Lee', 'subject': 'Meeting tomorrow', 'body': 'Can we meet at 10 AM?'},
      {'from': 'Sam Taylor', 'subject': 'Welcome!', 'body': 'Thanks for joining.'},
      {'from': 'Casey Brown', 'subject': 'Receipt', 'body': 'Your receipt is attached.'},
      {'from': 'Riley Chen', 'subject': 'Weekend plans', 'body': 'Are you free this weekend?'},
    ];
    final messages = [
      ...sampleInbox,
      ...sent.map(
        (m) => {
          'from': 'To ${m['to']}',
          'subject': '${m['subject']} (Sent)',
          'body': m['body'] ?? '',
        },
      ),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Expanded(child: Text('Inbox')),
              TextButton(
                onPressed: () => setState(() => composingEmail = true),
                child: const Text('Compose'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: messages
                .map(
                  (m) => ListTile(
                    title: Text(m['subject']!),
                    subtitle: Text(m['from']!),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(m['subject']!),
                        content: Text(m['body']!),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _files() {
    const dirs = ['Documents', 'Downloads', 'Pictures', 'Music'];
    const sampleFiles = {
      'Documents': ['report.docx', 'notes.txt'],
      'Downloads': ['archive.zip', 'installer.apk'],
      'Pictures': ['photo.jpg', 'wallpaper.png'],
      'Music': ['track.mp3', 'playlist.m3u'],
    };
    final items =
        folder.isEmpty ? dirs : (sampleFiles[folder] ?? <String>[]);
    return Column(
      children: [
        TextField(
          controller: searchController,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search, color: gold),
            hintText: 'Search sample files',
          ),
        ),
        if (folder.isNotEmpty)
          TextButton(
            onPressed: () => setState(() => folder = ''),
            child: Text('Folders / $folder'),
          ),
        Expanded(
          child: ListView(
            children: items
                .where(
                  (name) => name
                      .toLowerCase()
                      .contains(searchController.text.toLowerCase()),
                )
                .map(
                  (name) => ListTile(
                    leading: Icon(
                      folder.isEmpty ? Icons.folder : Icons.insert_drive_file,
                      color: gold,
                    ),
                    title: Text(name),
                    onTap: () => folder.isEmpty
                        ? setState(() => folder = name)
                        : ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '$folder/$name is a sample entry; file opening is not wired to device storage.',
                              ),
                            ),
                          ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _focus() {
    final label =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    widget.onFocusChanged?.call(running);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 56)),
          _button(running ? 'Pause' : 'Start', () => setState(() => running = !running)),
          _button('Reset', () => setState(() {
                running = false;
                seconds = 1500;
              })),
        ],
      ),
    );
  }

  void _pressCalculatorKey(String key) {
    setState(() {
      if (key == 'C') {
        expression = '';
      } else if (key == '=') {
        final result = evaluateExpression(expression);
        expression = result == null
            ? ''
            : (result == result.roundToDouble()
                ? result.round().toString()
                : result.toStringAsFixed(6).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), ''));
        if (result == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid expression')),
          );
        }
      } else if (expression.isEmpty && '+-×÷'.contains(key)) {
        if (key == '-') expression = key;
      } else if ('+-×÷'.contains(key) && '+-×÷'.contains(expression[expression.length - 1])) {
        expression = expression.substring(0, expression.length - 1) + key;
      } else {
        expression += key;
      }
    });
  }

  Widget _calculator() => Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  expression.isEmpty ? '0' : expression,
                  style: const TextStyle(fontSize: 36),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          Wrap(
            children: ['7', '8', '9', '÷', '4', '5', '6', '×', '1', '2', '3', '−', 'C', '0', '.', '+', '=']
                .map(
                  (key) {
                    final label = key == '−' ? '-' : key;
                    return TextButton(
                      onPressed: () => _pressCalculatorKey(label),
                      child: Text(label),
                    );
                  },
                )
                .toList(),
          ),
        ],
      );

  Widget _keyMapper() {
    final saved = List<Map<String, String>>.from(
      (box.get('keymaps', defaultValue: []) as List)
          .map((e) => Map<String, String>.from(e as Map)),
    );
    const fps = [
      'W/A/S/D=Move',
      'Mouse=Aim',
      'Left Click=Fire',
      'Right Click=Aim',
      'Space=Jump',
      'Shift=Sprint',
      'R=Reload',
      'E=Interact',
    ];
    const racing = ['W=Accelerate', 'S=Brake', 'A/D=Steer', 'Space=Handbrake'];
    return StatefulBuilder(
      builder: (context, refresh) {
        final enabled = box.get('keymapperEnabled', defaultValue: false) as bool;
        final entries = keyMapperPreset.startsWith('FPS')
            ? fps
            : keyMapperPreset == 'Racing'
                ? racing
                : saved.map((e) => '${e['key']} → ${e['action']}').toList();
        return Column(
          children: [
            SwitchListTile(
              value: enabled,
              activeThumbColor: gold,
              title: const Text('KeyMapper overlay'),
              onChanged: (value) {
                refresh(() => box.put('keymapperEnabled', value));
              },
            ),
            DropdownButton<String>(
              value: keyMapperPreset,
              items: const ['FPS / Battle Royale', 'Racing', 'Custom Mode']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (value) {
                if (value != null) refresh(() => keyMapperPreset = value);
              },
            ),
            Expanded(
              child: ListView(
                children: entries.map((e) => ListTile(title: Text(e))).toList(),
              ),
            ),
            if (keyMapperPreset == 'Custom Mode')
              OutlinedButton(
                onPressed: () async {
                  final key = await showDialog<String>(
                    context: context,
                    builder: (_) => const KeyCaptureDialog(),
                  );
                  if (key == null || !mounted) return;
                  final action = await showDialog<String>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text('Action for $key'),
                      content: DropdownButton<String>(
                        value: 'Tap',
                        items: const ['Tap', 'Swipe', 'Joystick', 'Fire', 'Jump']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (value) => Navigator.pop(dialogContext, value),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, 'Tap'),
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                  );
                  if (action != null) {
                    refresh(() {
                      saved.add({'key': key, 'action': action});
                      box.put('keymaps', saved);
                    });
                  }
                },
                child: const Text('Add Key'),
              ),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Connect a keyboard/mouse/controller via Bluetooth or USB-C Hub. Android handles input natively; KeyMapper only records key mappings.',
                style: TextStyle(color: Color(0xff8A8A8A), fontSize: 12),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Screen-touch injection is intentionally not implemented; it needs privileged/root native access.',
                style: TextStyle(color: Color(0xff8A8A8A), fontSize: 11),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _copilot() {
    final messages = List<Map<String, String>>.from(
      (box.get('chat', defaultValue: []) as List)
          .map((e) => Map<String, String>.from(e as Map)),
    );
    return StatefulBuilder(
      builder: (context, refresh) => Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Offline helper. Try "plan my day", "open notes" or "open browser".',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    children: messages
                        .map(
                          (m) => ListTile(
                            title: Text(m['role'] ?? ''),
                            subtitle: Text(m['text'] ?? ''),
                          ),
                        )
                        .toList(),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: aiInputController,
                    onSubmitted: (_) => _sendCopilot(messages, refresh),
                    decoration: const InputDecoration(hintText: 'Ask XTR-M'),
                  ),
                ),
                IconButton(
                  onPressed: () => _sendCopilot(messages, refresh),
                  icon: const Icon(Icons.send, color: gold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _sendCopilot(
    List<Map<String, String>> messages,
    StateSetter refresh,
  ) {
    final question = aiInputController.text.trim();
    if (question.isEmpty) return;
    var reply = "I am an offline helper. Try 'plan my day', 'open notes' or 'open browser'.";
    final lower = question.toLowerCase();
    if (lower.contains('plan my day')) {
      final tasks = List<Map<String, dynamic>>.from(
        (box.get('todos', defaultValue: []) as List)
            .map((e) => Map<String, dynamic>.from(e as Map)),
      );
      tasks.addAll(
        ['Review priorities', 'Focused work', 'Take a break'].map(
          (text) => {'text': text, 'done': false, 'day': DateTime.now().day},
        ),
      );
      box.put('todos', tasks);
      reply = 'Done, planned your day';
    } else if (lower.contains('open notes')) {
      widget.onOpen?.call('Notes');
      reply = 'Opening Notes';
    } else if (lower.contains('open browser')) {
      widget.onOpen?.call('Browser');
      reply = 'Opening Browser';
    }
    refresh(() {
      messages.add({'role': 'You', 'text': question});
      messages.add({'role': 'AI', 'text': reply});
      box.put('chat', messages);
      aiInputController.clear();
    });
  }

  Widget _games() {
    const games = [
      'PUBG Mobile',
      'Free Fire',
      'Subway Surfers',
      'Asphalt 9',
      'Minecraft',
      'Call of Duty',
    ];
    return Column(
      children: [
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            children: games
                .map(
                  (game) => InkWell(
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '$game shortcut — launching installed apps is not wired in XTR-M.',
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.sports_esports, color: gold, size: 38),
                        Text(game, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        _button('Open KeyMapper', () => widget.onOpen?.call('KeyMapper')),
        _button('Game Booster', requestGameBooster),
      ],
    );
  }

  Widget _expenses() {
    final transactions = List<Map<String, dynamic>>.from(
      (box.get('expenses', defaultValue: []) as List)
          .map((e) => Map<String, dynamic>.from(e as Map)),
    );
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';
    final monthKey = '${now.year}-${now.month}';
    double total(Iterable<Map<String, dynamic>> items) => items.fold(
          0.0,
          (sum, entry) =>
              sum +
              ((entry['type'] == 'Income' ? 1 : -1) *
                  (entry['amount'] as num).toDouble()),
        );
    return StatefulBuilder(
      builder: (context, refresh) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              'Daily ${total(transactions.where((e) => e['date'] == todayKey))}  '
              'Monthly ${total(transactions.where((e) => e['month'] == monthKey))}',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: 'Amount'),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: expenseType,
                  items: const ['Income', 'Expense']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (value) => refresh(
                    () => expenseType = value ?? 'Expense',
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextField(
              controller: expenseNoteController,
              decoration: const InputDecoration(hintText: 'Note'),
            ),
          ),
          _button('Add transaction', () {
            final amount = double.tryParse(amountController.text.trim());
            if (amount == null || amount <= 0) return;
            refresh(() {
              transactions.add({
                'amount': amount,
                'note': expenseNoteController.text.trim(),
                'type': expenseType,
                'date': todayKey,
                'month': monthKey,
              });
              box.put('expenses', transactions);
              amountController.clear();
              expenseNoteController.clear();
            });
          }),
          Expanded(
            child: ListView(
              children: transactions.reversed
                  .map(
                    (entry) => ListTile(
                      title: Text('${entry['note'] ?? ''}'),
                      subtitle: Text('${entry['type']}'),
                      trailing: Text('${entry['amount']}'),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _check(String text, bool value) => Row(
        children: [
          Icon(
            value ? Icons.check_circle : Icons.radio_button_unchecked,
            color: value ? Colors.green : const Color(0xff8A8A8A),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(text)),
        ],
      );

  Widget _settings() => ListView(
        children: [
          const ListTile(title: Text('XTR-M settings')),
          SwitchListTile(
            value: ResourceSettings.instance.get('liteMode') as bool,
            activeThumbColor: gold,
            title: const Text('Lite Mode'),
            subtitle: const Text('Reduce resource use and limit active windows'),
            onChanged: (value) =>
                ResourceSettings.instance.set('liteMode', value, custom: false),
          ),
          const ListTile(
            title: Text('Resource Management'),
            leading: Icon(Icons.tune, color: gold),
          ),
          SizedBox(
            height: MediaQuery.sizeOf(context).height * .72,
            child: const ResourceSettingsScreen(),
          ),
          ListTile(
            title: const Text('Test Mode'),
            leading: const Icon(Icons.checklist, color: gold),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('XTR-M Checklist'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _check('Desktop', true),
                    _check('Window Drag', true),
                    _check(
                      'Docs',
                      Hive.box('pocketdex_notes').isOpen &&
                          Hive.box('pocketdex_notes').get('docs') != null,
                    ),
                    _check('Browser loads google.com (manual check)', false),
                    _check('KeyMapper', true),
                    _check(
                      'Wallpaper',
                      Hive.box('pocketdex_notes').get('wallpaper') != null,
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
          ...const {
            'Black': Color(0xff0A0A0A),
            'Dark Grey': Color(0xff303030),
            'Navy': Color(0xff101A30),
          }.entries.map(
            (entry) => ListTile(
              title: Text(entry.key),
              onTap: () {
                box.put('wallpaper', entry.value.toARGB32());
                desktopWallpaper.value = entry.value;
              },
            ),
          ),
          SwitchListTile(
            value: box.get('desktopMode', defaultValue: true) as bool,
            activeThumbColor: gold,
            title: const Text('Desktop Mode'),
            onChanged: (value) => setState(() => box.put('desktopMode', value)),
          ),
          SwitchListTile(
            value: box.get('aiEnabled', defaultValue: true) as bool,
            activeThumbColor: gold,
            title: const Text('AI'),
            onChanged: (value) => setState(() => box.put('aiEnabled', value)),
          ),
          AboutListTile(
            icon: Image.asset('assets/icon/logo.png', width: 48, height: 48),
            applicationName: 'XTR-M',
            applicationVersion: '1.0.14 (v1 beta14)',
            aboutBoxChildren: const [
              Text(
                'Open-source desktop-style launcher shell for Android. '
                'Offline first; built-in apps store data locally with Hive.',
              ),
            ],
          ),
        ],
      );
}
