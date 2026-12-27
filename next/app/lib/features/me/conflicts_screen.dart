/// What two devices changed without knowing of each other, both versions side by side. The
/// core kept both; the lifter says which one is right, or keeps both.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/account_strings.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'backups_screen.dart';
import 'me_widgets.dart';

class ConflictsScreen extends StatefulWidget {
  const ConflictsScreen({super.key});

  @override
  State<ConflictsScreen> createState() => _ConflictsScreenState();
}

class _ConflictsScreenState extends State<ConflictsScreen> {
  List<Conflict>? _conflicts;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await readFor(app, app.core.conflicts);
    if (read == null || !mounted) return;
    setState(() {
      _failure = read.$2;
      _conflicts = read.$1 ?? _conflicts;
    });
  }

  Future<void> _open(Conflict conflict) async {
    final app = context.appRead;
    final choice = await showFittinSheet<({String keep, bool both})>(
      context,
      eyebrow: app.s.ac('keepWhich'),
      title: conflictText(app.s, conflict.about),
      builder: (_) => _ChooseSheet(conflict: conflict),
    );
    if (choice == null) return;
    final left = await app.account.settle(conflict, choice.keep, both: choice.both);
    if (left == null) return;
    app.say(app.s.ac('settled'));
    if (mounted) setState(() => _conflicts = left);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final conflicts = _conflicts;
    final failure = _failure;
    final some = conflicts != null && conflicts.isNotEmpty;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(
          back: true,
          eyebrow: s.ac('account'),
          title: s.ac('twiceTitle'),
          subtitle: some ? s.ac('twiceSub') : null,
        ),
        if (failure != null)
          PageFailure(title: s.ac('errTwice'), failure: failure, onRetry: _load)
        else if (conflicts == null)
          const SkeletonCard(lines: [0.6, 0.4, 0.6, 0.4], height: 200)
        else if (conflicts.isEmpty)
          FittinCard(
            child: EmptyState(
              icon: Icons.done_all_rounded,
              title: s.ac('twiceNone'),
              body: s.ac('twiceNoneBody'),
            ),
          )
        else
          for (final (label, day, rows) in _groups(s, conflicts)) ...[
            SectionLabel(label, trailing: day),
            RowGroup(
              children: [
                for (final conflict in rows)
                  SettingsRow(
                    key: Key('conflict-${conflict.id}'),
                    icon: _icon(conflict.about),
                    label: conflictText(s, conflict.about),
                    sub: _versions(s, conflict),
                    onTap: () => _open(conflict),
                  ),
              ],
            ),
          ],
      ],
    );
  }

  /// By workout, the newest first; what is not in a workout comes last.
  List<(String, String?, List<Conflict>)> _groups(Strings s, List<Conflict> conflicts) {
    final workouts = <String, ConflictWorkout>{};
    final of = <String, List<Conflict>>{};
    final other = <Conflict>[];
    for (final conflict in conflicts) {
      final workout = switch (conflict.about) {
        ConflictAboutSet(:final workout) || ConflictAboutNote(:final workout) => workout,
        _ => null,
      };
      if (workout == null) {
        other.add(conflict);
      } else {
        workouts[workout.id] = workout;
        of.putIfAbsent(workout.id, () => []).add(conflict);
      }
    }
    final ordered = workouts.values.toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return [
      for (final workout in ordered)
        (workoutTitle(s, workout.title), dateText(s, workout.startedAt), of[workout.id]!),
      if (other.isNotEmpty) (s.ac('twiceOther'), null, other),
    ];
  }

  static String _versions(Strings s, Conflict conflict) {
    final [a, b, ...more] = [for (final v in conflict.versions) versionText(s, v.shows)];
    return s.ac(more.isEmpty ? 'or' : 'orMore', {'a': a, 'b': b});
  }

  static IconData _icon(ConflictAbout about) => switch (about) {
    ConflictAboutSet() => Icons.fitness_center_rounded,
    ConflictAboutNote() => Icons.notes_rounded,
    ConflictAboutActiveProgram() || ConflictAboutProgram() => Icons.calendar_month_rounded,
    ConflictAboutExercise() => Icons.sports_gymnastics_rounded,
    ConflictAboutGym() => Icons.warehouse_outlined,
    ConflictAboutMeasurement() => Icons.monitor_weight_outlined,
    ConflictAboutCardio() || ConflictAboutActivity() => Icons.directions_run_rounded,
    _ => Icons.palette_outlined,
  };
}

/// "Back squat, set 3".
String conflictText(Strings s, ConflictAbout about) => switch (about) {
  ConflictAboutSet(:final exercise, :final number, :final warmUp) => s.ac(
    warmUp ? 'aWarmUp' : 'aSet',
    {'exercise': liftName(exercise), 'n': number},
  ),
  ConflictAboutNote(:final exercise) =>
    exercise == null ? s.ac('aNote') : s.ac('aNoteOn', {'exercise': liftName(exercise)}),
  ConflictAboutActiveProgram() => s.ac('aProgram'),
  ConflictAboutProgram(:final name) ||
  ConflictAboutGym(:final name) ||
  ConflictAboutPalette(:final name) ||
  ConflictAboutActivity(:final name) => name,
  ConflictAboutMeasurement(:final at) => s.ac('aWeighIn', {'date': dateText(s, at)}),
  ConflictAboutCardio(:final name, :final at) => '$name, ${dateText(s, at)}',
  ConflictAboutExercise(:final name) => liftName(name),
  _ => '',
};

/// One version, short enough to stand next to the other.
String versionText(Strings s, ConflictShows shows) => switch (shows) {
  ConflictShowsNothing() => s.ac('isDeleted'),
  ConflictShowsSet(:final done, :final timed) => doneText(s, done, timed: timed),
  ConflictShowsNote(:final text) => text.isEmpty ? s.ac('noNote') : '“$text”',
  ConflictShowsActiveProgram(:final name) => name,
  ConflictShowsProgram(:final name) || ConflictShowsGym(:final name) => name,
  ConflictShowsExercise(:final name) => liftName(name),
  ConflictShowsPalette(:final name) || ConflictShowsActivity(:final name) => name,
  ConflictShowsMeasurement(
    :final weight,
    :final weightUnit,
    :final bodyFat,
    :final waist,
    :final waistUnit,
    :final note,
  ) =>
    [
      if (weight != null) '${number(weight)} ${unitText(weightUnit)}',
      if (bodyFat != null) s.ac('fat', {'n': number(bodyFat)}),
      if (waist != null)
        s.ac('waist', {'n': '${number(waist)} ${waistUnit is LengthUnitCm ? 'cm' : 'in'}'}),
      if (note.isNotEmpty) '“$note”',
    ].join(', '),
  ConflictShowsCardio(:final card, :final note) => [
    if (card.km case final km?) '${number(km)} km',
    clock(card.seconds.round()),
    if (note.isNotEmpty) '“$note”',
  ].join(', '),
  _ => '',
};

class _ChooseSheet extends StatefulWidget {
  const _ChooseSheet({required this.conflict});

  final Conflict conflict;

  @override
  State<_ChooseSheet> createState() => _ChooseSheetState();
}

class _ChooseSheetState extends State<_ChooseSheet> {
  late String _keep = widget.conflict.versions.first.id;

  void _done({bool both = false}) => Navigator.of(context).pop((keep: _keep, both: both));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final conflict = widget.conflict;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final version in conflict.versions) ...[
            ChoiceTile(
              key: Key('version-${version.id}'),
              title: _title(s, conflict.about, version.shows),
              sub: _sub(s, version),
              leading: switch (version.shows) {
                ConflictShowsPalette(:final colors) => _Swatch(colors),
                _ => null,
              },
              selected: version.id == _keep,
              onTap: () => setState(() => _keep = version.id),
            ),
            const SizedBox(height: Space.x3),
          ],
          const SizedBox(height: Space.x3),
          PrimaryButton(key: const Key('keep-this'), label: s.ac('keepThis'), onPressed: _done),
          if (conflict.both) ...[
            const SizedBox(height: Space.x1),
            Center(
              child: TextAction(
                key: const Key('keep-both'),
                label: s.ac('keepBoth'),
                onPressed: () => _done(both: true),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "Nothing" is a set that was not done, no program, or something deleted.
  static String _title(Strings s, ConflictAbout about, ConflictShows shows) =>
      switch ((about, shows)) {
        (ConflictAboutSet(), ConflictShowsNothing()) => s.ac('notDone'),
        (ConflictAboutNote(), ConflictShowsNothing()) => s.ac('noNote'),
        (ConflictAboutActiveProgram(), ConflictShowsNothing()) => s.ac('noProgram'),
        _ => versionText(s, shows),
      };

  static String _sub(Strings s, ConflictVersion version) {
    final more = switch (version.shows) {
      ConflictShowsProgram(:final weeks, :final days) =>
        '${s.acn('weeks', weeks)}, ${s.acn('daysPerWeek', days)}',
      ConflictShowsGym(:final bars) when bars.isNotEmpty => bars.join(', '),
      _ => null,
    };
    final at = version.at;
    final name = version.thisDevice
        ? s.ac('thisDevice')
        : version.device ?? s.ac(at == null ? 'inWorkout' : 'otherDevice');
    final from = at == null
        ? name
        : s.ac('onDevice', {'name': name, 'time': recentText(s, at, inside: true)});
    return more == null ? from : '$more\n$from';
  }
}

/// The first colours of a palette, small.
class _Swatch extends StatelessWidget {
  const _Swatch(this.colors);

  final List<String> colors;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.inner),
        border: Border.all(color: context.tokens.cardHairline, width: hairline(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final color in colors.take(4))
            Expanded(child: ColoredBox(color: Color(0xFF000000 | _rgb(color)))),
        ],
      ),
    ),
  );

  static int _rgb(String hex) => int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0;
}
