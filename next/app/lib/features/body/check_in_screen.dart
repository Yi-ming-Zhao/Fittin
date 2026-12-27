/// How the lifter slept and feels on a day. It is theirs alone: it stays on this device, and
/// the page never shows the words of a private entry.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/common.dart' show confirm;
import '../../widgets/number_form.dart';
import 'body_api.dart';
import 'body_strings.dart';
import 'check_in_sheets.dart';
import 'check_in_strings.dart';

const _parts = <BodyPart>[
  BodyPartShoulder(),
  BodyPartBack(),
  BodyPartElbow(),
  BodyPartHip(),
  BodyPartKnee(),
  BodyPartOther(),
];

const _kinds = <PrivateKind>[
  PrivateKindCycle(),
  PrivateKindPostpartum(),
  PrivateKindMedication(),
  PrivateKindSupplements(),
];

const _emptyForm = CheckInForm(trigger: '');

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  CheckInView? _view;
  bool _failed = false;

  /// The form as it was tapped; the core may still be saving it.
  CheckInForm _form = _emptyForm;

  /// Counts what was asked, so that an older answer does not take the place of a newer one.
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([Date? day]) async {
    final app = context.appRead;
    final asked = ++_asked;
    final view = await app.attempt(() => app.core.checkIn(day), retry: again(() => _load(day)));
    if (!mounted || asked != _asked) return;
    setState(() {
      _failed = view == null;
      _show(view ?? _view);
    });
  }

  void _show(CheckInView? view) {
    _view = view;
    _form = view?.form ?? _emptyForm;
  }

  /// What is wrong, or null when it could not be saved.
  Future<List<CheckInProblem>?> _took(
    Future<(CheckInView?, List<CheckInProblem>)> Function(Core core) save,
  ) async {
    final app = context.appRead;
    final asked = ++_asked;
    final saved = await app.attempt(() => save(app.core));
    if (!mounted) return null;
    if (asked == _asked) setState(() => _show(saved?.$1 ?? _view));
    return saved?.$2;
  }

  Future<List<CheckInProblem>?> _save(CheckInForm form) {
    final day = _view!.day;
    return _took((core) => core.saveCheckIn(day, form));
  }

  /// A tap is on screen at once.
  void _tap(CheckInForm form) {
    setState(() => _form = form);
    _save(form);
  }

  Future<void> _pickDay() async {
    final day = _view!.day;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(day.year, day.month, day.day),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    await _load(Date(year: picked.year, month: picked.month, day: picked.day));
  }

  Future<void> _openPrivate(PrivateKind kind) async {
    final app = context.appRead;
    final w = CheckInStrings(app.s);
    final day = _view!.day;
    var adult = false;
    var old = '';
    if (_view!.private.contains(kind)) {
      final words = await app.attempt(() => app.core.privateEntry(day, kind));
      if (words == null || !mounted) return;
      old = words;
    } else {
      // Asked for every new entry; the answer is not kept.
      final yes = await showFittinDialog<bool>(
        context,
        title: w.adultTitle,
        body: w.adultBody,
        actions: [DialogAction(w.notNow, false), DialogAction(w.adultYes, true, primary: true)],
      );
      if (yes != true || !mounted) return;
      adult = true;
    }
    await showWords(
      context,
      title: w.kind(kind),
      old: old,
      save: (words) => _took((core) => core.savePrivateEntry(day, kind, words, adult: adult)),
    );
  }

  Future<void> _openTrigger() {
    final w = CheckInStrings(context.appRead.s);
    return showWords(
      context,
      title: w.trigger,
      hint: w.triggerHint,
      old: _form.trigger,
      save: (words) => _save(_form.having(trigger: words)),
    );
  }

  Future<void> _clear() async {
    final w = CheckInStrings(context.appRead.s);
    final day = _view!.day;
    final yes = await confirm(
      context,
      title: w.clearTitle,
      body: w.clearBody,
      yes: w.clear,
      no: w.keep,
    );
    if (!yes || !mounted) return;
    await _took((core) async => (await core.clearCheckIn(day), const <CheckInProblem>[]));
  }

  Widget _reading(
    String key,
    String label,
    String unit,
    int digits,
    Reading? reading,
    CheckInForm Function(Reading? value) having,
  ) {
    final w = CheckInStrings(context.s);
    return SettingsRow(
      key: Key('check-in-$key'),
      label: label,
      sub: switch (reading?.source) {
        null => null,
        ReadingSourceDevice() => w.device,
        _ => w.own,
      },
      value: reading == null ? w.add : w.reading(reading.value, unit),
      onTap: () => showReading(
        context,
        number: FormNumber(
          id: key,
          label: label,
          unit: unit,
          digits: digits,
          value: reading?.value,
        ),
        old: reading,
        save: (value) => _save(having(value)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = CheckInStrings(context.s);
    final view = _view;
    final form = _form;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          eyebrow: BodyStrings(context.s).body,
          title: w.pageTitle,
          subtitle: w.promise,
          back: true,
          bottom: Space.x4,
        ),
        if (view == null)
          FittinCard(
            child: _failed
                ? ErrorState(
                    title: w.errorTitle,
                    body: BodyStrings(context.s).errorBody,
                    onRetry: _load,
                  )
                : const SizedBox(height: 320),
          )
        else ...[
          _DayRow(
            view: view,
            onPick: _pickDay,
            onBefore: () => _load(view.before),
            onAfter: view.after == null ? null : () => _load(view.after),
          ),
          SectionLabel(w.feel, trailing: w.scale),
          _Feelings(form: form, onChanged: _tap, onTrigger: _openTrigger),
          SectionLabel(w.numbers),
          RowGroup(
            children: [
              _reading('sleep', w.sleep, w.hours, 2, form.sleepHours, (value) {
                return _form.having(sleepHours: () => value);
              }),
              _reading('heart-rate', w.heartRate, w.beats, 3, form.restingHeartRate, (value) {
                return _form.having(restingHeartRate: () => value);
              }),
              _reading('hrv', w.hrv, 'ms', 4, form.hrv, (value) {
                return _form.having(hrv: () => value);
              }),
            ],
          ),
          SectionLabel(w.private),
          RowGroup(
            children: [
              for (final kind in _kinds)
                SettingsRow(
                  key: Key('private-${kind.runtimeType}'),
                  icon: Icons.lock_outline_rounded,
                  label: w.kind(kind),
                  value: view.private.contains(kind) ? w.recorded : w.add,
                  onTap: () => _openPrivate(kind),
                ),
            ],
          ),
          const SizedBox(height: Space.x3),
          Text(w.privateNote, style: context.type.label.copyWith(color: context.tokens.fgMuted)),
          if (form != _emptyForm || view.private.isNotEmpty) ...[
            const SizedBox(height: Space.x6),
            TextAction(
              key: const Key('check-in-clear'),
              label: w.clear,
              icon: Icons.delete_outline_rounded,
              danger: true,
              onPressed: _clear,
            ),
          ],
        ],
      ],
    );
  }
}

/// The same form with something else in it. Functions, as null is an answer too.
extension on CheckInForm {
  CheckInForm having({
    int? Function()? sleepQuality,
    int? Function()? energy,
    int? Function()? recovery,
    int? Function()? discomfort,
    BodyPart? Function()? part,
    String? trigger,
    Reading? Function()? sleepHours,
    Reading? Function()? restingHeartRate,
    Reading? Function()? hrv,
  }) => CheckInForm(
    sleepQuality: sleepQuality == null ? this.sleepQuality : sleepQuality(),
    energy: energy == null ? this.energy : energy(),
    recovery: recovery == null ? this.recovery : recovery(),
    discomfort: discomfort == null ? this.discomfort : discomfort(),
    part: part == null ? this.part : part(),
    trigger: trigger ?? this.trigger,
    sleepHours: sleepHours == null ? this.sleepHours : sleepHours(),
    restingHeartRate: restingHeartRate == null ? this.restingHeartRate : restingHeartRate(),
    hrv: hrv == null ? this.hrv : hrv(),
  );
}

/// The day, with the one before and the one after it.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.view,
    required this.onPick,
    required this.onBefore,
    required this.onAfter,
  });

  final CheckInView view;
  final VoidCallback onPick;
  final VoidCallback onBefore;
  final VoidCallback? onAfter;

  @override
  Widget build(BuildContext context) {
    final w = CheckInStrings(context.s);
    final day = w.day(view.day);
    return Row(
      children: [
        GlassIconButton(
          key: const Key('day-before'),
          icon: Icons.chevron_left_rounded,
          tooltip: w.dayBefore,
          onPressed: onBefore,
        ),
        Expanded(
          child: Pressable(
            key: const Key('check-in-day'),
            onTap: onPick,
            borderRadius: BorderRadius.circular(Radii.inner),
            semanticLabel: w.chooseDay(day),
            excludeChildSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Targets.min),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today_rounded, size: 18, color: context.tokens.fgDim),
                  const SizedBox(width: Space.x2),
                  Flexible(child: Text(day, style: context.type.heading)),
                ],
              ),
            ),
          ),
        ),
        GlassIconButton(
          key: const Key('day-after'),
          icon: Icons.chevron_right_rounded,
          tooltip: w.dayAfter,
          onPressed: onAfter,
        ),
      ],
    );
  }
}

class _Feelings extends StatelessWidget {
  const _Feelings({required this.form, required this.onChanged, required this.onTrigger});

  final CheckInForm form;
  final ValueChanged<CheckInForm> onChanged;
  final VoidCallback onTrigger;

  @override
  Widget build(BuildContext context) {
    final w = CheckInStrings(context.s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.x4,
            children: [
              _Scale(
                name: 'sleep-quality',
                label: w.sleepQuality,
                value: form.sleepQuality,
                onChanged: (value) => onChanged(form.having(sleepQuality: () => value)),
              ),
              _Scale(
                name: 'energy',
                label: w.energy,
                value: form.energy,
                onChanged: (value) => onChanged(form.having(energy: () => value)),
              ),
              _Scale(
                name: 'recovery',
                label: w.recovery,
                value: form.recovery,
                onChanged: (value) => onChanged(form.having(recovery: () => value)),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.cardGap),
        FittinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.x4,
            children: [
              _Scale(
                name: 'discomfort',
                label: w.discomfort,
                hint: w.discomfortScale,
                from: 0,
                to: 10,
                value: form.discomfort,
                onChanged: (value) => onChanged(form.having(discomfort: () => value)),
              ),
              if ((form.discomfort ?? 0) > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(w.where),
                    const SizedBox(height: Space.x1),
                    Wrap(
                      spacing: Space.x2,
                      children: [
                        for (final part in _parts)
                          FittinChip(
                            key: Key('part-${part.runtimeType}'),
                            label: w.part(part),
                            selected: form.part == part,
                            onTap: () =>
                                onChanged(form.having(part: () => form.part == part ? null : part)),
                          ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
        if ((form.discomfort ?? 0) > 0) ...[
          const SizedBox(height: Space.cardGap),
          RowGroup(
            children: [
              SettingsRow(
                key: const Key('trigger'),
                label: w.trigger,
                sub: form.trigger.isEmpty ? null : form.trigger,
                value: form.trigger.isEmpty ? w.add : null,
                onTap: onTrigger,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A row of numbers. The one that is on is tapped again to take it off.
class _Scale extends StatelessWidget {
  const _Scale({
    required this.name,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.from = 1,
    this.to = 5,
  });

  final String name;
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;
  final String? hint;
  final int from;
  final int to;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.x2,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(label, style: type.heading),
            if (hint != null)
              Text(hint!, style: type.label.copyWith(color: context.tokens.fgMuted)),
          ],
        ),
        const SizedBox(height: Space.x1),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: label,
          child: LayoutBuilder(
            builder: (context, box) => Wrap(
              // Five stay in one row on the smallest phone too.
              spacing: ((box.maxWidth - 5 * Targets.min) / 4).clamp(0, Space.x1),
              children: [
                for (var n = from; n <= to; n++)
                  FittinChip(
                    key: Key('$name-$n'),
                    label: '$n',
                    number: true,
                    selected: value == n,
                    onTap: () => onChanged(value == n ? null : n),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
