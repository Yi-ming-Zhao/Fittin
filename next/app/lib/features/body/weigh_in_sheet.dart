/// The morning's weigh-in: one number on big keys. The weights around the last one are quick
/// keys, so a normal morning is two taps.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'body_api.dart';
import 'body_strings.dart';
import 'measurement_sheet.dart';

/// True when something was saved.
Future<bool> showWeighIn(BuildContext context, BodyView body) async {
  final app = context.appRead;
  final w = BodyStrings(app.s);
  final now = DateTime.now();
  final done = await showFittinSheet<_Done>(
    context,
    eyebrow: '${longDateText(app.s, now)} · ${timeText(now.millisecondsSinceEpoch.toDouble())}',
    title: w.weighIn,
    builder: (_) => _WeighIn(body: body),
  );
  if (done == _Done.more && context.mounted) return showMeasurement(context, body);
  return done == _Done.saved;
}

enum _Done { saved, more }

class _WeighIn extends StatefulWidget {
  const _WeighIn({required this.body});

  final BodyView body;

  @override
  State<_WeighIn> createState() => _WeighInState();
}

class _WeighInState extends State<_WeighIn> {
  /// One id for the sheet: a second try after a failure does not save twice.
  final _id = newId();
  String? _problem;
  bool _busy = false;

  Future<void> _save(double? weight) async {
    if (_busy) return;
    final app = context.appRead;
    final w = BodyStrings(app.s);
    final unit = widget.body.unit;
    _busy = true;
    final problems = await app.attempt(
      () => app.core.saveMeasurement(
        _id,
        MeasurementForm(
          at: DateTime.now().millisecondsSinceEpoch.toDouble(),
          weight: weight == null ? null : Weight(value: weight, unit: unit),
          bodyFat: null,
          waist: null,
          note: '',
        ),
      ),
      retry: again(() => _save(weight)),
    );
    _busy = false;
    if (problems == null || !mounted) return;
    if (problems.isNotEmpty) {
      setState(() => _problem = w.problem(problems.first, kg: isKg(unit)));
      return;
    }
    Navigator.of(context).pop(_Done.saved);
    app.say(w.savedWeight('${number(weight!)} ${unitText(unit)}'));
  }

  @override
  Widget build(BuildContext context) {
    final w = BodyStrings(context.s);
    final body = widget.body;
    final last = body.weight.latest;
    final unit = unitText(body.unit);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NumberPad(
            initial: last == null ? null : number(last),
            unit: unit,
            message: _problem,
            line: last == null
                ? null
                : w.last('${number(last)} $unit', w.day(body.weight.at!).toLowerCase()),
            quick: [for (final near in body.near) (number(near), near)],
            doneLabel: w.save,
            onDone: (text) => _save(double.tryParse(text)),
            onQuick: _save,
          ),
          const SizedBox(height: Space.x1),
          TextAction(
            key: const Key('weigh-in-more'),
            label: w.more,
            onPressed: () => Navigator.of(context).pop(_Done.more),
          ),
        ],
      ),
    );
  }
}
