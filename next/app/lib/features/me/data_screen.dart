/// The lifter's data (1.6 "Data & privacy"): how much there is, a file of all of it, where
/// it is, and deleting it.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/account_strings.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../cardio/routes_screen.dart';
import '../video/video_sheet.dart';
import 'import_sheet.dart';
import 'me_strings.dart';
import 'me_widgets.dart';
import '../../widgets/table_words.dart';
import 'tables_screen.dart';

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  DataView? _data;
  Failure? _failure;

  /// The file that is being made.
  ExportFormat? _making;

  /// A file is being read in.
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.appRead;
    final read = await readFor(app, app.core.data);
    if (read == null || !mounted) return;
    setState(() {
      _failure = read.$2;
      _data = read.$1 ?? _data;
    });
  }

  Future<void> _export(ExportFormat format) async {
    if (_making != null) return;
    setState(() => _making = format);
    final app = context.appRead;
    final file = await app.attempt(
      () => app.core.export(format),
      retry: again(() => _export(format)),
    );
    if (file != null) {
      try {
        final kept = await app.device.shareFile(
          file.name,
          utf8.encode(file.text),
          type: format is ExportFormatCsv ? 'text/csv;charset=utf-8' : 'application/json',
        );
        if (kept) app.say(app.s.ms(app.device.isWeb ? 'downloaded' : 'exported'));
      } on Object {
        app.say(app.s.ms('errFile'));
      }
    }
    if (mounted) setState(() => _making = null);
  }

  Future<void> _import() => importFile(
    context,
    busy: (busy) {
      if (mounted) setState(() => _reading = busy);
    },
  );

  Future<void> _delete() async {
    final app = context.appRead;
    final s = app.s;
    final sure = await showFittinSheet<bool>(
      context,
      title: s.ms('deleteAllQ'),
      builder: (_) =>
          _DeleteSheet(data: _data, web: app.device.isWeb, email: app.account.user?.email),
    );
    if (!(sure ?? false) || !mounted) return;
    // Asked again, in another place: two taps in one spot are not two answers.
    final really = await showFittinDialog<bool>(
      context,
      title: s.ms('deleteReallyQ'),
      body: s.ms('deleteReallyBody'),
      actions: [
        DialogAction(s.ms('keepAll'), false, primary: true),
        DialogAction(s.ms('deleteAll'), true, destructive: true),
      ],
    );
    if (!(really ?? false)) return;
    // Otherwise the account would bring it all back.
    if (app.account.user != null) await app.account.signOut();
    final home = await app.attempt(app.core.deleteEverything);
    if (home == null) return;
    try {
      await app.erased();
    } on Object {
      app.say(app.s.ms('errPhotos'));
    }
    await app.reloadAll(home);
    app.say(app.s.ms('allDeleted'));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.s;
    final data = _data;
    final failure = _failure;
    final email = app.account.user?.email;
    return PageScaffold(
      layout: PageLayout.detail,
      children: [
        ScreenHeader(back: true, eyebrow: s.ms('yourData'), title: s.ms('dataPrivacy')),
        if (failure != null)
          PageFailure(title: s.ms('errData'), failure: failure, onRetry: _load)
        else if (data == null)
          const SkeletonCard(lines: [0.8, 0.5], height: 104)
        else
          _Amount(data: data),
        SectionLabel(s.ms('takeIt')),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('export-csv'),
              icon: Icons.table_chart_outlined,
              label: s.ms('exportCsv'),
              sub: s.ms('exportCsvSub'),
              trailing: _mark(const ExportFormatCsv()),
              onTap: data == null || data.workouts == 0
                  ? null
                  : () => _export(const ExportFormatCsv()),
            ),
            SettingsRow(
              key: const Key('export-json'),
              icon: Icons.data_object_rounded,
              label: s.ms('exportJson'),
              sub: s.ms('exportJsonSub'),
              trailing: _mark(const ExportFormatJson()),
              onTap: () => _export(const ExportFormatJson()),
            ),
            SettingsRow(
              key: const Key('import'),
              icon: Icons.drive_folder_upload_rounded,
              label: s.ms('import'),
              sub: s.ms('importSub'),
              trailing: _reading ? const _Turning() : null,
              onTap: _reading ? null : _import,
            ),
            SettingsRow(
              key: const Key('import-tables'),
              icon: Icons.playlist_add_rounded,
              label: TableWords(s).title,
              sub: TableWords(s).rowSub,
              onTap: () async {
                final added = await openPage<bool>(context, const TablesScreen());
                if (added ?? false) await _load();
              },
            ),
          ],
        ),
        SectionLabel(s.ms('whereItIs')),
        FittinCard(
          child: Column(
            children: [
              for (final (i, (icon, title, body)) in [
                if (email != null)
                  (Icons.cloud_outlined, s.ac('pAccount'), s.ac('pAccountBody', {'email': email}))
                else
                  (
                    app.device.isWeb ? Icons.web_rounded : Icons.phone_android_rounded,
                    s.ms(app.device.isWeb ? 'pBrowser' : 'pDevice'),
                    s.ms(app.device.isWeb ? 'pBrowserBody' : 'pDeviceBody'),
                  ),
                (Icons.visibility_off_outlined, s.ms('pNobody'), s.ms('pNobodyBody')),
                (
                  Icons.public_off_rounded,
                  email != null ? s.ac('pOnlineToo') : s.ms('pOnline'),
                  s.ms('pOnlineBody'),
                ),
              ].indexed) ...[
                if (i > 0) const SizedBox(height: Space.x5),
                _Point(icon: icon, title: title, body: body),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.cardGap),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('data-routes'),
              icon: Icons.route_outlined,
              label: s.ms('routes'),
              sub: s.ms('routesSub'),
              onTap: () => openPage<void>(context, const RoutesScreen()),
            ),
            const VideosRow(),
          ],
        ),
        const SizedBox(height: Space.section),
        RowGroup(
          children: [
            SettingsRow(
              key: const Key('delete-all'),
              icon: Icons.delete_forever_outlined,
              label: s.ms('deleteAll'),
              sub: s.ms(app.device.isWeb ? 'deleteAllSubWeb' : 'deleteAllSub'),
              danger: true,
              chevron: false,
              onTap: _delete,
            ),
          ],
        ),
      ],
    );
  }

  Widget _mark(ExportFormat format) {
    final t = context.tokens;
    if (_making == format) return const _Turning();
    return Icon(
      context.app.device.isWeb ? Icons.download_rounded : Icons.ios_share_rounded,
      size: 20,
      color: t.fgMuted,
    );
  }
}

class _Turning extends StatelessWidget {
  const _Turning();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2, color: context.tokens.accent),
  );
}

/// Workouts, sets, and since when.
class _Amount extends StatelessWidget {
  const _Amount({required this.data});

  final DataView data;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final first = data.firstAt;
    if (first == null) {
      return FittinCard(
        highlight: true,
        child: Text(s.ms('noDataYet'), style: type.body.copyWith(color: t.fgDim)),
      );
    }
    final since = at(first);
    Widget cell(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(label),
          const SizedBox(height: Space.x2),
          BigNum(value),
        ],
      ),
    );
    return FittinCard(
      highlight: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cell(s.ms('workoutsWord'), '${data.workouts}'),
          cell(s.ms('setsWord'), '${data.sets}'),
          cell(s.ms('sinceWord'), shortDateText(s, since)),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: t.fgDim),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: type.body.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 3),
              Text(
                body,
                style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What will be gone, in numbers.
class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet({required this.data, required this.web, this.email});

  final DataView? data;
  final bool web;

  /// Of the account, which keeps what it has.
  final String? email;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final data = this.data;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data == null || data.workouts == 0
                ? s.ms('deleteAllNone')
                : s.mn('deleteAllBody', data.workouts, {'sets': data.sets}),
            style: type.body.copyWith(color: t.fg),
          ),
          const SizedBox(height: Space.x2),
          Text(
            [
              s.ms(web ? 'deleteAllHintWeb' : 'deleteAllHint'),
              if (email != null) s.ac('deleteHere', {'email': email}),
            ].join(s.zh ? '' : ' '),
            style: type.body.copyWith(color: t.fgDim),
          ),
          const SizedBox(height: Space.x6),
          SecondaryButton(
            key: const Key('delete-all-yes'),
            label: s.ms('deleteAll'),
            danger: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: Space.x3),
          SecondaryButton(label: s.t('cancel'), onPressed: () => Navigator.of(context).pop(false)),
        ],
      ),
    );
  }
}
