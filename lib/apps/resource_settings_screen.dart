import 'package:material_ui/material_ui.dart';

import '../desktop/resource_monitor.dart';
import '../desktop/resource_settings.dart';
import '../main.dart';

class ResourceSettingsScreen extends StatefulWidget {
  const ResourceSettingsScreen({super.key});

  @override
  State<ResourceSettingsScreen> createState() =>
      _ResourceSettingsScreenState();
}

class _ResourceSettingsScreenState extends State<ResourceSettingsScreen> {
  final ResourceSettings settings = ResourceSettings.instance;

  Widget _slider(
    String key,
    String title,
    double min,
    double max,
    double step,
  ) {
    final value = (settings.get(key) as num).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$title: ${value.toStringAsFixed(0)}%'),
        Slider(
          min: min,
          max: max,
          divisions: ((max - min) / step).round(),
          activeColor: gold,
          value: value.clamp(min, max).toDouble(),
          onChanged: (next) {
            if (key == 'criticalRam' &&
                next >= (settings.get('lowRam') as num)) {
              settings.set(
                key,
                (next - 2).clamp(0, 20).toDouble(),
              );
            } else if (key == 'lowRam' &&
                (settings.get('criticalRam') as num) >= next) {
              settings.set('lowRam', next);
              settings.set('criticalRam', (next - 2).clamp(2, 20).toDouble());
            } else {
              settings.set(key, next);
            }
          },
        ),
      ],
    );
  }

  Widget _windowsSlider() {
    final lite = settings.get('liteMode') as bool;
    final key = lite ? 'maxWindowsLite' : 'maxWindowsNormal';
    final value = settings.get(key) as int;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Max Windows (${lite ? 'Lite' : 'Normal'}): $value'),
        Slider(
          min: 1,
          max: 8,
          divisions: 7,
          activeColor: gold,
          value: value.toDouble().clamp(1, 8),
          onChanged: (next) => settings.set(key, next.round()),
        ),
      ],
    );
  }

  Widget _dropdown(String label, String key, List<String> choices) {
    final value = settings.get(key) as String;
    return DropdownButtonFormField<String>(
      key: ValueKey('$key-$value'),
      initialValue: choices.contains(value) ? value : choices.first,
      decoration: InputDecoration(labelText: label),
      items: choices
          .map((choice) => DropdownMenuItem(value: choice, child: Text(choice)))
          .toList(),
      onChanged: (next) {
        if (next != null) settings.set(key, next);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final profile = settings.get('profile') as String;
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const ResourceMonitor(),
            DropdownButtonFormField<String>(
              key: ValueKey('profile-$profile'),
              initialValue: profile,
              decoration: const InputDecoration(labelText: 'Profile'),
              items: const ['Battery Saver', 'Balanced', 'Performance', 'Custom']
                  .map(
                    (name) => DropdownMenuItem(value: name, child: Text(name)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null && value != 'Custom') settings.profile(value);
              },
            ),
            _slider('lowRam', 'Low RAM warning', 5, 40, 1),
            _slider('criticalRam', 'Critical RAM', 2, 20, 1),
            _slider('lowStorage', 'Low Storage warning', 5, 30, 1),
            _slider('highCpu', 'High CPU warning', 60, 95, 1),
            _slider('batterySaver', 'Battery saver threshold', 5, 40, 1),
            _slider('criticalBattery', 'Critical battery threshold', 2, 20, 1),
            _windowsSlider(),
            SwitchListTile(
              value: settings.get('autoMinimize') as bool,
              activeThumbColor: gold,
              title: const Text('Auto-minimize oldest window'),
              onChanged: (value) => settings.set('autoMinimize', value),
            ),
            SwitchListTile(
              value: settings.get('autoLite') as bool,
              activeThumbColor: gold,
              title: const Text('Auto Lite Mode when low RAM'),
              onChanged: (value) => settings.set('autoLite', value),
            ),
            SwitchListTile(
              value: settings.get('autoBatterySaver') as bool,
              activeThumbColor: gold,
              title: const Text('Auto Battery Saver'),
              onChanged: (value) => settings.set('autoBatterySaver', value),
            ),
            _dropdown(
              'Background Window Sleep Time',
              'sleepTime',
              const ['1min', '5min', '10min', 'Never'],
            ),
            _dropdown(
              'Refresh rate',
              'refreshRate',
              const ['1s', '2s', '5s'],
            ),
            FilledButton(
              onPressed: () => settings.reset(),
              child: const Text('Reset to Default'),
            ),
          ],
        );
      },
    );
  }
}
