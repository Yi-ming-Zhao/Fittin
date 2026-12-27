/// Several numbers in one form: a row for each, and the docked number keys that type into
/// the active one. Used by the body's measurements and by cardio.
library;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';

enum FormKind {
  number,

  /// Digits only, for a count.
  whole,

  /// Typed from the right like on a microwave: 4512 is 45:12, and 10530 is 1:05:30.
  time,
}

/// One number of a form while it is typed.
class FormNumber {
  FormNumber({
    required this.id,
    required this.label,
    this.unit = '',
    this.kind = FormKind.number,
    this.digits = 4,
    this.required = false,
    double? value,
  }) : _text = value == null ? '' : _typed(value, kind);

  /// What the form knows it by.
  final Object id;
  final String label;
  final String unit;
  final FormKind kind;

  /// The most digits before the point.
  final int digits;
  final bool required;
  String _text;

  bool get isEmpty => _text.isEmpty;

  /// The number; seconds of a time. Null while nothing is typed.
  double? get value {
    if (_text.isEmpty) return null;
    if (kind != FormKind.time) return double.tryParse(_text);
    final parts = _timeParts(_text);
    return parts.$1 * 3600.0 + parts.$2 * 60 + parts.$3;
  }

  String get shown {
    if (_text.isEmpty) return '—';
    if (kind != FormKind.time) return _text;
    final (h, m, s) = _timeParts(_text);
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
  }

  /// [fresh]: the first key replaces what stood there.
  void type(String key, {required bool fresh}) {
    if (kind == FormKind.time) {
      if (key == 'del') {
        _text = _text.isEmpty ? _text : _text.substring(0, _text.length - 1);
      } else if (key != '.') {
        final next = fresh ? key : _text + key;
        final trimmed = next.replaceFirst(RegExp('^0+'), '');
        if (trimmed.length <= 6) _text = trimmed;
      }
      return;
    }
    if (kind == FormKind.whole && key == '.') return;
    _text = NumberKeys.type(_text, key, fresh: fresh, maxDigits: digits);
  }

  void clear() => _text = '';

  static (int, int, int) _timeParts(String digits) {
    final all = digits.padLeft(6, '0');
    return (
      int.parse(all.substring(0, all.length - 4)),
      int.parse(all.substring(all.length - 4, all.length - 2)),
      int.parse(all.substring(all.length - 2)),
    );
  }

  static String _typed(double value, FormKind kind) {
    if (kind == FormKind.time) {
      final seconds = value.round();
      final text =
          '${seconds ~/ 3600}${'${seconds % 3600 ~/ 60}'.padLeft(2, '0')}'
          '${'${seconds % 60}'.padLeft(2, '0')}';
      return text.replaceFirst(RegExp('^0+'), '');
    }
    final text = value.toStringAsFixed(kind == FormKind.whole ? 0 : 2);
    return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
  }
}

/// A number of the form in its row: the active one has the accent line.
class FormNumberRow extends StatelessWidget {
  const FormNumberRow({
    super.key,
    required this.number,
    required this.active,
    required this.onTap,
    this.problem,
  });

  final FormNumber number;
  final bool active;
  final VoidCallback onTap;

  /// What is wrong with it, under the name.
  final String? problem;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type = context.type;
    final empty = number.isEmpty;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      borderRadius: BorderRadius.circular(Radii.inner),
      selected: active,
      semanticLabel: '${number.label}, ${number.shown}${empty ? '' : ' ${number.unit}'}',
      child: Container(
        constraints: const BoxConstraints(minHeight: Targets.gym),
        padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.inner),
          border: Border.all(
            color: active
                ? t.accent
                : problem != null
                ? t.danger
                : t.accent.withValues(alpha: 0),
          ),
        ),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      number.label,
                      style: type.heading.copyWith(color: active ? t.fg : t.fgDim),
                    ),
                    if (problem != null)
                      Text(problem!, style: type.label.copyWith(color: t.danger)),
                  ],
                ),
              ),
              const SizedBox(width: Space.x3),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: BigNum(
                  number.shown,
                  unit: empty || number.unit.isEmpty ? null : number.unit,
                  color: empty ? t.fgFaint : null,
                  align: Alignment.centerRight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
