/// A plan someone sent: paste its code, look through it, keep it. A scanned code comes
/// here too.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ids.dart';
import '../../app/state.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import 'plan_detail_screen.dart';
import 'plan_words.dart';
import 'plans_api.dart';
import 'plans_strings.dart';
import 'plans_widgets.dart';

class PlanImportScreen extends StatefulWidget {
  const PlanImportScreen({super.key, this.code = ''});

  /// What was scanned.
  final String code;

  @override
  State<PlanImportScreen> createState() => _PlanImportScreenState();
}

class _PlanImportScreenState extends State<PlanImportScreen> {
  late final _text = TextEditingController(text: widget.code);
  CodePreview? _preview;
  CodeProblem? _problem;
  int _asked = 0;
  bool _saving = false;

  /// Made once: saving again after a failure saves one plan.
  final _newId = 'user-program:${newId()}';

  @override
  void initState() {
    super.initState();
    if (widget.code.isNotEmpty) _read();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final app = context.appRead;
    final asked = ++_asked;
    final code = _text.text.trim();
    if (code.isEmpty) {
      return setState(() {
        _preview = null;
        _problem = null;
      });
    }
    final read = await app.attempt(() => app.core.readCode(code));
    if (read == null || !mounted || asked != _asked) return;
    setState(() {
      _preview = read.$1;
      _problem = read.$2;
    });
  }

  Future<void> _paste() async {
    final app = context.appRead;
    final ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } on Object {
      // A browser may refuse; the field still takes it.
      return app.say(app.s.ps('pasteRefused'));
    }
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) return app.say(app.s.ps('pasteEmpty'));
    _text.text = text;
    await _read();
  }

  Future<void> _keep() async {
    if (_saving) return;
    final app = context.appRead;
    setState(() => _saving = true);
    final saved = await app.attempt(
      () => app.core.importCode(_text.text.trim(), newId: _newId),
      retry: again(_keep),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved == null) return;
    final navigator = Navigator.of(context);
    await app.refreshHome();
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => PlanDetailScreen(id: saved.id)),
    );
    if (saved.copied) app.say(app.s.ps('imported', {'name': saved.name}));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final preview = _preview;
    final problem = _problem;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    final builtin = preview?.program.program.builtin ?? false;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: PageScaffold(
        layout: PageLayout.detail,
        bottomBar: preview == null
            ? null
            : Padding(
                padding: EdgeInsets.fromLTRB(side, Space.x2, side, Space.x4),
                child: PrimaryButton(
                  key: const Key('import-keep'),
                  label: s.ps(builtin ? 'openPlan' : 'keepPlan'),
                  loading: _saving,
                  onPressed: _keep,
                ),
              ),
        children: [
          ScreenHeader(
            back: true,
            eyebrow: s.ps('libTitle'),
            title: s.ps('pastePlan'),
            subtitle: s.ps('pasteHow'),
            bottom: Space.x4,
          ),
          TextField(
            key: const Key('import-code'),
            controller: _text,
            minLines: 2,
            maxLines: preview == null ? 5 : 2,
            autocorrect: false,
            enableSuggestions: false,
            style: type.label.copyWith(color: t.fgDim),
            onChanged: (_) => _read(),
            decoration: const InputDecoration(hintText: 'fittin-plan:…'),
          ),
          const SizedBox(height: Space.x2),
          if (problem != null)
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: t.warning),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Text(
                      codeProblemText(s, problem, _text.text),
                      key: const Key('import-problem'),
                      style: type.label.copyWith(color: t.fg),
                    ),
                  ),
                ],
              ),
            ),
          if (problem != null) const SizedBox(height: Space.x3),
          if (preview == null)
            Align(
              alignment: Alignment.centerLeft,
              child: SecondaryButton(
                key: const Key('import-paste'),
                icon: Icons.content_paste_rounded,
                label: s.ps('pasteButton'),
                expand: false,
                height: Targets.min,
                onPressed: _paste,
              ),
            )
          else ...[
            const SizedBox(height: Space.x4),
            _Preview(preview: preview, builtin: builtin),
          ],
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.preview, required this.builtin});

  final CodePreview preview;
  final bool builtin;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    final program = preview.program;
    return Column(
      key: const Key('import-preview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittinCard(
          highlight: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(program.program.name, style: type.title),
              const SizedBox(height: Space.x4),
              PlanStats(program: program.program),
              if (builtin) ...[
                const SizedBox(height: Space.x4),
                Text(s.ps('importBuiltin'), style: type.label.copyWith(color: t.fgDim)),
              ],
            ],
          ),
        ),
        if (preview.notes.isNotEmpty) ...[
          SectionLabel(s.ps('importNotes'), top: Space.x5),
          for (final note in preview.notes) MoveLine(Move(MoveKind.note, importNoteText(s, note))),
        ],
        for (final span in weekSpans(program)) ...[
          SectionLabel(spanText(s, span), top: Space.x5),
          for (final (i, day) in span.week.days.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.cardGap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      s.ps('dayN', {'n': i + 1}),
                      style: type.numberAt(18, color: t.fgDim),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(day.name, style: type.body.copyWith(fontWeight: FontWeight.w500)),
                        Text(
                          day.slots.map((slot) => slot.exercise.name).join(s.ps('names')),
                          style: type.label.copyWith(color: t.fgMuted, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// Why [code] is no plan. One that begins like a code was cut off when it was copied.
String codeProblemText(Strings s, CodeProblem problem, String code) => s.ps(switch (problem) {
  CodeProblemNotACode() when code.trim().startsWith('fittin-plan:') => 'codeBroken',
  CodeProblemNotACode() => 'codeNot',
  CodeProblemTooLarge() => 'codeLarge',
  CodeProblemNewer() => 'codeNewer',
  CodeProblemBadProgram() => 'codeBroken',
  _ => 'codeBroken',
});

String importNoteText(Strings s, ImportNote note) => s.ps(switch (note) {
  ImportNoteEmptyParts() => 'noteEmpty',
  ImportNoteNumbersMoved() => 'noteNumbers',
  ImportNoteCableStackInKilograms() => 'noteCable',
  ImportNoteRulesLeftOut() => 'noteRules',
  ImportNoteOwnMax() => 'noteOwnMax',
  _ => 'noteOther',
});
