/// All exercises (1.6 "Progress analytics"): the last 30 days in four numbers, then each
/// exercise with its estimate, its best single and which way it goes.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'formula_sheet.dart';
import 'lift_screen.dart';
import 'progress_widgets.dart';
import 'reads.dart';

class LiftsScreen extends StatefulWidget {
  const LiftsScreen({super.key});

  @override
  State<LiftsScreen> createState() => _LiftsScreenState();
}

class _LiftsScreenState extends State<LiftsScreen> with Reads<Progress, LiftsScreen> {
  @override
  Future<Progress> ask(Core core) => core.progress();

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final page = answer;
    return PageScaffold(
      key: const Key('lifts-page'),
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: w.eyebrow, title: w.listTitle, bottom: Space.x5),
        if (page == null)
          PageState(failed: failed, onRetry: read, skeleton: const [_Loading()])
        else
          ..._page(page),
      ],
    );
  }

  List<Widget> _page(Progress page) {
    final w = context.w;
    final main = [
      for (final lift in page.lifts)
        if (lift.sessions > 0) lift,
    ];
    void open(LiftProgress lift) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => LiftScreen(exercise: lift.exercise)));
    Widget rows(List<LiftProgress> lifts) => RowsCard(
      inset: Space.x4,
      children: [
        for (final lift in lifts)
          LiftRow(key: Key('lift-${lift.exercise.id}'), lift: lift, onTap: () => open(lift)),
      ],
    );
    return [
      _Month(overview: page.overview),
      const SizedBox(height: Space.cardGap),
      RowGroup(
        children: [
          SettingsRow(
            key: const Key('choose-formula'),
            icon: Icons.functions_rounded,
            label: w.formulaTitle,
            sub: w.formulaName(context.app.settings?.formula ?? const FormulaEpley()),
            onTap: () => showFormulas(
              context,
              exercise: main.firstOrNull?.exercise.id ?? page.others.firstOrNull?.exercise.id,
            ),
          ),
        ],
      ),
      if (main.isNotEmpty) ...[SectionLabel(w.mainLifts), rows(main)],
      if (page.others.isNotEmpty) ...[SectionLabel(w.otherLifts), rows(page.others)],
      HelpText(w.listHelp),
    ];
  }
}

/// The last 30 days: workouts, days, tonnage, and the exercise that went up most.
class _Month extends StatelessWidget {
  const _Month({required this.overview});

  final Overview overview;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final t = context.tokens;
    final type = context.type;
    final improved = overview.mostImproved;
    Widget stat(String label, String value, [String? unit]) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: Eyebrow(label)),
            const SizedBox(height: Space.x2),
            BigNum(value, unit: unit),
          ],
        ),
      ),
    );
    final line = Container(
      width: hairline(context),
      margin: const EdgeInsets.symmetric(vertical: Space.x4),
      color: t.divider,
    );
    final volume = volumeText(overview.volume30d).split(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(w.lastDays(30), top: 0),
        FittinCard(
          highlight: true,
          padding: const EdgeInsets.symmetric(horizontal: Space.x1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    stat(w.times, '${overview.workouts30d}'),
                    line,
                    stat(w.trainedDays, '${overview.trainedDays30d}'),
                    line,
                    stat(w.volume30, volume.first, volume.last),
                  ],
                ),
              ),
              if (improved != null) ...[
                Container(
                  height: hairline(context),
                  margin: const EdgeInsets.symmetric(horizontal: Space.x3),
                  color: t.divider,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.x3, 14, Space.x3, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${w.mostImproved}: ${improved.exercise.name}',
                          style: type.label,
                        ),
                      ),
                      const SizedBox(width: Space.x3),
                      ChangeIn30(improved.change30d, over: false),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Skeleton(height: 150, radius: Radii.card),
      SizedBox(height: Space.section),
      Skeleton(height: 200, radius: Radii.card),
      SizedBox(height: Space.section),
      Skeleton(height: 320, radius: Radii.card),
    ],
  );
}
