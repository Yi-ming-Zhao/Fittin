/// Sets as text: read by the core with every letter, so the text and the table are always
/// the same sets. What cannot be read is marked where it stands and said in words.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/state.dart';
import '../../../bridge/core.dart';
import '../../../design/design.dart';
import 'editor_api.dart';
import 'editor_strings.dart';
import 'editor_words.dart';

/// The typed text, with the word that cannot be read marked.
class CodeText extends TextEditingController {
  TextProblem? _problem;

  TextProblem? get problem => _problem;
  set problem(TextProblem? problem) {
    if (problem == _problem) return;
    _problem = problem;
    notifyListeners();
  }

  /// From where to where the marked word goes, in [text].
  TextRange? get marked {
    final problem = _problem;
    if (problem == null) return null;
    final lines = text.split('\n');
    if (problem.line > lines.length) return null;
    var start = 0;
    for (final line in lines.take(problem.line - 1)) {
      start += line.length + 1;
    }
    final line = lines[problem.line - 1];
    // The core counts characters, a text in Dart counts UTF-16 units.
    start += String.fromCharCodes(line.runes.take(problem.column - 1)).length;
    if (start >= text.length) return null;
    final end = text.indexOf(RegExp(r'[\s,，:：]'), start);
    return TextRange(start: start, end: end <= start ? text.length : end);
  }

  /// Types [key] where the cursor is.
  void type(String key) {
    final at = selection.isValid ? selection : TextSelection.collapsed(offset: text.length);
    value = TextEditingValue(
      text: text.replaceRange(at.start, at.end, key),
      selection: TextSelection.collapsed(offset: at.start + key.length),
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final marked = this.marked;
    if (marked == null) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }
    final warning = context.tokens.warning;
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: marked.textBefore(text)),
        TextSpan(
          text: marked.textInside(text),
          style: TextStyle(
            color: warning,
            decoration: TextDecoration.underline,
            decorationColor: warning,
          ),
        ),
        TextSpan(text: marked.textAfter(text)),
      ],
    );
  }
}

class PlanText<T> extends StatefulWidget {
  const PlanText({
    super.key,
    required this.controller,
    required this.value,
    required this.write,
    required this.read,
    required this.onRead,
    required this.says,
    required this.hint,
    this.day = false,
  });

  final CodeText controller;

  /// What the text says.
  final T value;
  final Future<String?> Function(T value) write;
  final Future<ReadText<T>> Function(String text) read;
  final ValueChanged<T> onRead;

  /// What was read, in a few words: "3 exercises · 12 sets".
  final String Function(T value) says;
  final String hint;

  /// Lines begin with the name of an exercise.
  final bool day;

  @override
  State<PlanText<T>> createState() => _PlanTextState<T>();
}

class _PlanTextState<T> extends State<PlanText<T>> {
  CodeText get _text => widget.controller;

  /// What the text was read as last. Null: not written yet.
  T? _read;
  bool _broken = false;
  String _asked = '';
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    _write();
    _text.addListener(_typed);
  }

  @override
  void didUpdateWidget(PlanText<T> old) {
    super.didUpdateWidget(old);
    // Changed from outside: undone.
    if (widget.value != old.value && widget.value != _read && _read != null) _write();
  }

  @override
  void dispose() {
    _text.removeListener(_typed);
    super.dispose();
  }

  Future<void> _write() async {
    final app = context.appRead;
    final value = widget.value;
    final text = await app.attempt(() => widget.write(value));
    if (!mounted) return;
    setState(() => _broken = text == null);
    if (text == null) return;
    _read = value;
    _asked = text;
    _text.problem = null;
    if (_text.text != text) _text.text = text;
  }

  Future<void> _typed() async {
    if (_text.text == _asked || _reading || _read == null) return;
    final app = context.appRead;
    _reading = true;
    while (mounted && _text.text != _asked) {
      final text = _asked = _text.text;
      final answer = await app.attempt(() => widget.read(text));
      if (!mounted || answer == null) break;
      // Something was typed meanwhile: this answer is old.
      if (_text.text != text) continue;
      _text.problem = answer.problem;
      if (answer.value case final value?) {
        _read = value;
        if (value != widget.value) widget.onRead(value);
      }
      setState(() {});
    }
    _reading = false;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final type = context.type;
    if (_broken) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: s.es('textBrokenTitle'),
        body: s.es('textBrokenBody'),
      );
    }
    final problem = _text.problem;
    final read = _read;
    final lines = [
      if (widget.day) ...[('codeDay', s.es('codeDaySays')), ('codeName', s.es('codeNameSays'))],
      ('code1', s.es('code1Says')),
      ('code2', s.es('code2Says')),
      ('code3', s.es('code3Says')),
      ('code4', s.es('code4Says')),
      ('code11', s.es('code11Says')),
      ('code12', s.es('code12Says')),
      ('code5', s.es('code5Says')),
      ('code6', s.es('code6Says')),
      ('code7', s.es('code7Says')),
      ('code8', s.es('code8Says')),
      ('code9', s.es('code9Says')),
      ('code10', s.es('code10Says')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('plan-text'),
          controller: _text,
          minLines: widget.day ? 5 : 3,
          maxLines: null,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.multiline,
          style: type.numInline.copyWith(fontWeight: FontWeight.w400, height: 1.6),
          decoration: InputDecoration(
            hintText: widget.hint,
            enabledBorder: problem == null
                ? null
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Radii.inner),
                    borderSide: BorderSide(color: t.warning),
                  ),
          ),
        ),
        const SizedBox(height: Space.x2),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (read != null) ...[
                  Icon(
                    problem == null ? Icons.check_rounded : Icons.error_outline_rounded,
                    size: 18,
                    color: problem == null ? t.success : t.warning,
                  ),
                  const SizedBox(width: Space.x2),
                ],
                Expanded(
                  child: Text(
                    problem != null
                        ? [
                            if (_text.text.contains('\n')) s.es('lineN', {'n': problem.line}),
                            textFaultText(s, problem.fault),
                          ].join(s.zh ? '：' : ': ')
                        : read == null
                        ? ''
                        : widget.says(read),
                    key: const Key('text-says'),
                    style: type.label.copyWith(color: problem == null ? t.fgDim : t.fg),
                  ),
                ),
              ],
            ),
          ),
        ),
        SectionLabel(s.es('howToWrite'), top: Space.x6),
        for (final (code, says) in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 116,
                  child: Text(
                    s.es(code),
                    style: type.numInline.copyWith(fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                ),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Text(
                    says,
                    style: type.label.copyWith(color: t.fgDim, fontWeight: FontWeight.w400),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The signs a phone's keyboard hides behind two taps, above it.
class TextKeys extends StatelessWidget {
  const TextKeys({super.key, required this.controller});

  final CodeText controller;

  static const _keys = ['x', '%', '@', '-', '/', '+', ', ', 'wu ', 'w', 'kg', ' > '];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final t = context.tokens;
    final side = Space.side(MediaQuery.sizeOf(context).width);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: t.borderSubtle, width: hairline(context)),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: Space.x1),
      // The keys keep their 48 px under the line.
      height: Targets.min + Space.x1 * 2 + hairline(context),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        children: [
          for (final key in _keys)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Pressable(
                onTap: () => controller.type(key),
                haptic: Haptic.selection,
                borderRadius: BorderRadius.circular(Radii.inner),
                semanticLabel: s.es('typeKey', {'key': key.trim()}),
                excludeChildSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minWidth: Targets.min, minHeight: Targets.min),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.fg.withValues(alpha: t.isDark ? 0.055 : 0.045),
                    borderRadius: BorderRadius.circular(Radii.inner),
                  ),
                  child: Text(
                    key.trim(),
                    style: context.type.numberAt(17, weight: FontWeight.w500),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
