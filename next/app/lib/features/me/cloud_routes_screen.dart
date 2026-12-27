/// The cardio routes in the account (1.6 "Local activity routes", the uploaded ones). They
/// were uploaded one by one, on purpose, so they can also be deleted one by one.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/account.dart';
import '../../app/account_strings.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../design/design.dart';
import 'sign_in_form.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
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
    final yes = await showFittinSheet<bool>(
      context,
      eyebrow: s.ac('cloudEyebrow'),
      title: routeName(s, route),
      builder: (sheet) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.ac(route.complete ? 'cloudDeleteBody' : 'cloudBrokenBody'),
              style: sheet.type.body.copyWith(color: sheet.tokens.fgDim),
            ),
            const SizedBox(height: Space.x5),
            SecondaryButton(
              key: const Key('route-delete'),
              label: s.ac('cloudDelete'),
              danger: true,
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
          ],
        ),
      ),
    );
    if (!(yes ?? false)) return;
    final trouble = await app.account.deleteRoute(route);
    app.say(trouble == null ? s.ac('cloudDeleted') : accountTroubleText(s, trouble));
    if (trouble == null && mounted) {
      setState(() => _routes = [...?_routes?.where((other) => other.id != route.id)]);
    }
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
                  sub: _about(s, route),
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
  static String _about(Strings s, CloudRoute route) {
    if (!route.complete) return s.ac('cloudBroken');
    final at = route.startedAt, seconds = route.seconds;
    return [if (at != null) dateText(s, at), if (seconds != null) clock(seconds)].join(' · ');
  }

  static String? _far(CloudRoute route) {
    final km = route.kilometers;
    return km == null ? null : '${km.toStringAsFixed(2)} km';
  }
}

String routeName(Strings s, CloudRoute route) =>
    route.name.isEmpty ? s.ac('cloudUnnamed') : route.name;
