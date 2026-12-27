/// Importing a file: choose it, look at what is in it, take what is wanted. Nothing is saved
/// before the button is pressed.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/cardio_format.dart';
import '../../app/format.dart';
import '../../app/ids.dart';
import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'cardio_api.dart';
import 'cardio_strings.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

const _fields = <ImportField>[
  ImportFieldStart(),
  ImportFieldDuration(),
  ImportFieldDistance(),
  ImportFieldActivity(),
  ImportFieldPace(),
  ImportFieldSpeed(),
  ImportFieldHeartRate(),
  ImportFieldMaxHeartRate(),
  ImportFieldCadence(),
  ImportFieldAscent(),
  ImportFieldCalories(),
  ImportFieldIncline(),
];

class _ImportScreenState extends State<ImportScreen> {
  ImportView? _file;
  ImportProblem? _problem;
  bool _reading = false;
  bool _saving = false;

  /// The ids that will be saved: at first everything that is new.
  Set<String> _chosen = {};

  Future<void> _choose() async {
    final app = context.appRead;
    final picked = await app.phone.files.pick(const ['gpx', 'tcx', 'fit', 'csv']);
    if (picked == null || !mounted) return;
    setState(() {
      _reading = true;
      _problem = null;
      _file = null;
    });
    final answer = await app.attempt(() => app.core.importFile(newId(), picked.name, picked.bytes));
    if (mounted) _show(answer);
  }

  void _show(Response? answer) => setState(() {
    _reading = false;
    switch (answer) {
      case ResponseImport(:final value):
        _file = value;
        _chosen = {
          for (final card in value.activities)
            if (card.state is ImportStateNew) card.record.id,
        };
      case ResponseImportProblem(:final value):
        _problem = value;
      default:
    }
  });

  Future<void> _setColumns(ImportColumns columns) async {
    final app = context.appRead;
    final answer = await app.attempt(() => app.core.importColumns(_file!.file, columns));
    if (mounted && answer != null) _show(answer);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final app = context.appRead;
    final count = await app.attempt(
      () => app.core.importRecords(_file!.file, _chosen.toList()),
      retry: again(_save),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (count == null) return;
    Navigator.of(context).pop();
    app
      ..bodyChanged()
      ..say(CardioStrings(app.s).imported(count));
  }

  Future<void> _pickColumn(ImportField field, int? now) async {
    final w = CardioStrings(context.appRead.s);
    final table = _file!.table!;
    final chosen = await showFittinSheet<int>(
      context,
      eyebrow: w.columns,
      title: w.field(field),
      builder: (sheet) => SingleChildScrollView(
        child: RowGroup(
          children: [
            SettingsRow(
              label: w.none,
              trailing: now == null ? const _Check() : const SizedBox.shrink(),
              onTap: () => Navigator.of(sheet).pop(-1),
            ),
            for (final (i, heading) in table.headings.indexed)
              SettingsRow(
                key: Key('column-$i'),
                label: heading.isEmpty ? '${i + 1}' : heading,
                sub: table.lines.firstOrNull?.elementAtOrNull(i),
                trailing: now == i ? const _Check() : const SizedBox.shrink(),
                onTap: () => Navigator.of(sheet).pop(i),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final columns = table.columns;
    await _setColumns(
      ImportColumns(
        seconds: columns.seconds,
        columns: [
          for (final one in columns.columns)
            // A column says one thing, and a thing is said by one column.
            if (one.field.runtimeType != field.runtimeType && one.column != chosen) one,
          if (chosen >= 0) ImportColumn(field: field, column: chosen),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final file = _file;
    final table = file?.table;
    return PageScaffold(
      layout: PageLayout.detail,
      bottomBar: file == null || file.activities.isEmpty
          ? null
          : PageBottom(
              child: PrimaryButton(
                key: const Key('import-save'),
                label: w.importN(_chosen.length),
                icon: Icons.file_download_outlined,
                loading: _saving,
                onPressed: _chosen.isEmpty || _saving ? null : _save,
              ),
            ),
      children: [
        ScreenHeader(
          eyebrow: w.cardio,
          title: w.importTitle,
          subtitle: file?.name,
          back: true,
          trailing: [
            if (file != null)
              GlassIconButton(
                key: const Key('import-other'),
                icon: Icons.folder_open_rounded,
                tooltip: w.chooseOther,
                onPressed: _choose,
              ),
          ],
        ),
        if (_reading)
          FittinCard(
            child: Column(
              children: [
                const SizedBox(height: Space.x5),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(height: Space.x4),
                Text(w.reading, style: context.type.body),
                const SizedBox(height: Space.x5),
              ],
            ),
          )
        else if (_problem case final problem?)
          FittinCard(
            child: ErrorState(
              icon: Icons.description_outlined,
              title: w.importFailed,
              body: w.importProblem(problem),
              onRetry: _choose,
            ),
          )
        else if (file == null)
          FittinCard(
            highlight: true,
            glow: true,
            child: EmptyState(
              icon: Icons.file_download_outlined,
              title: w.importIntro,
              body: w.importBody,
              action: w.choose,
              onAction: _choose,
              primary: true,
            ),
          )
        else ...[
          if (file.activities.isNotEmpty) ...[
            SectionLabel(w.found(file.activities.length), top: 0),
            RowGroup(
              children: [
                for (final card in file.activities)
                  _FoundRow(
                    key: Key('found-${card.record.id}'),
                    card: card,
                    chosen: _chosen.contains(card.record.id),
                    onChanged: card.state is ImportStateImported
                        ? null
                        : (on) => setState(
                            () => on ? _chosen.add(card.record.id) : _chosen.remove(card.record.id),
                          ),
                  ),
              ],
            ),
          ] else
            Text(w.noColumns, style: context.type.body.copyWith(color: context.tokens.fgDim)),
          if (file.notes.isNotEmpty) ...[
            const SizedBox(height: Space.x4),
            _Notes(notes: file.notes),
          ],
          if (table != null) ...[
            SectionLabel(w.columns),
            RowGroup(
              children: [
                for (final field in _fields)
                  () {
                    final column = table.columns.columns
                        .where((one) => one.field.runtimeType == field.runtimeType)
                        .firstOrNull
                        ?.column;
                    return SettingsRow(
                      key: Key('field-${field.runtimeType}'),
                      label: w.field(field),
                      value: column == null ? w.none : table.headings[column],
                      onTap: () => _pickColumn(field, column),
                    );
                  }(),
              ],
            ),
            const SizedBox(height: Space.x5),
            Text(w.unitOfTime, style: context.type.label.copyWith(color: context.tokens.fgMuted)),
            const SizedBox(height: Space.x1),
            FittinSegmented<bool>(
              key: const Key('import-seconds'),
              value: table.columns.seconds,
              options: [(false, w.minutes), (true, w.secondsWord)],
              onChanged: (seconds) =>
                  _setColumns(ImportColumns(columns: table.columns.columns, seconds: seconds)),
            ),
          ],
        ],
      ],
    );
  }
}

class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.check_rounded, size: 22, color: context.tokens.accent);
}

/// An activity of the file with its box.
class _FoundRow extends StatelessWidget {
  const _FoundRow({super.key, required this.card, required this.chosen, required this.onChanged});

  final ImportCard card;
  final bool chosen;

  /// Null when it cannot be taken.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = CardioStrings(s);
    final t = context.tokens;
    final type = context.type;
    final record = card.record;
    final isNew = card.state is ImportStateNew;
    final facts = [
      if (record.km != null) kmText(record.km!),
      secondsText(record.seconds),
    ].join(' · ');
    return MergeSemantics(
      child: Semantics(
        checked: chosen,
        enabled: onChanged != null,
        child: Pressable(
          onTap: onChanged == null ? null : () => onChanged!(!chosen),
          haptic: Haptic.selection,
          pressedScale: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
            child: Row(
              children: [
                Icon(
                  chosen ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  size: 24,
                  color: chosen ? t.accent : t.fgFaint,
                ),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.heading.copyWith(color: onChanged == null ? t.fgMuted : null),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dateText(s, record.at)} · ${timeText(record.at)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.label.copyWith(color: t.fgMuted),
                      ),
                      Text(
                        facts,
                        style: type.label.copyWith(color: t.fgDim, fontFeatures: tabular),
                      ),
                      if (!isNew) ...[
                        const SizedBox(height: 2),
                        Text(w.state(card.state), style: type.label.copyWith(color: t.warning)),
                      ],
                    ],
                  ),
                ),
                if (card.route) Icon(Icons.route_outlined, size: 18, color: t.fgMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What was left out, at most four lines of it.
class _Notes extends StatelessWidget {
  const _Notes({required this.notes});

  final List<FileNote> notes;

  @override
  Widget build(BuildContext context) {
    final w = CardioStrings(context.s);
    final t = context.tokens;
    final style = context.type.label.copyWith(color: t.fgDim);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 18, color: t.warning),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final note in notes.take(4)) Text(w.importNote(note), style: style),
              if (notes.length > 4) Text(w.moreNotes(notes.length - 4), style: style),
            ],
          ),
        ),
      ],
    );
  }
}
