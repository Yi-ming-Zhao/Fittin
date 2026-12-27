/// The cardio routes in the account (1.6 "Local activity routes", the uploaded ones). They
/// were uploaded one by one, on purpose, so they are also brought here and deleted one by one.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/account.dart';
import '../../app/account_strings.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../cardio/cardio_record_screen.dart';
import 'me_widgets.dart';

class CloudRoutesScreen extends StatefulWidget {
  const CloudRoutesScreen({super.key});

  @override
  State<CloudRoutesScreen> createState() => _CloudRoutesScreenState();
}

class _CloudRoutesScreenState extends State<CloudRoutesScreen> {
  List<CloudRoute>? _routes;
  String? _next;
  bool _busy = false;
  AccountTrouble? _trouble;

  /// The records on this device that have a route, by what it is called in the account.
  Map<String, String> _here = const {};

  @override
  void initState() {
    super.initState();
    _load();
    _lookHere();
  }

  Future<void> _lookHere() async {
    final app = context.appRead;
    final here = await app.attempt(app.core.routesHere);
    if (here == null || !mounted) return;
    setState(() => _here = {for (final route in here) route.id: route.record});
  }

  /// The first page, or with [more] the next one.
  Future<void> _load({bool more = false}) async {
    if (_busy) return;
    final account = context.appRead.account;
    _busy = true;
    if (mounted && more) setState(() {});
    try {
      final (routes, next) = await account.routes(after: more ? _next : null);
      if (!mounted) return;
      setState(() {
        _routes = [if (more) ...?_routes, ...routes];
        _next = next;
        _trouble = null;
      });
    } on AccountFailed catch (error) {
      if (!mounted) return;
      if (more) {
        // What is there stays; the button is still below it.
        context.appRead.say(accountTroubleText(context.appRead.s, error.what));
      }
      setState(() => _trouble = more ? null : error.what);
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _open(CloudRoute route) async {
    final app = context.appRead;
    final s = app.s;
    final chosen = await showFittinSheet<_Chosen>(
      context,
      eyebrow: s.ac('cloudEyebrow'),
      title: routeName(s, route),
      builder: (_) => _RouteSheet(route: route, record: _here[route.id]),
    );
    if (!mounted) return;
    switch (chosen) {
      case null:
        return;
      case _OpenRecord(:final record):
        await _show(record);
      case _Brought(:final taken):
        app.bodyChanged();
        final (text, record) = switch (taken) {
          TakenRouteAdded(:final record) => ('cloudAdded', record),
          TakenRouteMade(:final record) => ('cloudMade', record),
          _ => ('cloudHereBody', (taken as TakenRouteHere).record),
        };
        app.say(s.ac(text), action: s.ac('cloudOpen'), onAction: () => _show(record));
        await _lookHere();
      case _Delete():
        final trouble = await app.account.deleteRoute(route);
        app.say(trouble == null ? s.ac('cloudDeleted') : accountTroubleText(s, trouble));
        if (trouble == null && mounted) {
          setState(() => _routes = [...?_routes?.where((other) => other.id != route.id)]);
        }
    }
  }

  Future<void> _show(String record) async {
    if (!mounted) return;
    await openPage<void>(context, CardioRecordScreen(id: record));
    // It can be removed from the account there, and its route from this device.
    if (!mounted) return;
    await _lookHere();
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final routes = _routes;
    final trouble = _trouble;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: s.ac('cloudEyebrow'), title: s.ac('cloudTitle')),
        if (trouble != null)
          FittinCard(
            child: ErrorState(
              title: s.ac('errCloud'),
              body: accountTroubleText(s, trouble),
              onRetry: _load,
            ),
          )
        else if (routes == null)
          const SkeletonCard(lines: [0.6, 0.4, 0.6, 0.4], height: 220)
        else if (routes.isEmpty)
          FittinCard(
            child: EmptyState(
              icon: Icons.route_rounded,
              title: s.ac('cloudNone'),
              body: s.ac('cloudNoneBody'),
            ),
          )
        else ...[
          RowGroup(
            children: [
              for (final route in routes)
                SettingsRow(
                  key: Key('route-${route.id}'),
                  icon: route.complete ? Icons.route_rounded : Icons.cloud_off_rounded,
                  label: routeName(s, route),
                  sub: _about(s, route, here: _here.containsKey(route.id)),
                  value: route.complete ? _far(route) : null,
                  onTap: () => _open(route),
                ),
            ],
          ),
          if (_next != null) ...[
            const SizedBox(height: Space.x4),
            Center(
              child: TextAction(
                key: const Key('routes-more'),
                label: s.ac('cloudMore'),
                onPressed: _busy ? null : () => _load(more: true),
              ),
            ),
          ],
        ],
      ],
    );
  }

  /// "Sat, 12 Dec · 32:10", or that the upload never finished.
  static String _about(Strings s, CloudRoute route, {required bool here}) {
    if (!route.complete) return s.ac('cloudBroken');
    final at = route.startedAt, seconds = route.seconds;
    return [
      if (at != null) dateText(s, at),
      if (seconds != null) clock(seconds),
      if (here) s.ac('cloudHere'),
    ].join(' · ');
  }

  static String? _far(CloudRoute route) {
    final km = route.kilometers;
    return km == null ? null : '${km.toStringAsFixed(2)} km';
  }
}

String routeName(Strings s, CloudRoute route) =>
    route.name.isEmpty ? s.ac('cloudUnnamed') : route.name;

sealed class _Chosen {
  const _Chosen();
}

class _OpenRecord extends _Chosen {
  const _OpenRecord(this.record);
  final String record;
}

class _Brought extends _Chosen {
  const _Brought(this.taken);
  final TakenRoute taken;
}

class _Delete extends _Chosen {
  const _Delete();
}

/// What can be done with a route of the account. Closing it stops one on its way here.
class _RouteSheet extends StatefulWidget {
  const _RouteSheet({required this.route, required this.record});

  final CloudRoute route;

  /// The record that has it on this device already.
  final String? record;

  @override
  State<_RouteSheet> createState() => _RouteSheetState();
}

class _RouteSheetState extends State<_RouteSheet> {
  /// How much of it is here; null when it is not on its way.
  double? _share;
  AccountTrouble? _trouble;

  Future<void> _bring() async {
    final app = context.appRead;
    setState(() {
      _share = 0;
      _trouble = null;
    });
    try {
      final taken = await app.account.oneRoute.take(
        widget.route,
        onShare: (share) {
          if (mounted) setState(() => _share = share);
        },
        stopped: () => !mounted,
      );
      if (taken == null) return;
      // Closed at the last moment: it is here all the same.
      mounted ? Navigator.of(context).pop(_Brought(taken)) : app.bodyChanged();
    } on AccountFailed catch (error) {
      if (!mounted) return;
      setState(() {
        _share = null;
        _trouble = error.what;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final record = widget.record, trouble = _trouble, share = _share;
    final complete = widget.route.complete;
    final body = switch (trouble) {
      _ when !complete => s.ac('cloudBrokenBody'),
      _ when record != null => s.ac('cloudHereBody'),
      null => s.ac('cloudBringBody'),
      final trouble => '${s.ac('errBring')}${s.zh ? '。' : '. '}${accountTroubleText(s, trouble)}',
    };
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            share == null ? body : s.ac('cloudBringing'),
            style: context.type.body.copyWith(color: context.tokens.fgDim),
          ),
          if (share != null) ...[
            const SizedBox(height: Space.x3),
            ProgressStrip(value: share, semanticsLabel: s.ac('cloudBringing')),
          ],
          const SizedBox(height: Space.x5),
          if (share != null)
            SecondaryButton(
              key: const Key('route-bring-stop'),
              label: s.t('cancel'),
              onPressed: () => Navigator.of(context).pop(),
            )
          else ...[
            if (record != null)
              PrimaryButton(
                key: const Key('route-open'),
                label: s.ac('cloudOpen'),
                onPressed: () => Navigator.of(context).pop(_OpenRecord(record)),
              )
            else if (complete)
              PrimaryButton(
                key: const Key('route-bring'),
                label: s.ac(trouble == null ? 'cloudBring' : 'retry'),
                onPressed: _bring,
              ),
            if (complete) const SizedBox(height: Space.x3),
            SecondaryButton(
              key: const Key('route-delete'),
              label: s.ac('cloudDelete'),
              danger: true,
              onPressed: () => Navigator.of(context).pop(const _Delete()),
            ),
          ],
        ],
      ),
    );
  }
}
