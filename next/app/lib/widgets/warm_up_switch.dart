/// Whether the core puts warm-up sets before an exercise when the program has none.
library;

import 'package:material_ui/material_ui.dart';

import '../app/state.dart';
import '../bridge/core.dart';
import '../design/design.dart';
import 'set_strings.dart';

/// The switch for [exercise]. Nothing until the core has answered, and nothing for an
/// exercise that never gets warm-ups.
class WarmUpSwitch extends StatefulWidget {
  const WarmUpSwitch({super.key, required this.exercise});

  final String exercise;

  @override
  State<WarmUpSwitch> createState() => _WarmUpSwitchState();
}

class _WarmUpSwitchState extends State<WarmUpSwitch> {
  bool? _on;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final app = context.appRead;
    final view = await app.attempt(() => app.core.exercise(widget.exercise));
    if (view != null && mounted) setState(() => _on = view.warmUps);
  }

  Future<void> _set(bool on) async {
    final app = context.appRead;
    final before = _on;
    setState(() => _on = on);
    final view = await app.attempt(() => app.core.setWarmUps(widget.exercise, on: on));
    if (mounted) setState(() => _on = view == null ? before : view.warmUps);
  }

  @override
  Widget build(BuildContext context) {
    final on = _on;
    if (on == null) return const SizedBox.shrink();
    final s = context.s;
    return RowGroup(
      children: [
        SwitchRow(
          key: const Key('warm-ups'),
          icon: Icons.local_fire_department_outlined,
          label: s.ss('warmUps'),
          sub: s.ss('warmUpsSub'),
          value: on,
          onChanged: _set,
        ),
      ],
    );
  }
}
