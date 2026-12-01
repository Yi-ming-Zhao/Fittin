/// Bounded A1 rectangles for the six editable fields, independent of pages.
class PlanGridRange {
  PlanGridRange._(this.r0, this.c0, this.r1, this.c1);
  final int r0, c0, r1, c1;
  int get count => (r1 - r0 + 1) * (c1 - c0 + 1);
  static PlanGridRange? parse(String value, int rowCount) {
    final m = RegExp(
      r'^([A-F])([1-9]\d{0,2})(?::([A-F])([1-9]\d{0,2}))?$',
    ).firstMatch(value.trim().toUpperCase());
    if (m == null) return null;
    int col(String s) => s.codeUnitAt(0) - 65;
    final a = int.parse(m[2]!) - 1,
        b = int.parse(m[4] ?? m[2]!) - 1,
        x = col(m[1]!),
        y = col(m[3] ?? m[1]!);
    if (a > b || x > y || b >= rowCount) return null;
    return PlanGridRange._(a, x, b, y);
  }

  List<List<String>> apply(
    List<List<String>> original,
    String mode,
    List<List<String>> input,
  ) {
    if (r1 >= original.length || original.any((r) => r.length != 6)) {
      throw const FormatException('Invalid grid');
    }
    if (mode == 'paste' &&
        (input.length != r1 - r0 + 1 ||
            input.any((r) => r.length != c1 - c0 + 1))) {
      throw const FormatException('Selection and paste dimensions differ');
    }
    if (mode == 'value' && (input.length != 1 || input.first.length != 1)) {
      throw const FormatException('Expected a single value');
    }
    if (mode == 'value' && input.first.first.trim().isEmpty && c0 < 4) {
      throw const FormatException('Required cells cannot be cleared together');
    }
    if (!['value', 'paste', 'fill'].contains(mode)) {
      throw const FormatException();
    }
    final out = [
      for (final r in original) [...r],
    ];
    for (var i = r0; i <= r1; i++) {
      for (var j = c0; j <= c1; j++) {
        out[i][j] = mode == 'fill'
            ? original[r0][j]
            : mode == 'value'
            ? input.first.first
            : input[i - r0][j - c0];
      }
    }
    return out;
  }
}
