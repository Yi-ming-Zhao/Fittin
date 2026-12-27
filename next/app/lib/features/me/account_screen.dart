/// The account (1.6 "Account & sync"): signing in, and in one sentence how far this device
/// and the account are the same. Training never needs it, and the page says so.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/account.dart';
import '../../app/account_strings.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'account_sheets.dart';
import 'backups_screen.dart';
import 'cloud_routes_screen.dart';
import 'conflicts_screen.dart';
import 'data_screen.dart';
import 'me_widgets.dart';
import 'sign_in_form.dart';

/// What the row of the account says in the tab Me.
String accountRowText(Strings s, AccountController account) {
  if (account.server == null) return s.ac('rowNone');
  if (account.user == null) return s.ac('rowOut');
  if (account.trouble == AccountTrouble.signedOut) return s.ac('rowSignIn');
  final view = account.view;
  if (view != null && view.conflicts > 0) return s.acn('rowLook', view.conflicts);
  if (account.syncing) return s.ac('rowSyncing');
  final waits = view == null || view.waitingWorkouts + view.waitingChanges > 0;
  return s.ac(waits || view.syncedAt == null ? 'rowWaiting' : 'rowOk');
}

/// "1 workout and 2 changes", or null when nothing waits.
String? waitingText(Strings s, int workouts, int changes) {
  final a = workouts > 0 ? s.acn('workouts', workouts) : null;
  final b = changes > 0 ? s.acn('changes', changes) : null;
  return a == null || b == null ? a ?? b : s.ac('and', {'a': a, 'b': b});
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  void initState() {
    super.initState();
    context.appRead.account.read();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.app.account;
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        final s = context.s;
        final other = account.other;
        final signedIn = account.user != null && account.trouble != AccountTrouble.signedOut;
        return PageScaffold(
          layout: PageLayout.detail,
          children: [
            ScreenHeader(
              back: true,
              eyebrow: s.ac('yourData'),
              title: s.ac('account'),
              subtitle: account.server == null ? null : account.user?.email,
            ),
            if (account.server == null)
              ..._noServer(s)
            else if (other != null)
              _OtherCard(other: other)
            else if (signedIn)
              ..._signedIn(s, account)
            else
              ..._signedOut(s, account),
          ],
        );
      },
    );
  }

  // ---- No server in this version ----

  List<Widget> _noServer(Strings s) => [
    FittinCard(
      child: EmptyState(
        icon: Icons.cloud_off_rounded,
        title: s.ac('noneTitle'),
        body: s.ac(context.app.device.isWeb ? 'noneBodyWeb' : 'noneBody'),
      ),
    ),
    SectionLabel(s.ac('meanwhile')),
    RowGroup(
      children: [
        SettingsRow(
          key: const Key('account-to-file'),
          icon: Icons.ios_share_rounded,
          label: s.ac('toFile'),
          sub: s.ac('toFileSub'),
          onTap: () => openPage<void>(context, const DataScreen()),
        ),
        _ownServer(s),
      ],
    ),
  ];

  Widget _ownServer(Strings s) => SettingsRow(
    key: const Key('own-server'),
    icon: Icons.dns_outlined,
    label: s.ac('ownServer'),
    sub: context.app.account.ownAddress ?? s.ac('ownServerSub'),
    onTap: () => showOwnServerSheet(context),
  );

  // ---- Signed out ----

  List<Widget> _signedOut(Strings s, AccountController account) {
    final again = account.trouble == AccountTrouble.signedOut;
    final owner = account.view?.owner;
    return [
      if (again)
        _Notice(
          icon: Icons.lock_outline_rounded,
          title: s.ac('againTitle'),
          body: s.ac('againBody'),
        )
      else if (owner != null)
        _Notice(icon: Icons.person_outline_rounded, body: s.ac('outOwner', {'email': owner.email}))
      else
        Text(s.ac('outBody'), style: context.type.body.copyWith(color: context.tokens.fgDim)),
      const SizedBox(height: Space.x5),
      SignInForm(
        key: ValueKey(again),
        email: account.user?.email ?? owner?.email ?? '',
        again: again,
      ),
      const SizedBox(height: Space.section),
      RowGroup(children: [_ownServer(s)]),
    ];
  }

  // ---- Signed in ----

  List<Widget> _signedIn(Strings s, AccountController account) {
    final view = account.view;
    if (view == null) {
      return const [
        SkeletonCard(lines: [0.7, 0.5, 0.9], height: 200),
      ];
    }
    return [
      _StatusCard(account: account, view: view),
      if (view.conflicts > 0) ...[
        const SizedBox(height: Space.cardGap),
        FittinCard(
          key: const Key('conflicts'),
          onTap: () => openPage<void>(context, const ConflictsScreen()),
          child: Row(
            children: [
              Icon(Icons.call_split_rounded, size: 24, color: context.tokens.warning),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.acn('look', view.conflicts), style: context.type.heading),
                    const SizedBox(height: 3),
                    Text(s.ac('lookSub'), style: _quiet(context)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 22, color: context.tokens.fgFaint),
            ],
          ),
        ),
      ],
      if (view.devices.isNotEmpty) ...[
        SectionLabel(s.ac('devices'), trailing: '${view.devices.length}'),
        RowGroup(children: [for (final device in view.devices) _device(s, device)]),
      ],
      SectionLabel(s.ac('inAccount')),
      RowGroup(
        children: [
          SettingsRow(
            key: const Key('cloud-routes'),
            icon: Icons.route_rounded,
            label: s.ac('routes'),
            sub: s.ac('routesSub'),
            onTap: () => openPage<void>(context, const CloudRoutesScreen()),
          ),
        ],
      ),
      const SizedBox(height: Space.section),
      RowGroup(
        children: [
          SettingsRow(
            key: const Key('sign-out'),
            icon: Icons.logout_rounded,
            label: s.ac('signOut'),
            sub: s.ac('signOutSub'),
            chevron: false,
            onTap: _signOut,
          ),
          SettingsRow(
            key: const Key('delete-account'),
            icon: Icons.delete_forever_outlined,
            label: s.ac('deleteAccount'),
            sub: s.ac('deleteAccountSub'),
            danger: true,
            chevron: false,
            onTap: () => showDeleteAccountSheet(context),
          ),
        ],
      ),
    ];
  }

  Widget _device(Strings s, AccountDevice device) => SettingsRow(
    key: Key('device-${device.id}'),
    icon: device.name == s.ac('deviceComputer')
        ? Icons.computer_rounded
        : device.name == s.ac('deviceBrowser')
        ? Icons.web_rounded
        : Icons.phone_android_rounded,
    label: device.name,
    sub: device.thisDevice
        ? s.ac('thisDevice')
        : s.ac('syncedAt', {'time': recentText(s, device.syncedAt, inside: true)}),
    onTap: device.thisDevice ? null : () => showDeviceSheet(context, device),
  );

  Future<void> _signOut() async {
    final app = context.appRead;
    await app.account.signOut();
    app.say(app.s.ac('signedOutNow'));
  }
}

TextStyle _quiet(BuildContext context) =>
    context.type.label.copyWith(color: context.tokens.fgDim, fontWeight: FontWeight.w400);

/// One thing to know before the form.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, this.title, required this.body});

  final IconData icon;
  final String? title;
  final String body;

  @override
  Widget build(BuildContext context) => FittinCard(
    highlight: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: context.tokens.fgDim),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(title!, style: context.type.heading),
                const SizedBox(height: 3),
              ],
              Text(body, style: _quiet(context)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// How it is, in one sentence, and the one thing to do about it.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.account, required this.view});

  final AccountController account;
  final AccountView view;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final waits = waitingText(s, view.waitingWorkouts, view.waitingChanges);
    final toSend = waits == null ? null : s.ac('waiting', {'what': waits});
    final (icon, color, title, body) = switch (account.trouble) {
      _ when account.syncing => (Icons.sync_rounded, t.accent, 'syncingTitle', s.ac('syncingBody')),
      AccountTrouble.offline => (
        Icons.cloud_off_rounded,
        t.fgDim,
        'offlineTitle',
        s.ac('offlineBody'),
      ),
      AccountTrouble.noBackup => (
        Icons.save_outlined,
        t.warning,
        'noBackupTitle',
        s.ac('noBackupBody'),
      ),
      null when view.needsUpdate => (
        Icons.system_update_rounded,
        t.warning,
        'updateTitle',
        s.ac('updateBody'),
      ),
      null when waits != null => (Icons.cloud_upload_outlined, t.accent, 'waitingTitle', null),
      null when view.syncedAt != null => (Icons.cloud_done_outlined, t.success, 'okTitle', null),
      null => (Icons.cloud_queue_rounded, t.fgDim, 'neverSynced', null),
      _ => (Icons.cloud_off_rounded, t.warning, 'serverTitle', s.ac('serverBody')),
    };
    final last = view.syncedAt;
    final line = [
      ?toSend,
      if (last != null) s.ac('syncedAt', {'time': recentText(s, last, inside: true)}),
    ].join(' · ');
    final trouble = account.trouble != null && !account.syncing;
    return FittinCard(
      glow: true,
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: t.surface,
                  border: Border.all(color: t.cardHairline, width: hairline(context)),
                ),
                child: Icon(icon, size: 24, color: color),
              ),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.ac(title), key: const Key('account-state'), style: type.title),
                      if (body != null) ...[
                        const SizedBox(height: Space.x2),
                        Text(body, style: _quiet(context)),
                      ],
                      if (line.isNotEmpty) ...[
                        const SizedBox(height: Space.x2),
                        Text(
                          line,
                          style: type.label.copyWith(
                            color: t.fgMuted,
                            fontFeatures: type.numInline.fontFeatures,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          for (final (count, key) in [(view.refused, 'refused'), (view.unread, 'unread')])
            if (count > 0) ...[
              const SizedBox(height: Space.x4),
              const RowLine(),
              const SizedBox(height: Space.x4),
              Text(s.acn(key, count), style: _quiet(context)),
            ],
          const SizedBox(height: Space.x5),
          PrimaryButton(
            key: const Key('sync-now'),
            label: s.ac(trouble ? 'retry' : 'syncNow'),
            loading: account.syncing,
            onPressed: account.syncing ? null : account.sync,
          ),
        ],
      ),
    );
  }
}

/// Somebody else's training is on this device: nothing happens before the lifter says so.
class _OtherCard extends StatelessWidget {
  const _OtherCard({required this.other});

  final OtherAccount other;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final account = context.app.account;
    return FittinCard(
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.people_outline_rounded, size: 32, color: t.fgDim),
          const SizedBox(height: Space.x4),
          Text(s.ac('otherTitle'), style: context.type.title),
          const SizedBox(height: Space.x3),
          Text(
            s.ac('otherBody', {'email': other.email}),
            style: context.type.body.copyWith(color: t.fgDim),
          ),
          if (other.waitingWorkouts + other.waitingChanges > 0) ...[
            const SizedBox(height: Space.x3),
            Text(s.ac('otherWaiting'), style: context.type.body.copyWith(color: t.fgDim)),
          ],
          const SizedBox(height: Space.x6),
          PrimaryButton(
            key: const Key('switch-account'),
            label: s.ac('otherUse'),
            onPressed: account.switchHere,
          ),
          const SizedBox(height: Space.x1),
          Center(
            child: TextAction(
              key: const Key('sign-out'),
              label: s.ac('signOut'),
              onPressed: account.signOut,
            ),
          ),
        ],
      ),
    );
  }
}
