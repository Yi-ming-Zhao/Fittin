/// A temporary screen that proves the bridge on each platform (task 1.1 of
/// openspec/changes/fittin-2-0). It goes away when the real screens arrive.
library;

import 'package:material_ui/material_ui.dart';

import '../../bridge/core.dart';

String formatWeight(Weight weight) {
  var text = weight.value.toStringAsFixed(3);
  text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  return '$text ${weight.unit is WeightUnitKg ? 'kg' : 'lb'}';
}

class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key, required this.core});

  final Core core;

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final _wanted = TextEditingController(text: '101.3');
  About? _about;
  Settings? _settings;
  BarLoad? _load;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run(() async {
      _about = await widget.core.about();
      _settings = await widget.core.settings();
      await _loadBar();
    });
  }

  @override
  void dispose() {
    _wanted.dispose();
    super.dispose();
  }

  /// Runs one step and shows either its result or why it failed.
  Future<void> _run(Future<void> Function() step) async {
    try {
      await step();
      _error = null;
    } on CoreUnavailable catch (error) {
      _error = 'The core is not available: ${error.detail}';
    } on CoreFailed catch (error) {
      _error = 'The core refused: ${error.failure}';
    }
    if (mounted) setState(() {});
  }

  Future<void> _loadBar() async {
    final value = double.tryParse(_wanted.text.trim());
    final unit = _settings?.unit;
    if (value == null || unit == null) {
      _load = null;
      return;
    }
    _load = await widget.core.loadBar(Weight(value: value, unit: unit));
  }

  Future<void> _setUnit(WeightUnit unit) => _run(() async {
    _settings = await widget.core.setUnit(unit);
    await _loadBar();
  });

  @override
  Widget build(BuildContext context) {
    final about = _about;
    final settings = _settings;
    final load = _load;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Fittin core')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) Text(error, key: const Key('error')),
          if (about == null && error == null) const Text('Starting the core…'),
          if (about != null) ...[
            Text('Core ${about.version}, database schema ${about.schema}', key: const Key('about')),
            Text('${about.plans.length} plans in the database', key: const Key('plan-count')),
            for (final plan in about.plans) Text('• ${plan.name}'),
          ],
          if (settings != null) ...[
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              key: const Key('unit'),
              segments: const [
                ButtonSegment(value: true, label: Text('kg')),
                ButtonSegment(value: false, label: Text('lb')),
              ],
              selected: {settings.unit is WeightUnitKg},
              onSelectionChanged: (chosen) =>
                  _setUnit(chosen.single ? const WeightUnitKg() : const WeightUnitLbs()),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('wanted'),
              controller: _wanted,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Weight wanted'),
              onChanged: (_) => _run(_loadBar),
            ),
          ],
          if (load != null) ...[
            const SizedBox(height: 16),
            Text('Load ${formatWeight(load.total)}', key: const Key('total')),
            Text(
              load.perSide.isEmpty
                  ? 'Empty bar'
                  : 'Each side: ${load.perSide.map((p) => '${p.count} × ${formatWeight(p.plate)}').join(' + ')}',
              key: const Key('plates'),
            ),
          ],
        ],
      ),
    );
  }
}
