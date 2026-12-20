/// What a program asks before it starts: the maxes, in the lifter's unit.
library;

import 'package:material_ui/material_ui.dart';

import '../app/format.dart';
import '../app/ids.dart';
import '../app/state.dart';
import '../app/theme.dart';
import '../bridge/core.dart';
import '../widgets/common.dart';
import 'start_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.program});

  final String program;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  /// Made once, so pressing Start twice, or trying again, starts one run.
  final _runId = newId();
  final _entered = <String, Weight>{};
  Setup? _setup;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final setup = await app.attempt(() => app.core.setup(widget.program));
    if (setup != null && mounted) setState(() => _setup = setup);
  }

  Future<void> _enter(MaxView max) async {
    final app = context.appRead;
    final s = app.s;
    final now = _entered[max.lift];
    final result = await showPad(
      context,
      kind: PadKind.weight,
      title: s.t('setMaxTitle', {'name': max.name, 'kind': kindText(s, max.kind)}),
      message: s.t(max.kind is MaxKindOneRepMax ? 'oneRmHelp' : 'tmHelp'),
      value: now?.value,
      unit: unitText(app.unit),
      allowBlank: true,
    );
    if (result == null || !mounted) return;
    setState(() {
      final value = result.value;
      if (value == null || value <= 0) {
        _entered.remove(max.lift);
      } else {
        _entered[max.lift] = Weight(value: value, unit: app.unit);
      }
    });
  }

  Future<void> _start() async {
    final setup = _setup;
    if (setup == null || _starting) return;
    setState(() => _starting = true);
    final app = context.appRead;
    final maxes = [
      for (final max in setup.maxes)
        if (_entered[max.lift] != null) LiftMax(lift: max.lift, max: _entered[max.lift]!),
    ];
    final home = await app.attempt(
      () => app.core.startRun(id: _runId, program: widget.program, maxes: maxes),
    );
    if (!mounted) return;
    setState(() => _starting = false);
    if (home == null) return;
    app.showHome(home);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.palette;
    final setup = _setup;
    final kinds = {
      for (final max in setup?.maxes ?? const <MaxView>[]) max.kind is MaxKindOneRepMax,
    };
    return Screen(
      title: setup == null ? '' : s.t('setupTitle', {'name': setup.program.name}),
      body: setup == null
          ? const Center(child: CircularProgressIndicator())
          : Scroll(
              children: [
                ProgramTile(program: setup.program, showChevron: false),
                if (setup.maxes.isNotEmpty)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Heading(s.t('yourMaxes')),
                        Muted(s.t('maxesSub')),
                        const SizedBox(height: 6),
                        for (final max in setup.maxes)
                          _MaxRow(max: max, value: _entered[max.lift], onTap: () => _enter(max)),
                        const SizedBox(height: 8),
                        if (kinds.contains(false)) Muted(s.t('tmHelp')),
                        if (kinds.contains(true)) Muted(s.t('oneRmHelp')),
                        const SizedBox(height: 4),
                        Text(s.t('maxBlank'), style: TextStyle(fontSize: 13.5, color: p.tx3)),
                      ],
                    ),
                  ),
              ],
            ),
      bottom: setup == null
          ? null
          : BigButton(
              label: s.t('startProgram'),
              icon: Icons.play_arrow_rounded,
              onPressed: _starting ? null : _start,
            ),
    );
  }
}

class _MaxRow extends StatelessWidget {
  const _MaxRow({required this.max, required this.value, required this.onTap});

  final MaxView max;
  final Weight? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = context.palette;
    return Semantics(
      button: true,
      label: '${max.name} ${kindText(s, max.kind)}',
      excludeSemantics: false,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      max.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Muted(kindText(s, max.kind), size: 12.5),
                  ],
                ),
              ),
              Text(
                value == null ? s.t('notEntered') : weightText(value!),
                style: TextStyle(
                  fontSize: value == null ? 15 : 22,
                  fontWeight: FontWeight.w700,
                  color: value == null ? p.acTx : p.tx,
                  fontFeatures: tabular,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.tx3),
            ],
          ),
        ),
      ),
    );
  }
}
