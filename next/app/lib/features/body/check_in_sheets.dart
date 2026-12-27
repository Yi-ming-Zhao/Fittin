/// The two sheets of the private check-in: a number with where it is from, and words.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../bridge/core.dart';
import '../../design/design.dart';
import '../../widgets/number_form.dart';
import 'check_in_strings.dart';

/// Saves, and answers what is wrong; null when it could not be tried.
typedef Save<T> = Future<List<CheckInProblem>?> Function(T value);

/// [save] gets null when the number is deleted.
Future<void> showReading(
  BuildContext context, {
  required FormNumber number,
  required Reading? old,
  required Save<Reading?> save,
}) => showFittinSheet<void>(
  context,
  title: number.label,
  builder: (_) => _ReadingSheet(number: number, old: old, save: save),
);

class _ReadingSheet extends StatefulWidget {
  const _ReadingSheet({required this.number, required this.old, required this.save});

  final FormNumber number;
  final Reading? old;
  final Save<Reading?> save;

  @override
  State<_ReadingSheet> createState() => _ReadingSheetState();
}

class _ReadingSheetState extends State<_ReadingSheet> {
  late bool _device = widget.old?.source is ReadingSourceDevice;
  bool _fresh = true;
  CheckInProblem? _problem;

  Future<void> _save(Reading? reading) async {
    final problems = await widget.save(reading);
    if (problems == null || !mounted) return;
    if (problems.isEmpty) return Navigator.of(context).pop();
    setState(() => _problem = problems.first);
  }

  @override
  Widget build(BuildContext context) {
    final w = CheckInStrings(context.s);
    final value = widget.number.value;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormNumberRow(
            key: const Key('reading'),
            number: widget.number,
            active: true,
            problem: _problem == null ? null : w.problem(_problem!),
            onTap: () => setState(() => _fresh = true),
          ),
          const SizedBox(height: Space.x4),
          Eyebrow(w.source),
          const SizedBox(height: Space.x2),
          FittinSegmented<bool>(
            key: const Key('reading-source'),
            value: _device,
            options: [(false, w.own), (true, w.device)],
            onChanged: (device) => setState(() => _device = device),
          ),
          const SizedBox(height: Space.x2),
          NumberKeys(
            onKey: (key) => setState(() {
              widget.number.type(key, fresh: _fresh);
              _fresh = false;
              _problem = null;
            }),
            action: w.save,
            actionIcon: Icons.check_rounded,
            actionKey: const Key('reading-save'),
            onAction: value == null
                ? null
                : () => _save(
                    Reading(
                      value: value,
                      source: _device ? const ReadingSourceDevice() : const ReadingSourceOwn(),
                    ),
                  ),
          ),
          if (widget.old != null)
            TextAction(
              key: const Key('reading-delete'),
              label: w.delete,
              icon: Icons.delete_outline_rounded,
              onPressed: () => _save(null),
            ),
        ],
      ),
    );
  }
}

/// [save] gets no words when they are deleted.
Future<void> showWords(
  BuildContext context, {
  required String title,
  required String old,
  required Save<String> save,
  String? hint,
}) => showFittinSheet<void>(
  context,
  title: title,
  builder: (_) => _WordsSheet(hint: hint, old: old, save: save),
);

class _WordsSheet extends StatefulWidget {
  const _WordsSheet({required this.hint, required this.old, required this.save});

  final String? hint;
  final String old;
  final Save<String> save;

  @override
  State<_WordsSheet> createState() => _WordsSheetState();
}

class _WordsSheetState extends State<_WordsSheet> {
  late final _words = TextEditingController(text: widget.old);
  CheckInProblem? _problem;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<void> _save(String words) async {
    final problems = await widget.save(words);
    if (problems == null || !mounted) return;
    if (problems.isEmpty) return Navigator.of(context).pop();
    setState(() => _problem = problems.first);
  }

  @override
  Widget build(BuildContext context) {
    final w = CheckInStrings(context.s);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('words'),
            controller: _words,
            autofocus: true,
            maxLength: 240,
            minLines: 2,
            maxLines: 5,
            // What is written here is not for the keyboard to learn.
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: w.words,
              hintText: widget.hint,
              errorText: _problem == null ? null : w.problem(_problem!),
            ),
          ),
          const SizedBox(height: Space.x3),
          ListenableBuilder(
            listenable: _words,
            builder: (context, _) => PrimaryButton(
              key: const Key('words-save'),
              label: w.save,
              icon: Icons.check_rounded,
              onPressed: _words.text.trim().isEmpty ? null : () => _save(_words.text),
            ),
          ),
          if (widget.old.isNotEmpty)
            TextAction(
              key: const Key('words-delete'),
              label: w.delete,
              icon: Icons.delete_outline_rounded,
              onPressed: () => _save(''),
            ),
        ],
      ),
    );
  }
}
