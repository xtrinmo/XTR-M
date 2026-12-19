import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../apps/builtin_apps.dart';
import '../main.dart';
import '../windows/desktop_window.dart';
import 'resource_monitor.dart';
import 'resource_settings.dart';

final ValueNotifier<Color> desktopWallpaper =
    ValueNotifier<Color>(const Color(0xff0A0A0A));

void Function()? gameBoosterAction;
void requestGameBooster() => gameBoosterAction?.call();

class DesktopHome extends StatefulWidget {
  const DesktopHome({super.key});

  @override
  State<DesktopHome> createState() => _DesktopHomeState();
}

class _DesktopHomeState extends State<DesktopHome> {
  final List<DeskWindow> windows = [];
  int nextId = 0;
  bool startOpen = false;
  bool focusActive = false;
  bool lowRam = false;
  bool batterySaver = false;
  bool cpuWarnWasShown = false;
  bool storageWarnWasShown = false;
  String query = '';
  late Timer timer;

  static const apps = [
    'AI Copilot',
    'Browser',
    'Games',
    'Expense Tracker',
    'Docs',
    'Sheets',
    'Files',
    'Calendar',
    'Email',
    'Focus Mode',
    'File Manager',
    'Notes',
    'Calculator',
    'Settings',
    'KeyMapper',
  ];

  @override
  void initState() {
    super.initState();
    gameBoosterAction = _boost;
    desktopWallpaper.value = Color(
      Hive.box('pocketdex_notes').get('wallpaper', defaultValue: 0xff0A0A0A) as int,
    );
    DeviceResources.stats.addListener(_resourceChanged);
    DeviceResources.restart();
    ResourceSettings.instance.addListener(_settingsChanged);
    timer = Timer.periodic(
      Duration(seconds: ResourceSettings.instance.refreshSeconds),
      (_) {
        if (mounted) _resourceChanged();
      },
    );
  }

  void _resourceChanged() {
    if (!mounted) return;
    final snapshot = DeviceResources.stats.value;
    final total = snapshot['ramTotal'];
    final used = snapshot['ramUsed'];
    final battery = snapshot['batteryPercent'];
    final storageFree = snapshot['storageFree'];
    final storageTotal = snapshot['storageTotal'];
    final free = total is num && used is num ? total - used : null;
    final freePct = DeviceResources.percent(free, total);
    final settings = ResourceSettings.instance;
    final critical = freePct != null &&
        freePct <= (settings.get('criticalRam') as num).toDouble();
    final low =
        freePct != null && freePct <= (settings.get('lowRam') as num).toDouble();

    if (low && settings.get('autoLite') == true) {
      settings.set('liteMode', true, custom: false);
    }
    if (critical && settings.get('autoMinimize') == true) {
      final candidates = windows.where((w) => !w.minimized).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      if (candidates.isNotEmpty) candidates.first.minimized = true;
    }

    final batteryPct = battery is num ? battery.toDouble() : null;
    final saver = batteryPct != null &&
        batteryPct <= (settings.get('batterySaver') as num).toDouble() &&
        settings.get('autoBatterySaver') == true;
    final storagePct = DeviceResources.percent(storageFree, storageTotal);
    final criticalStorage = storagePct != null &&
        storagePct <= (settings.get('criticalStorage') as num).toDouble();
    final lowStorage = storagePct != null &&
        storagePct <= (settings.get('lowStorage') as num).toDouble();

    if (lowStorage && !storageWarnWasShown) {
      storageWarnWasShown = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${criticalStorage ? 'CRITICAL - ' : ''}Low Storage ${storagePct.toStringAsFixed(0)}%',
          ),
        ),
      );
    }
    if (!lowStorage) storageWarnWasShown = false;

    if (low != lowRam || saver != batterySaver) {
      setState(() {
        lowRam = low;
        batterySaver = saver;
        final lite = (settings.get('liteMode') as bool?) ?? false;
        for (final w in windows) {
          w.lite = lite || low || saver;
        }
      });
    } else {
      setState(() {});
    }

    if (DeviceResources.cpuWarn && !cpuWarnWasShown) {
      cpuWarnWasShown = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('High CPU')),
      );
    }
    if (!DeviceResources.cpuWarn) cpuWarnWasShown = false;
  }

  void _boost() {
    if (!mounted) return;
    final before = DeviceResources.stats.value['ramUsed'];
    ResourceSettings.instance.set('liteMode', true, custom: false);
    setState(() {
      for (final w in windows) {
        if (w.title != 'Games' && w.title != 'Game Launcher') {
          w.minimized = true;
        }
        w.lite = true;
      }
    });
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    DeviceResources.refresh().then((_) {
      if (!mounted) return;
      final after = DeviceResources.stats.value['ramUsed'];
      final diff = before is num && after is num
          ? (before - after).clamp(0, 1 << 62)
          : null;
      final freed = diff == null
          ? 'N/A'
          : 'Freed ${(diff / 1048576).round()} MB from XTR-M windows';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$freed. Android does not allow killing other apps. Booster only optimizes XTR-M.',
          ),
        ),
      );
    });
  }

  void _settingsChanged() {
    DeviceResources.restart();
    timer.cancel();
    timer = Timer.periodic(
      Duration(seconds: ResourceSettings.instance.refreshSeconds),
      (_) {
        if (mounted) _resourceChanged();
      },
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    timer.cancel();
    DeviceResources.stats.removeListener(_resourceChanged);
    ResourceSettings.instance.removeListener(_settingsChanged);
    gameBoosterAction = null;
    super.dispose();
  }

  void open(String name) {
    setState(() {
      startOpen = false;
      final settings = ResourceSettings.instance;
      final lite = ((settings.get('liteMode') as bool?) ?? false) ||
          lowRam ||
          batterySaver;
      final limit = (lite
          ? settings.get('maxWindowsLite')
          : settings.get('maxWindowsNormal')) as int;
      if (windows.where((w) => !w.minimized).length >= limit) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Window limit reached: $limit')),
        );
        return;
      }
      windows.add(
        DeskWindow(
          id: ++nextId,
          title: name,
          child: BuiltinApp(
            name: name,
            onOpen: open,
            onFocusChanged: (value) => setState(() => focusActive = value),
          ),
          lite: lite,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final ramTotal = DeviceResources.stats.value['ramTotal'];
    final ramUsed = DeviceResources.stats.value['ramUsed'];
    final memoryLeft = DeviceResources.percent(
      ramTotal is num && ramUsed is num ? ramTotal - ramUsed : null,
      ramTotal,
    );
    return Scaffold(
      body: ValueListenableBuilder<Color>(
        valueListenable: desktopWallpaper,
        builder: (context, wallpaper, _) => LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              ColoredBox(color: wallpaper),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 42,
                child: Container(
                  color: const Color(0xff111111),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/icon/logo.png',
                        width: 26,
                        height: 26,
                        fit: BoxFit.cover,
                      ),
                      const SizedBox(width: 5),
                      const Flexible(
                        child: Text('XTR-M', overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 6),
                      const Expanded(child: ResourceMonitor(compact: true)),
                      Text(
                        '${now.hour}:${now.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xff8A8A8A),
                        ),
                      ),
                      if (focusActive)
                        const Icon(Icons.timer, color: gold, size: 14),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 42,
                height: 24,
                child: ColoredBox(
                  color: const Color(0xff3c3020),
                  child: Center(
                    child: Text(
                      'Low Memory ${memoryLeft?.toStringAsFixed(0) ?? 'N/A'}% left',
                      style: const TextStyle(fontSize: 11, color: gold),
                    ),
                  ),
                ),
              ),
              ...windows.where((w) => !w.minimized).map(
                    (w) => Positioned(
                      left: w.x,
                      top: w.y,
                      width: w.width,
                      height: w.height,
                      child: DesktopWindow(
                        key: ValueKey(w.id),
                        window: w,
                        onClose: () => setState(
                          () => windows.removeWhere((e) => e.id == w.id),
                        ),
                        onMinimize: () => setState(() => w.minimized = true),
                        onFront: () => setState(() {
                          windows.remove(w);
                          windows.add(w);
                        }),
                      ),
                    ),
                  ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 50,
                child: Container(
                  color: const Color(0xff111111),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => startOpen = !startOpen),
                        icon: const Icon(Icons.window_rounded, color: gold),
                      ),
                      ...['Docs', 'Sheets', 'Browser', 'Files', 'Calendar'].map(
                        (name) => IconButton(
                          tooltip: name,
                          onPressed: () => open(name),
                          icon: Icon(
                            _icon(name),
                            color: const Color(0xff8A8A8A),
                            size: 18,
                          ),
                        ),
                      ),
                      const Spacer(),
                      ...windows.map(
                        (w) => IconButton(
                          tooltip: w.title,
                          onPressed: () =>
                              setState(() => w.minimized = !w.minimized),
                          icon: Icon(
                            _icon(w.title),
                            color: w.minimized
                                ? const Color(0xff8A8A8A)
                                : gold,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 55),
                    ],
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                left: 8,
                bottom: startOpen ? 56 : -500,
                width: MediaQuery.sizeOf(context).width.clamp(280, 390),
                height: 460,
                child: IgnorePointer(
                  ignoring: !startOpen,
                  child: _startPanel(),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 62,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: FloatingActionButton(
                    backgroundColor: gold,
                    foregroundColor: Colors.black,
                    onPressed: () => open('AI Copilot'),
                    child: const Icon(Icons.auto_awesome, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _startPanel() => Material(
        color: const Color(0xff171717),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                onChanged: (value) => setState(() => query = value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, color: gold),
                  hintText: 'Search apps',
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 3,
                  children: apps
                      .where(
                        (app) =>
                            app.toLowerCase().contains(query.toLowerCase()),
                      )
                      .map(
                        (name) => InkWell(
                          onTap: () => open(name),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_icon(name), color: gold, size: 24),
                              Text(
                                name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      );

  IconData _icon(String name) => switch (name) {
        'Docs' => Icons.description,
        'Sheets' => Icons.grid_on,
        'Browser' => Icons.language,
        'Files' || 'File Manager' => Icons.folder_open,
        'Calendar' => Icons.calendar_month,
        'Email' => Icons.email,
        'Focus Mode' => Icons.timer,
        'AI Copilot' => Icons.auto_awesome,
        'Games' => Icons.sports_esports,
        'Expense Tracker' => Icons.account_balance_wallet,
        'Notes' => Icons.note_alt,
        'Calculator' => Icons.calculate,
        'KeyMapper' => Icons.keyboard_alt,
        _ => Icons.settings,
      };
}

class DeskWindow {
  DeskWindow({
    required this.id,
    required this.title,
    required this.child,
    this.lite = false,
  })  : x = 30.0 + (id % 4) * 18,
        y = 50.0 + (id % 4) * 16;

  final int id;
  final String title;
  final Widget child;
  double x;
  double y;
  double width = 620;
  double height = 420;
  bool minimized = false;
  bool maximized = false;
  bool lite;
}

void setWallpaper(Color color) {
  Hive.box('pocketdex_notes').put('wallpaper', color.toARGB32());
  desktopWallpaper.value = color;
}
