import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'weight_tools.dart';

typedef PlanTableRow = ({
  String name,
  int sets,
  int reps,
  double kg,
  int rest,
  double? rpe,
});

class PlanTable {
  static const columns = ['exercise', 'sets', 'reps', 'kg', 'rest', 'rpe'];
  static List<List<String>> text(String source, {int maxCharacters = 250000}) {
    if (source.length > maxCharacters) {
      throw const FormatException('File too large');
    }
    final separator = source.contains('\t') ? '\t' : ',';
    final rows = <List<String>>[], row = <String>[];
    var value = StringBuffer(), quoted = false;
    for (var i = 0; i < source.length; i++) {
      final c = source[i];
      if (c == '"') {
        if (quoted && i + 1 < source.length && source[i + 1] == '"') {
          value.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (!quoted && c == separator) {
        row.add(value.toString().trim());
        value = StringBuffer();
      } else if (!quoted && c == '\n') {
        row.add(value.toString().trim());
        if (row.any((s) => s.isNotEmpty)) rows.add([...row]);
        row.clear();
        value = StringBuffer();
      } else {
        value.write(c);
      }
    }
    if (quoted) throw const FormatException('Unclosed quotation mark');
    row.add(value.toString().trim());
    if (row.any((s) => s.isNotEmpty)) rows.add([...row]);
    return rows;
  }

  static PlanWorkbook workbook(Uint8List bytes) => PlanWorkbook(bytes);

  static List<List<String>> xlsx(Uint8List bytes) => workbook(bytes).rows(0);

  static Archive _archive(Uint8List bytes) {
    if (bytes.length > 4 * 1024 * 1024) {
      throw const FormatException('Workbook too large');
    }
    return ZipDecoder().decodeBytes(bytes);
  }

  static XmlDocument _xml(ArchiveFile f) {
    if (f.size > 4 * 1024 * 1024) {
      throw const FormatException('Sheet too large');
    }
    final content = utf8.decode(f.content as List<int>);
    if (content.contains('<!DOCTYPE')) {
      throw const FormatException('Unexpected XML');
    }
    return XmlDocument.parse(content);
  }

  static List<List<String>> _rows(Archive zip, String path) {
    final sheet = zip.findFile(path);
    if (sheet == null) throw const FormatException('Missing sheet');
    final ss = zip.findFile('xl/sharedStrings.xml');
    final strings = ss == null
        ? <String>[]
        : _xml(ss)
              .findAllElements('si')
              .map((e) => e.findAllElements('t').map((e) => e.innerText).join())
              .toList();
    return _xml(sheet)
        .findAllElements('row')
        .map((r) {
          final cells = <String>[];
          for (final c in r.findElements('c')) {
            final coord = c.getAttribute('r') ?? '';
            final col = RegExp(r'^[A-Z]+').stringMatch(coord) ?? '';
            final n = col.codeUnits.fold(0, (a, b) => a * 26 + b - 64);
            if (n == 0 || n > 48) continue;
            while (cells.length < n) {
              cells.add('');
            }
            final v = c.getElement('v')?.innerText ?? '';
            cells[n - 1] = c.getAttribute('t') == 's'
                ? strings[int.parse(v)]
                : c.getAttribute('t') == 'inlineStr'
                ? c.findAllElements('t').map((e) => e.innerText).join()
                : v;
          }
          return cells;
        })
        .where((r) => r.any((c) => c.isNotEmpty))
        .toList();
  }

  static List<PlanTableRow> parse(List<List<String>> rows) {
    if (rows.isEmpty || rows.length > 501) {
      throw const FormatException('1–500 rows');
    }
    final h = rows.first
        .map((e) => e.trim().toLowerCase().replaceAll('\uFEFF', ''))
        .toList();
    final aliases = [
      ['exercise', '动作'],
      ['sets', '组数'],
      ['reps', '次数'],
      ['kg', 'lb', 'lbs', 'weight', '重量', '公斤', '磅'],
      ['rest', '休息'],
      ['rpe'],
    ];
    final hasHeader = h.any(aliases.first.contains);
    final idx = [
      for (var i = 0; i < 6; i++)
        hasHeader ? h.indexWhere(aliases[i].contains) : i,
    ];
    if (idx.take(4).any((v) => v < 0)) {
      throw const FormatException('exercise, sets, reps, kg');
    }
    if (hasHeader && h.where(aliases[3].contains).length != 1) {
      throw const FormatException('Specify one weight column');
    }
    final unitCol = hasHeader ? h.indexWhere(['unit', '单位'].contains) : -1;
    String? unit(String s) => switch (s.toLowerCase()) {
      'kg' || '公斤' || '千克' => 'kg',
      'lb' || 'lbs' || '磅' => 'lbs',
      _ => null,
    };
    final declared = hasHeader ? unit(h[idx[3]]) : null;
    return [
      for (final (i, r) in rows.skip(hasHeader ? 1 : 0).indexed)
        (() {
          String col(int c) =>
              idx[c] >= 0 && idx[c] < r.length ? r[idx[c]].trim() : '';
          final rawUnit = unitCol >= 0 && unitCol < r.length
              ? r[unitCol].trim()
              : '';
          final rowUnit = rawUnit.isEmpty ? declared ?? 'kg' : unit(rawUnit);
          if (rowUnit == null || declared != null && rowUnit != declared) {
            throw FormatException('Row ${i + 2}: incompatible weight unit');
          }
          final weight = double.tryParse(col(3).replaceAll(',', '.'));
          final name = col(0),
              sets = int.tryParse(col(1)),
              reps = int.tryParse(col(2)),
              kg = weight == null ? null : convertWeight(weight, rowUnit, 'kg'),
              rest = int.tryParse(col(4).isEmpty ? '120' : col(4)),
              rpe = double.tryParse(col(5));
          if (name.isEmpty ||
              name.length > 80 ||
              sets == null ||
              sets < 1 ||
              sets > 40 ||
              reps == null ||
              reps < 1 ||
              reps > 99 ||
              kg == null ||
              !kg.isFinite ||
              kg < 0 ||
              kg > 2000 ||
              rest == null ||
              rest < 0 ||
              rest > 3600 ||
              col(5).isNotEmpty &&
                  (rpe == null ||
                      !rpe.isFinite ||
                      rpe < 6 ||
                      rpe > 10 ||
                      rpe * 2 != (rpe * 2).round())) {
            throw FormatException('Row ${i + (hasHeader ? 2 : 1)}');
          }
          return (
            name: name,
            sets: sets,
            reps: reps,
            kg: kg,
            rest: rest,
            rpe: rpe,
          );
        })(),
    ];
  }
}

/// Read only the visible worksheet the athlete selected. Relationship order,
/// not the numeric sheet filename, defines workbook order.
class PlanWorkbook {
  PlanWorkbook(Uint8List bytes) : _zip = PlanTable._archive(bytes) {
    final book = _zip.findFile('xl/workbook.xml');
    final rel = _zip.findFile('xl/_rels/workbook.xml.rels');
    if (book == null &&
        rel == null &&
        _zip.findFile('xl/worksheets/sheet1.xml') != null) {
      _sheets.add((name: 'Sheet 1', path: 'xl/worksheets/sheet1.xml'));
      return;
    }
    if (book == null || rel == null) {
      throw const FormatException('Invalid workbook');
    }
    final targets = <String, String>{};
    for (final item in PlanTable._xml(rel).findAllElements('Relationship')) {
      final target = item.getAttribute('Target'), id = item.getAttribute('Id');
      if (target == null ||
          id == null ||
          item.getAttribute('TargetMode') == 'External' ||
          !(item.getAttribute('Type') ?? '').endsWith('/worksheet')) {
        continue;
      }
      final path = target.startsWith('/xl/')
          ? target.substring(1)
          : 'xl/$target';
      if (RegExp(r'^xl/worksheets/[^/\\:]+\.xml$').hasMatch(path)) {
        targets[id] = path;
      }
    }
    final document = PlanTable._xml(book);
    uses1904 = {'true', '1'}.contains(
      document
          .findAllElements('workbookPr')
          .firstOrNull
          ?.getAttribute('date1904'),
    );
    for (final sheet in document.findAllElements('sheet')) {
      if ((sheet.getAttribute('state') ?? 'visible') != 'visible') continue;
      final id = sheet.attributes
          .where((a) => a.name.local == 'id')
          .firstOrNull
          ?.value;
      final path = targets[id], name = sheet.getAttribute('name');
      if (path != null && name != null) _sheets.add((name: name, path: path));
    }
    if (_sheets.isEmpty) throw const FormatException('No visible worksheets');
  }
  final Archive _zip;
  bool uses1904 = false;
  final _sheets = <({String name, String path})>[];
  List<String> get names => [for (final sheet in _sheets) sheet.name];
  List<List<String>> rows(int index) =>
      PlanTable._rows(_zip, _sheets[index].path);
}
