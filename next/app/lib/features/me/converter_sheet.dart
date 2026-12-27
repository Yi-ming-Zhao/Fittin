/// Kilograms and pounds (1.6 weight tools): a weight in the other unit, and what can be put
/// on a bar of that unit. For a gym abroad.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'gym_drawing.dart';
import 'me_strings.dart';

/// [from]: the weight it opens with, or one that most lifters know.
/// [forSet]: it is asked for a set, which can take what is on the bar; that is the answer.
Future<Weight?> showConverter(BuildContext context, {Weight? from, bool forSet = false}) =>
    showFittinSheet<Weight>(
      context,
      title: context.appRead.s.ms('converter'),
      builder: (_) => _Converter(from: from, forSet: forSet),
    );

class _Converter extends StatefulWidget {
  const _Converter({this.from, required this.forSet});

  final Weight? from;
  final bool forSet;

  @override
  State<_Converter> createState() => _ConverterState();
}

class _ConverterState extends State<_Converter> {
  late WeightUnit _unit = widget.from?.unit ?? context.appRead.unit;
  late String _text = number(widget.from?.value ?? usualSample(_unit).value);
  bool _fresh = true;
  Converted? _found;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _convert();
  }

  WeightUnit get _other => isKg(_unit) ? const WeightUnitLbs() : const WeightUnitKg();

  Future<void> _convert() async {
    final app = context.appRead;
    final asked = ++_asked;
    final value = double.tryParse(_text);
    if (value == null) return setState(() => _found = null);
    final found = await app.attempt(
      () => app.core.convert(Weight(value: value, unit: _unit), _other),
    );
    if (found != null && mounted && asked == _asked) setState(() => _found = found);
  }

  void _key(String key) {
    setState(() {
      _text = NumberKeys.type(_text, key, fresh: _fresh);
      _fresh = false;
    });
    _convert();
  }

  /// The other way around, starting from what was found.
  void _swap() {
    final found = _found;
    setState(() {
      _unit = _other;
      if (found != null) _text = number(found.weight.value);
      _fresh = true;
    });
    _convert();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final found = _found;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Side(
                  value: _text.isEmpty ? '—' : _text,
                  unit: unitText(_unit),
                  active: true,
                ),
              ),
              SizedBox.square(
                dimension: Targets.min,
                child: IconButton(
                  key: const Key('convert-swap'),
                  tooltip: s.ms('swapUnits'),
                  icon: Icon(Icons.swap_horiz_rounded, color: t.fgDim),
                  onPressed: _swap,
                ),
              ),
              Expanded(
                child: _Side(
                  key: const Key('converted'),
                  value: found == null ? '—' : number(found.weight.value),
                  unit: unitText(_other),
                  active: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x4),
          if (found != null) ...[
            PlateBar(plates: found.plates, compact: true),
            const SizedBox(height: Space.x1),
            Text(
              s.ms('onTheirBar', {
                'bar': weightText(found.plates.bar),
                'w': weightText(found.loaded),
                'back': weightText(found.back),
              }),
              textAlign: TextAlign.center,
              style: type.label.copyWith(color: t.fgDim, fontFeatures: type.numInline.fontFeatures),
            ),
          ] else
            const SizedBox(height: 104),
          const SizedBox(height: Space.x2),
          NumberKeys(
            onKey: _key,
            action: s.ms(widget.forSet ? 'useForSet' : 'close'),
            onAction: widget.forSet && found == null
                ? null
                : () => Navigator.of(context).pop(widget.forSet ? found?.loaded : null),
          ),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({super.key, required this.value, required this.unit, required this.active});

  final String value, unit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FittinCard(
      selected: active,
      padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x4),
      child: BigNum(
        value,
        unit: value == '—' ? null : unit,
        align: Alignment.center,
        color: value == '—' ? t.fgFaint : null,
      ),
    );
  }
}
