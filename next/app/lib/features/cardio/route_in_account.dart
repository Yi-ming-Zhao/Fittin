/// Under a route on its record, for who is signed in: whether the route is in their account,
/// and the one way it gets there.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/account.dart';
import '../../app/account_routes.dart';
import '../../app/account_strings.dart';
import '../../app/state.dart';
import '../../design/design.dart';

class RouteInAccount extends StatefulWidget {
  const RouteInAccount({super.key, required this.record});

  final String record;

  @override
  State<RouteInAccount> createState() => _RouteInAccountState();
}

class _RouteInAccountState extends State<RouteInAccount> {
  late final AccountController _account = context.appRead.account;
  AccountRoutes get _routes => _account.oneRoute;

  /// Whom was asked for: another one who signs in while the page is open is asked again.
  String? _asked;

  @override
  void initState() {
    super.initState();
    _account.addListener(_look);
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  @override
  void dispose() {
    _account.removeListener(_look);
    super.dispose();
  }

  void _look() {
    final user = _account.server == null ? null : _account.user?.id;
    if (user == _asked || !mounted) return;
    setState(() => _asked = user);
    if (user != null) _routes.look(widget.record);
  }

  Future<void> _remove() async {
    final app = context.appRead;
    final s = app.s;
    final sure = await showFittinDialog<bool>(
      context,
      title: s.ac('routeRemoveAsk'),
      body: s.ac('cloudDeleteBody'),
      actions: [
        DialogAction(s.t('cancel'), false),
        DialogAction(s.ac('routeRemove'), true, destructive: true),
      ],
    );
    if (sure != true) return;
    await _routes.remove(widget.record);
    if (_routes.of(widget.record) case RouteState(step: RouteStep.away, trouble: null)) {
      app.say(s.ac('cloudDeleted'));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _routes,
    builder: (context, _) {
      if (_asked == null) return const SizedBox.shrink();
      final state = _routes.of(widget.record) ?? const RouteState(RouteStep.looking);
      return Padding(
        padding: const EdgeInsets.only(top: Space.cardGap),
        child: RowGroup(children: _rows(context.s, state)),
      );
    },
  );

  List<Widget> _rows(Strings s, RouteState state) {
    final trouble = state.trouble;
    final record = widget.record;
    String why(AccountTrouble trouble) =>
        [accountTroubleText(s, trouble), if (state.half) s.ac('routeHalf')].join(s.zh ? '' : ' ');
    SettingsRow again(VoidCallback onTap) => SettingsRow(
      key: const Key('route-again'),
      icon: Icons.refresh_rounded,
      label: s.ac('retry'),
      chevron: false,
      onTap: onTap,
    );
    SettingsRow busy(String label) =>
        SettingsRow(icon: Icons.cloud_queue_rounded, label: s.ac(label));
    return switch (state.step) {
      RouteStep.looking when trouble == null => [busy('routeLooking')],
      RouteStep.looking => [
        SettingsRow(icon: Icons.cloud_off_rounded, label: s.ac('routeUnknown'), sub: why(trouble!)),
        again(() => _routes.look(record)),
      ],
      RouteStep.away when trouble != null => [
        SettingsRow(icon: Icons.cloud_off_rounded, label: s.ac('routeNotSent'), sub: why(trouble)),
        if (trouble != AccountTrouble.routeTooLong) again(() => _routes.keep(record)),
      ],
      RouteStep.away => [
        SettingsRow(
          key: const Key('route-keep'),
          icon: Icons.cloud_upload_outlined,
          label: s.ac('routeKeep'),
          sub: s.ac('routeKeepSub'),
          chevron: false,
          onTap: () => _routes.keep(record),
        ),
      ],
      RouteStep.sending => [_Sending(share: state.share, onStop: () => _routes.stop(record))],
      RouteStep.finishing => [const _Sending(share: 1)],
      RouteStep.stopping => [busy('routeStopping')],
      RouteStep.removing => [busy('routeRemoving')],
      RouteStep.there => [
        SettingsRow(
          key: const Key('route-there'),
          icon: Icons.cloud_done_outlined,
          label: s.ac('inAccount'),
          sub: trouble == null
              ? s.ac('routeThereSub')
              : '${s.ac('routeNotRemoved')}${s.zh ? '' : ' '}${why(trouble)}',
        ),
        SettingsRow(
          key: const Key('route-remove'),
          icon: Icons.delete_outline_rounded,
          label: s.ac('routeRemove'),
          danger: true,
          chevron: false,
          onTap: _remove,
        ),
      ],
    };
  }
}

class _Sending extends StatelessWidget {
  const _Sending({required this.share, this.onStop});

  final double share;

  /// Null when it is too late for that.
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x2, Space.x2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.ac('routeSending'),
                  style: context.type.body.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: Space.x2),
                ProgressStrip(value: share, semanticsLabel: s.ac('routeSending')),
              ],
            ),
          ),
          const SizedBox(width: Space.x2),
          TextAction(key: const Key('route-stop'), label: s.t('cancel'), onPressed: onStop),
        ],
      ),
    );
  }
}
