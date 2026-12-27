/// A record typed in by hand, or a saved one corrected: only the fields its activity needs.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/number_form.dart';
import '../../widgets/when_row.dart';
import 'activities_screen.dart';
import 'cardio_api.dart';
import 'cardio_format.dart';
import 'cardio_strings.dart';

/// Pops true when it was saved.
class CardioEditorScreen extends StatefulWidget {
  const CardioEditorScreen({
    super.key,
    required CardioRecordView this.record,
    this.review = false,
    this.problems = const [],
  }) : activity = null;

  const CardioEditorScreen.fresh({super.key, required CardioActivityView this.activity})
    : record = null,
      review = false,
      problems = const [];

  final CardioRecordView? record;
  final CardioActivityView? activity;

  /// The record is a recording that is saved for the first time.
  final bool review;

  /// What was wrong when it was to be saved as it is.
  final List<CardioProblem> problems;

  @override
  State<CardioEditorScreen> createState() => _CardioEditorScreenState();
}

/// The field for the time with the pauses, which is no metric.
const _elapsed = 'elapsed';

class _CardioEditorScreenState extends State<CardioEditorScreen> {
  late final String _id = widget.record?.card.id ?? 'cardio-record:${newId()}';
  late String _activity = widget.record?.form.activity ?? widget.activity!.id;
  late String _name = widget.record?.card.name ?? widget.activity!.name;
  late List<MetricField> _fields = widget.record?.fields ?? widget.activity!.fields;
  late List<FormNumber> _numbers = _make({
    for (final value in widget.record?.form.metrics ?? const <MetricValue>[])
      value.metric.runtimeType: value.value,
  }, widget.record?.elapsed);
  late DateTime _when = widget.record == null ? DateTime.now() : at(widget.record!.form.at);
  late final _note = TextEditingController(text: widget.record?.note ?? '');
  late List<CardioProblem> _problems = widget.problems;
  final _rows = <Object, GlobalKey>{};
  int _active = 0;
  bool _fresh = true;
  bool _moved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _active = _numbers.indexWhere((number) => number.required && number.isEmpty);
    if (_active < 0) _active = 0;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  List<FormNumber> _make(Map<Type, double> values, double? elapsed) {
    final w = CardioStrings(context.appRead.s);
    return [
      for (final field in _fields)
        FormNumber(
          id: field.metric,
          label: w.metric(field.metric),
          unit: metricUnit(field.metric),
          kind: isTime(field.metric)
              ? FormKind.time
              : isWhole(field.metric)
              ? FormKind.whole
              : FormKind.number,
          digits: field.metric is CardioMetricSteps ? 7 : 5,
          required: field.required,
          value: values[field.metric.runtimeType],
        ),
      FormNumber(id: _elapsed, label: w.withPauses, kind: FormKind.time, value: elapsed),
    ];
  }

  CardioForm _form() => CardioForm(
    activity: _activity,
    at: widget.record != null && !_moved
        ? widget.record!.form.at
        : _when.millisecondsSinceEpoch.toDouble(),
    metrics: [
      for (final number in _numbers)
        if (number.id case final CardioMetric metric when !number.isEmpty)
          MetricValue(metric: metric, value: _exact(metric, number.value!)),
    ],
    elapsed: _exactElapsed(),
    note: _note.text,
  );

  /// What is shown rounded and was not touched is sent as it was measured.
  double _exact(CardioMetric metric, double typed) {
    final before = widget.record?.form.metrics
        .where((value) => value.metric.runtimeType == metric.runtimeType)
        .firstOrNull
        ?.value;
    if (before == null) return typed;
    final shown = FormNumber(
      id: metric,
      label: '',
      kind: _numbers.firstWhere((number) => number.id == metric).kind,
      value: before,
    ).value;
    return shown == typed ? before : typed;
  }

  double? _exactElapsed() {
    final typed = _numbers.last.value, before = widget.record?.elapsed;
    if (typed == null || before == null) return typed;
    return typed == before.roundToDouble() ? before : typed;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = context.appRead;
    final form = _form();
    final saved = await app.attempt(
      () => widget.review
          ? app.core.saveRecording(_id, form: form)
          : app.core.saveCardioRecord(_id, form),
      retry: again(_save),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _problems = saved?.problems ?? const [];
    });
    if (saved == null) return;
    if (saved.record != null) return Navigator.of(context).pop(true);
    // To the first number that is wrong.
    final wrong = _numbers.indexWhere((number) => _problemOf(number) != null);
    if (wrong >= 0) _choose(wrong);
  }

  CardioProblem? _problemOf(FormNumber number) => _problems.where((problem) {
    return switch (problem) {
      CardioProblemMissing(:final metric) ||
      CardioProblemRange(:final metric) => number.id.runtimeType == metric.runtimeType,
      CardioProblemHeartRates() => number.id is CardioMetricMaxHeartRate,
      CardioProblemElapsed() => number.id == _elapsed,
      _ => false,
    };
  }).firstOrNull;

  void _choose(int index) {
    setState(() {
      _active = index;
      _fresh = true;
    });
    final row = _rows[_numbers[index].id]?.currentContext;
    if (row != null) {
      Scrollable.ensureVisible(
        row,
        alignment: 0.4,
        duration: Motion.of(context, Motion.small),
        curve: Motion.enter,
      );
    }
  }

  /// Another activity keeps what both ask for.
  Future<void> _changeActivity() async {
    final chosen = await Navigator.of(
      context,
    ).push<CardioActivityView>(MaterialPageRoute(builder: (_) => const ActivitiesScreen.choose()));
    if (chosen == null || !mounted) return;
    final values = {
      for (final number in _numbers)
        if (number.id is CardioMetric && !number.isEmpty) number.id.runtimeType: number.value!,
    };
    final elapsed = _numbers.last.value;
    setState(() {
      _activity = chosen.id;
      _name = chosen.name;
      _fields = chosen.fields;
      _numbers = _make(values, elapsed);
      _active = 0;
      _fresh = true;
      _problems = const [];
    });
  }

  Future<void> _pickWhen() async {
    final picked = await pickMoment(context, _when);
    if (picked == null || !mounted) return;
    setState(() {
      _when = picked;
      _moved = true;
    });
  }

  String? _text(FormNumber number) {
    final problem = _problemOf(number);
    if (problem == null) return null;
    return CardioStrings(context.s).problem(problem, (metric) {
      final field = _fields.firstWhere((one) => one.metric.runtimeType == metric.runtimeType);
      return CardioStrings(context.s)
          .range(limitText(metric, field.least), limitText(metric, field.most));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = CardioStrings(s);
    final t = context.tokens;
    final when = _when.millisecondsSinceEpoch.toDouble();
    final missing = _numbers.indexWhere(
      (number) => number.required && number.isEmpty && number.id != _numbers[_active].id,
    );
    final next = missing >= 0 || (_numbers[_active].required && _numbers[_active].isEmpty);
    final general = _problems
        .where((one) => one is CardioProblemNote || one is CardioProblemFuture)
        .firstOrNull;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final required = [
      for (final (i, n) in _numbers.indexed)
        if (n.required) (i, n),
    ];
    final rest = [
      for (final (i, n) in _numbers.indexed)
        if (!n.required) (i, n),
    ];
    Widget row((int, FormNumber) entry) => FormNumberRow(
      key: _rows.putIfAbsent(entry.$2.id, GlobalKey.new),
      number: entry.$2,
      active: entry.$1 == _active,
      problem: _text(entry.$2),
      onTap: () {
        FocusScope.of(context).unfocus();
        _choose(entry.$1);
      },
    );
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return PageScaffold(
      layout: PageLayout.detail,
      // The keys of the phone take the place of ours while the note is written.
      bottomBar: typing
          ? null
          : Padding(
              padding: EdgeInsets.fromLTRB(side, 0, side, Space.x3),
              child: NumberKeys(
                onKey: (key) => setState(() {
                  _numbers[_active].type(key, fresh: _fresh);
                  _fresh = false;
                  _problems = const [];
                }),
                action: next ? w.next : w.save,
                actionIcon: next ? Icons.arrow_downward_rounded : Icons.check_rounded,
                actionKey: const Key('cardio-editor-save'),
                onAction: _saving
                    ? null
                    : next
                    ? () => missing >= 0 ? _choose(missing) : _save()
                    : _save,
              ),
            ),
      children: [
        ScreenHeader(
          eyebrow: widget.record == null ? w.newRecord : w.edit,
          title: _name,
          back: true,
          bottom: Space.x4,
        ),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('editor-activity'),
              icon: Icons.swap_horiz_rounded,
              label: w.activity,
              value: _name,
              onTap: _changeActivity,
            ),
            SettingsRow(
              key: const Key('editor-when'),
              icon: Icons.schedule_rounded,
              label: w.when,
              value: '${dateText(s, when)} · ${timeText(when)}',
              onTap: _pickWhen,
            ),
          ],
        ),
        SectionLabel(w.required, top: Space.x6),
        for (final entry in required) row(entry),
        SectionLabel(w.optional, top: Space.x6),
        for (final entry in rest) row(entry),
        const SizedBox(height: Space.x4),
        TextField(
          key: const Key('editor-note'),
          controller: _note,
          maxLength: 500,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(labelText: w.note, hintText: w.noteHint, counterText: ''),
        ),
        if (general != null) ...[
          const SizedBox(height: Space.x2),
          Text(w.problem(general, (_) => ''), style: context.type.label.copyWith(color: t.danger)),
        ],
      ],
    );
  }
}
