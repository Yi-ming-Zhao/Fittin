/// A file with everything, read back in: what is in it, what of that is new, and the choice
/// between adding it and putting it in the place of what is here.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/account_strings.dart';
import '../../app/format.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'backups_screen.dart';
import '../../widgets/table_parts.dart';
import 'me_strings.dart';

/// Asks for a file and goes through with it. [busy] is told while the file is read.
Future<void> importFile(BuildContext context, {void Function(bool busy)? busy}) async {
  final app = context.appRead;
  final String? text;
  try {
    text = await app.device.pickTextFile();
  } on Object {
    app.say(app.s.ms('errRead'));
    return;
  }
  if (text == null || !context.mounted) return;
  busy?.call(true);
  final FileContents? contents;
  try {
    contents = await app.attempt(() => app.core.fileContents(text!));
  } on FileRefused catch (refused) {
    if (context.mounted) await _refused(context, refused.problem);
    return;
  } finally {
    busy?.call(false);
  }
  if (contents == null || !context.mounted) return;
  final how = await showFittinSheet<TakeHow>(
    context,
    eyebrow: app.s.ms('fileFrom'),
    title: recentText(app.s, contents.exportedAt),
    builder: (_) => ImportSheet(contents: contents!),
  );
  if (how != null) await _take(app, text, how, contents);
}

Future<void> _refused(BuildContext context, FileProblem problem) {
  final s = context.appRead.s;
  return showFittinDialog<void>(
    context,
    title: s.ms('refusedTitle'),
    body: s.ms(switch (problem) {
      FileProblemNotOurs() => 'refusedNotOurs',
      FileProblemNewer() => 'refusedNewer',
      _ => 'refusedDamaged',
    }),
    actions: [DialogAction(s.ms('fine'), null, primary: true)],
  );
}

Future<void> _take(AppState app, String text, TakeHow how, FileContents contents) async {
  final home = await app.attempt(
    () => app.core.takeFile(text, how),
    retry: () => _take(app, text, how, contents),
  );
  if (home == null) return;
  // What was here is a backup now, except in a browser.
  final backups = app.device.isWeb || contents.nothingHere
      ? null
      : await app.attempt(app.core.backups);
  await app.reloadAll(home);
  final back = backups?.where((backup) => backup.why is BackupWhyBeforeRestore).firstOrNull;
  final s = app.s;
  final added = contents.workouts.added;
  app.say(
    how is TakeHowReplace
        ? s.ms(contents.nothingHere ? 'imported' : 'replaced')
        : added == 0
        ? s.ms('added0')
        : s.mn('added', added),
    action: s.t('undo'),
    onAction: back == null ? null : () => restoreBackup(app, back.name, undo: false),
    seconds: 10,
  );
}

/// Answers how the file comes in, or null when it does not.
class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key, required this.contents});

  final FileContents contents;

  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  /// The lifter wants to replace everything and is asked once more.
  bool _replacing = false;
  bool _saved = false;

  void _answer(TakeHow how) => Navigator.of(context).pop(how);

  Future<void> _saveFirst() async {
    final app = context.appRead;
    final file = await app.attempt(() => app.core.export(const ExportFormatJson()));
    if (file == null) return;
    try {
      final kept = await app.device.shareFile(
        file.name,
        utf8.encode(file.text),
        type: 'application/json',
      );
      if (kept && mounted) setState(() => _saved = true);
    } on Object {
      app.say(app.s.ms('errFile'));
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _replacing ? _sure(context) : _look(context),
      ),
    ),
  );

  List<Widget> _look(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final file = widget.contents;
    final kinds = [
      ('workoutsWord', file.workouts),
      ('plansWord', file.programs),
      ('exercisesWord', file.exercises),
      ('gymsWord', file.gyms),
      ('measurementsWord', file.measurements),
      ('cardioWord', file.cardio),
      ('palettesWord', file.palettes),
    ];
    final anyNew = kinds.any((kind) => kind.$2.added > 0);
    return [
      _Numbers(file: file),
      const SizedBox(height: Space.x4),
      for (final (word, count) in kinds)
        if (count.all > 0) _Line(label: s.ms(word), count: count, compare: !file.nothingHere),
      const SizedBox(height: Space.x5),
      if (file.nothingHere) ...[
        PrimaryButton(
          key: const Key('import-all'),
          label: s.ms('putIn'),
          onPressed: () => _answer(const TakeHowReplace()),
        ),
        const SizedBox(height: Space.x3),
        _Note(s.ms('putInNote')),
      ] else ...[
        if (anyNew) ...[
          PrimaryButton(
            key: const Key('import-add'),
            label: s.ms('addIt'),
            onPressed: () => _answer(const TakeHowAdd()),
          ),
          const SizedBox(height: Space.x3),
          _Note(s.ms('addNote')),
        ] else
          Text(
            s.ms('nothingNew'),
            textAlign: TextAlign.center,
            style: context.type.body.copyWith(color: t.fgDim),
          ),
        const SizedBox(height: Space.x5),
        SecondaryButton(
          key: const Key('import-replace'),
          label: s.ms('replaceIt'),
          onPressed: () => setState(() => _replacing = true),
        ),
      ],
      const SizedBox(height: Space.x1),
      Center(
        child: TextAction(label: s.t('cancel'), onPressed: () => Navigator.of(context).pop()),
      ),
    ];
  }

  List<Widget> _sure(BuildContext context) {
    final s = context.s;
    final type = context.type;
    final missing = widget.contents.missing;
    final web = context.app.device.isWeb;
    return [
      Text(s.ms('replaceQ'), style: type.heading),
      const SizedBox(height: Space.x2),
      Text(s.ms('replaceNote'), style: type.body),
      // What the account has is read again after this.
      if (context.app.account.user != null) ...[
        const SizedBox(height: Space.x2),
        Text(s.ac('replacedToo'), style: type.body),
      ] else if (missing > 0) ...[
        const SizedBox(height: Space.x4),
        WarningBox(s.mn('goes', missing)),
      ],
      const SizedBox(height: Space.x4),
      _Note(s.ms(web ? 'webNoWayBack' : 'restoreSafe'), centered: false),
      const SizedBox(height: Space.x5),
      if (web) ...[
        PrimaryButton(
          key: const Key('import-save-first'),
          label: s.ms(_saved ? 'savedFirst' : 'saveFirst'),
          onPressed: _saved ? null : _saveFirst,
        ),
        const SizedBox(height: Space.x3),
      ],
      SecondaryButton(
        key: const Key('import-replace-yes'),
        label: s.ms('replaceIt'),
        danger: true,
        onPressed: () => _answer(const TakeHowReplace()),
      ),
      const SizedBox(height: Space.x1),
      Center(
        child: TextAction(label: s.t('back'), onPressed: () => setState(() => _replacing = false)),
      ),
    ];
  }
}

/// Workouts and sets, large, and the months they are from.
class _Numbers extends StatelessWidget {
  const _Numbers({required this.file});

  final FileContents file;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final first = file.firstAt, last = file.lastAt;
    if (first == null || last == null) {
      return Text(s.ms('inItNone'), style: type.body.copyWith(color: t.fgDim));
    }
    String month(double ms) => monthText(s, at(ms).year, at(ms).month);
    final from = month(first), to = month(last);
    Widget cell(String label, int value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(label),
          const SizedBox(height: Space.x2),
          BigNum('$value'),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cell(s.ms('workoutsWord'), file.workouts.all),
            cell(s.ms('setsWord'), file.sets),
          ],
        ),
        const SizedBox(height: Space.x2),
        Text(
          from == to ? from : s.ms('fromTo', {'from': from, 'to': to}),
          style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

/// "Plans  3 · 1 new".
class _Line extends StatelessWidget {
  const _Line({required this.label, required this.count, required this.compare});

  final String label;
  final FileCount count;

  /// Something is here already, so what is new is said.
  final bool compare;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final fresh = count.added > 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: t.divider, width: hairline(context)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: MergeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(label, style: type.body)),
              Text('${count.all}', style: type.numInline.copyWith(color: t.fg)),
              if (compare) ...[
                const SizedBox(width: Space.x3),
                Text(
                  fresh ? s.ms('newOnes', {'n': count.added}) : s.ms('allHere'),
                  style: type.label.copyWith(
                    color: fresh ? t.accent : t.fgMuted,
                    fontWeight: fresh ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.centered = true});

  final String text;
  final bool centered;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: centered ? TextAlign.center : TextAlign.start,
    style: context.type.label.copyWith(color: context.tokens.fgDim, fontWeight: FontWeight.w400),
  );
}
