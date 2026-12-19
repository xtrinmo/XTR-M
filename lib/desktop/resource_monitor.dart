import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../main.dart';
import 'resource_settings.dart';

class DeviceResources {
  static const channel = MethodChannel('pocketdex/system');
  static final ValueNotifier<Map<String, dynamic>> stats = ValueNotifier({});
  static Timer? _timer;
  static DateTime? _cpuSince;

  static Future<void> refresh() async {
    try {
      stats.value =
          await channel.invokeMapMethod<String, dynamic>('resourceStats') ?? {};
    } catch (_) {
      stats.value = {};
    }
  }

  static void start() {
    _timer ??= Timer.periodic(
      Duration(seconds: ResourceSettings.instance.refreshSeconds),
      (_) => refresh(),
    );
    if (stats.value.isEmpty) refresh();
  }

  static void restart() {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(seconds: ResourceSettings.instance.refreshSeconds),
      (_) => refresh(),
    );
    refresh();
  }

  static String bytes(dynamic v) {
    if (v is! num) return 'N/A';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = v.toDouble();
    var index = 0;
    while (value >= 1024 && index < units.length - 1) {
      value /= 1024;
      index++;
    }
    return '${value.toStringAsFixed(index == 0 ? 0 : 1)} ${units[index]}';
  }

  static bool get cpuWarn {
    final value = stats.value['cpuPercent'];
    if (value is! num) {
      _cpuSince = null;
      return false;
    }
    final threshold = (ResourceSettings.instance.get('highCpu') as num).toDouble();
    if (value > threshold) {
      _cpuSince ??= DateTime.now();
      return DateTime.now().difference(_cpuSince!).inSeconds >= 10;
    }
    _cpuSince = null;
    return false;
  }

  /// Returns the percentage of [total] represented by [used], or null when
  /// either value is missing or [total] is not positive.
  static double? percent(dynamic used, dynamic total) {
    if (used is! num || total is! num || total <= 0) return null;
    return used * 100 / total;
  }
}

class ResourceMonitor extends StatelessWidget {
  const ResourceMonitor({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    DeviceResources.start();
    return ValueListenableBuilder<Map<String, dynamic>>(
      valueListenable: DeviceResources.stats,
      builder: (context, snapshot, _) {
        final used = snapshot['ramUsed'];
        final total = snapshot['ramTotal'];
        final free =
            total is num && used is num ? total - used : null;
        final ram = 'RAM ${DeviceResources.bytes(used)}/${DeviceResources.bytes(total)}';
        final cpu = snapshot['cpuPercent'] is num
            ? 'CPU ${(snapshot['cpuPercent'] as num).toStringAsFixed(0)}%'
            : 'CPU N/A';
        final battery = snapshot['batteryPercent'] is num
            ? 'BAT ${snapshot['batteryPercent']}%'
            : 'BAT N/A';
        final storageFree = snapshot['storageFree'];
        final storageTotal = snapshot['storageTotal'];
        final storage =
            'Storage ${DeviceResources.bytes(storageFree)} free / ${DeviceResources.bytes(storageTotal)}';
        final network = snapshot['networkBytesPerSecond'] is num
            ? '${DeviceResources.bytes(snapshot['networkBytesPerSecond'])}/s'
            : 'N/A';
        final net = 'Net $network';

        if (compact) {
          return Text(
            '$ram  $cpu  $battery  · ${ResourceSettings.instance.get('profile')}',
            style: const TextStyle(color: gold, fontSize: 9),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }

        final ramPct = DeviceResources.percent(free, total) ?? 0;
        final hasRam = free != null && total is num && total > 0;
        final storagePct =
            DeviceResources.percent(storageFree, storageTotal) ?? 0;
        final hasStorage =
            storageFree is num && storageTotal is num && storageTotal > 0;
        final batteryPct = snapshot['batteryPercent'] is num
            ? (snapshot['batteryPercent'] as num).toDouble()
            : null;
        final settings = ResourceSettings.instance;
        final lowRamThreshold = (settings.get('lowRam') as num).toDouble();
        final criticalRamThreshold =
            (settings.get('criticalRam') as num).toDouble();
        final lowStorageThreshold =
            (settings.get('lowStorage') as num).toDouble();
        final criticalStorageThreshold =
            (settings.get('criticalStorage') as num).toDouble();
        final batterySaverThreshold =
            (settings.get('batterySaver') as num).toDouble();
        final batteryCriticalThreshold =
            (settings.get('criticalBattery') as num).toDouble();

        final warnRam = hasRam && ramPct <= lowRamThreshold;
        final criticalRam = hasRam && ramPct <= criticalRamThreshold;
        final warnStorage = hasStorage && storagePct <= lowStorageThreshold;
        final criticalStorage =
            hasStorage && storagePct <= criticalStorageThreshold;
        final batterySaver =
            batteryPct != null && batteryPct <= batterySaverThreshold;
        final batteryCritical =
            batteryPct != null && batteryPct <= batteryCriticalThreshold;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(ram),
                Text(
                  free is num && total is num
                      ? 'Free ${DeviceResources.bytes(free)} (${ramPct.toStringAsFixed(0)}%)'
                      : 'Free N/A',
                ),
                Text(cpu),
                Text(battery),
                Text(storage),
                Text(net),
              ],
            ),
            if (warnRam)
              Text(
                '${criticalRam ? 'CRITICAL - ' : ''}Low Memory ${ramPct.toStringAsFixed(0)}% left',
                style: TextStyle(color: criticalRam ? Colors.red : gold),
              ),
            if (warnStorage)
              Text(
                '${criticalStorage ? 'CRITICAL - ' : ''}Low Storage ${storagePct.toStringAsFixed(0)}% free',
                style: TextStyle(color: criticalStorage ? Colors.red : gold),
              ),
            if (batterySaver && batteryPct != null)
              Text(
                'Battery ${batteryCritical ? 'CRITICAL' : 'Saver'} ${batteryPct.toStringAsFixed(0)}%',
                style: TextStyle(color: batteryCritical ? Colors.red : gold),
              ),
            if (DeviceResources.cpuWarn)
              const Text('High CPU', style: TextStyle(color: Colors.red)),
            if (warnStorage)
              TextButton(
                onPressed: () {
                  Hive.box('pocketdex_notes').compact();
                  PaintingBinding.instance.imageCache.clear();
                  PaintingBinding.instance.imageCache.clearLiveImages();
                },
                child: const Text(
                  'Storage Low - Clear XTR-M Cache',
                  style: TextStyle(color: gold),
                ),
              ),
          ],
        );
      },
    );
  }
}
