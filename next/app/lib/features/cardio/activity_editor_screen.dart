/// An activity of the lifter's own: its name, its drawing, whether it has a route, and what a
/// record of it asks for.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'cardio_api.dart';
import 'cardio_strings.dart';

/// Pops true when it was saved.
class ActivityEditorScreen extends StatefulWidget {
  const ActivityEditorScreen({super.key, required this.id, required this.isNew, this.form});

  final String id;
  final bool isNew;

  /// Of the activity itself, or of the one it is a copy of.
  final CardioActivityForm? form;

  @override
  State<ActivityEditorScreen> createState() => _ActivityEditorScreenState();
}

const _metrics = <CardioMetric>[
  CardioMetricDistance(),
  CardioMetricSpeed(),
  CardioMetricPace(),
  CardioMetricIncline(),
  CardioMetricHeartRate(),
  CardioMetricMaxHeartRate(),
  CardioMetricCadence(),
  CardioMetricAscent(),
  CardioMetricCalories(),
  CardioMetricSteps(),
  CardioMetricStrokes(),
  CardioMetricPoolLength(),
  CardioMetricResistance(),
  CardioMetricPower(),
];

class _ActivityEditorScreenState extends State<ActivityEditorScreen> {
  late final _nameEn = TextEditingController(text: widget.form?.nameEn ?? '');
  late final _nameZh = TextEditingController(text: widget.form?.nameZh ?? '');
  late CardioIcon _icon = widget.form?.icon ?? const CardioIconGeneric();
  late bool _gps = widget.form?.gps ?? false;

  /// By the type of the metric: null is not asked, false optional, true required.
  late final Map<Type, bool?> _asked = {
    for (final metric in widget.form?.optional ?? const <CardioMetric>[]) metric.runtimeType: false,
    for (final metric in widget.form?.required ?? const <CardioMetric>[]) metric.runtimeType: true,
  };
  List<CardioActivityProblem> _problems = const [];
  bool _saving = false;

  @override
  void dispose() {
    _nameEn.dispose();
    _nameZh.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = context.appRead;
    final problems = await app.attempt(
      () => app.core.saveCardioActivity(
        widget.id,
        CardioActivityForm(
          nameEn: _nameEn.text,
          nameZh: _nameZh.text,
          icon: _icon,
          gps: _gps,
          required: [
            for (final m in _metrics)
              if (_asked[m.runtimeType] == true) m,
          ],
          optional: [
            for (final m in _metrics)
              if (_asked[m.runtimeType] == false) m,
          ],
        ),
      ),
      retry: again(_save),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _problems = problems ?? const [];
    });
    if (problems != null && problems.isEmpty) Navigator.of(context).pop(true);
  }

  void _turn(CardioMetric metric) => setState(() {
    _asked[metric.runtimeType] = switch (_asked[metric.runtimeType]) {
      null => false,
      false => true,
      true => null,
    };
  });

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final type = context.type;
    final zh = context.s.zh;
    final names = [
      TextField(
        key: const Key('name-en'),
        controller: _nameEn,
        decoration: InputDecoration(labelText: w.nameEn),
      ),
      TextField(
        key: const Key('name-zh'),
        controller: _nameZh,
        decoration: InputDecoration(labelText: w.nameZh),
      ),
    ];
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: PageBottom(
        child: PrimaryButton(
          key: const Key('activity-save'),
          label: w.save,
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ),
      children: [
        ScreenHeader(eyebrow: w.cardio, title: widget.isNew ? w.newActivity : w.edit, back: true),
        // The name in the language of the app first.
        ...zh
            ? [names[1], const SizedBox(height: Space.x3), names[0]]
            : [names[0], const SizedBox(height: Space.x3), names[1]],
        const SizedBox(height: Space.x2),
        Text(
          _problems.isEmpty ? w.nameHelp : w.activityProblem(_problems.first),
          style: type.label.copyWith(color: _problems.isEmpty ? t.fgMuted : t.danger),
        ),
        SectionLabel(w.icon, top: Space.x6),
        GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: Space.x2,
          crossAxisSpacing: Space.x2,
          childAspectRatio: 1.25,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final icon in cardioIcons)
              Pressable(
                key: Key('icon-${icon.runtimeType}'),
                onTap: () => setState(() => _icon = icon),
                haptic: Haptic.selection,
                borderRadius: BorderRadius.circular(Radii.inner),
                selected: icon.runtimeType == _icon.runtimeType,
                semanticLabel: w.iconName(icon),
                excludeChildSemantics: true,
                child: Container(
                  decoration: BoxDecoration(
                    color: icon.runtimeType == _icon.runtimeType ? t.accentDim : null,
                    borderRadius: BorderRadius.circular(Radii.inner),
                    border: Border.all(
                      color: icon.runtimeType == _icon.runtimeType ? t.accent : t.border,
                    ),
                  ),
                  child: Icon(
                    cardioIcon(icon),
                    size: 26,
                    color: icon.runtimeType == _icon.runtimeType ? t.accent : t.fgDim,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.x5),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('activity-gps'),
              icon: Icons.near_me_outlined,
              label: w.gps,
              sub: w.gpsSub,
              trailing: Switch(value: _gps, onChanged: (on) => setState(() => _gps = on)),
              onTap: () => setState(() => _gps = !_gps),
            ),
          ],
        ),
        SectionLabel(w.fields, top: Space.x6),
        Text(w.fieldsHelp, style: type.label.copyWith(color: t.fgMuted)),
        const SizedBox(height: Space.x3),
        RowGroup(
          children: [
            SettingsRow(
              label: w.metric(const CardioMetricDuration()),
              trailing: _Asked(asked: true, w: w),
            ),
            for (final metric in _metrics)
              SettingsRow(
                key: Key('asks-${metric.runtimeType}'),
                label: w.metric(metric),
                trailing: _Asked(asked: _asked[metric.runtimeType], w: w),
                onTap: () => _turn(metric),
              ),
          ],
        ),
      ],
    );
  }
}

class _Asked extends StatelessWidget {
  const _Asked({required this.asked, required this.w});

  final bool? asked;
  final CardioStrings w;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (text, icon, color) = switch (asked) {
      null => (w.off, Icons.radio_button_unchecked_rounded, t.fgMuted),
      false => (w.optional, Icons.adjust_rounded, t.fgDim),
      true => (w.required, Icons.check_circle_rounded, t.accent),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: context.type.label.copyWith(color: color)),
        const SizedBox(width: Space.x2),
        Icon(icon, size: 20, color: color),
      ],
    );
  }
}
