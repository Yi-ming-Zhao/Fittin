/// The routes on this device: how much room they take, and the way to each.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/workout_row.dart';
import 'cardio_api.dart';
import 'cardio_record_screen.dart';
import 'cardio_strings.dart';

class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  List<RouteCard>? _routes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final routes = await app.attempt(app.core.routes, retry: again(_load));
    if (!mounted) return;
    setState(() {
      _routes = routes ?? _routes;
      _failed = routes == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = CardioStrings(s);
    final routes = _routes;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(eyebrow: w.cardio, title: w.routes, subtitle: w.routesSub, back: true),
        if (routes == null)
          _failed
              ? FittinCard(
                  child: ErrorState(title: w.errorTitle, body: w.errorBody, onRetry: _load),
                )
              : const WorkoutGroup(children: [WorkoutRowSkeleton(), WorkoutRowSkeleton()])
        else if (routes.isEmpty)
          FittinCard(
            child: EmptyState(
              icon: Icons.route_outlined,
              title: w.routesEmpty,
              body: w.routesEmptyBody,
            ),
          )
        else
          WorkoutGroup(
            children: [
              for (final route in routes)
                DayRow(
                  key: Key('route-${route.record.id}'),
                  at: route.record.at,
                  withMonth: true,
                  title: route.record.name,
                  value: route.record.km == null ? null : kmText(route.record.km!),
                  lines: ['${w.source(route.record.source)} · ${at(route.record.at).year}'],
                  note: bytesText(route.bytes),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CardioRecordScreen(id: route.record.id),
                      ),
                    );
                    if (mounted) await _load();
                  },
                ),
            ],
          ),
      ],
    );
  }
}
