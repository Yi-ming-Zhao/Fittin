/// Everything that was measured, by month.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/workout_row.dart';
import 'body_api.dart';
import 'body_page.dart';
import 'body_strings.dart';
import 'measurement_sheet.dart';

class WeighInsScreen extends StatefulWidget {
  const WeighInsScreen({super.key});

  @override
  State<WeighInsScreen> createState() => _WeighInsScreenState();
}

class _WeighInsScreenState extends State<WeighInsScreen> {
  BodyView? _body;
  bool _failed = false;

  int? _version;

  /// Also after something was undone from its message.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.app.bodyVersion;
    if (version == _version) return;
    _version = version;
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final body = await app.attempt(() => app.core.body(days: 1), retry: again(_load));
    if (!mounted) return;
    setState(() {
      _body = body ?? _body;
      _failed = body == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = BodyStrings(s);
    final body = _body;
    final months = <((int, int), List<MeasurementView>)>[];
    for (final one in body?.log ?? const <MeasurementView>[]) {
      final day = at(one.at);
      final month = (day.year, day.month);
      if (months.lastOrNull?.$1 != month) months.add((month, []));
      months.last.$2.add(one);
    }
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(eyebrow: w.body, title: w.logTitle, back: true, bottom: Space.x2),
        if (body == null)
          _failed
              ? FittinCard(
                  child: ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load),
                )
              : const WorkoutGroup(
                  children: [WorkoutRowSkeleton(), WorkoutRowSkeleton(), WorkoutRowSkeleton()],
                )
        else
          for (final (i, (month, log)) in months.indexed) ...[
            SectionLabel(
              monthText(s, month.$1, month.$2),
              top: i == 0 ? Space.x4 : Space.section,
              trailing: w.logCount(log.length),
            ),
            WorkoutGroup(
              children: [
                for (final one in log)
                  MeasurementRow(
                    view: one,
                    body: body,
                    withMonth: false,
                    onTap: () async {
                      if (await showMeasurement(context, body, old: one) && mounted) await _load();
                    },
                  ),
              ],
            ),
          ],
      ],
    );
  }
}
