/// Files with tables, taken apart to the cells the core reads: the text of a CSV or TSV
/// file, or the sheets of an XLSX workbook. Nothing is understood here: a date in a workbook
/// stays the number it is.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml_events.dart';

import '../../bridge/core.dart';

/// Why a file is not read.
enum TableFault { notATable, oldExcel, encoding, tooLarge, empty }

class TableRefused implements Exception {
  const TableRefused(this.fault);
  final TableFault fault;
}

/// One table of a file. [firstRow] is where the row with the names stands in its sheet.
typedef TableSheet = ({String name, TableContent content, int firstRow});

/// One row more than the core takes, so that it can say so.
const _mostRows = 100002;
const _mostColumns = 256;
const _mostBytes = 40 * 1024 * 1024;

/// What a workbook may unpack to: a small file can hide an endless one.
const _mostUnpacked = 200 * 1024 * 1024;

/// The tables of a file, those with anything in them.
List<TableSheet> readTables(String name, Uint8List bytes) {
  if (bytes.length > _mostBytes) throw const TableRefused(TableFault.tooLarge);
  bool begins(List<int> mark) =>
      bytes.length >= mark.length && mark.indexed.every((at) => bytes[at.$1] == at.$2);
  if (begins(const [0x50, 0x4B, 0x03, 0x04])) return _workbook(name, bytes);
  if (begins(const [0xD0, 0xCF, 0x11, 0xE0])) throw const TableRefused(TableFault.oldExcel);
  final text = _text(bytes);
  if (text.trim().isEmpty) throw const TableRefused(TableFault.empty);
  return [(name: name, content: TableContentText(text: text), firstRow: 1)];
}

String _text(Uint8List bytes) {
  // Excel saves "Unicode text" in two bytes a character.
  if (bytes.length >= 2 && (bytes[0] == 0xFF && bytes[1] == 0xFE)) {
    return _utf16(bytes, Endian.little);
  }
  if (bytes.length >= 2 && (bytes[0] == 0xFE && bytes[1] == 0xFF)) return _utf16(bytes, Endian.big);
  if (bytes.contains(0)) throw const TableRefused(TableFault.notATable);
  try {
    return utf8.decode(bytes);
  } on FormatException {
    // Another encoding: guessing would give the exercises wrong names.
    throw const TableRefused(TableFault.encoding);
  }
}

String _utf16(Uint8List bytes, Endian endian) {
  final data = ByteData.sublistView(bytes);
  return String.fromCharCodes([
    for (var at = 2; at + 1 < bytes.length; at += 2) data.getUint16(at, endian),
  ]);
}

List<TableSheet> _workbook(String name, Uint8List bytes) {
  try {
    final parts = <String, ArchiveFile>{
      for (final file in ZipDecoder().decodeBytes(bytes).files)
        if (file.isFile) file.name: file,
    };
    if (!parts.containsKey('xl/workbook.xml')) throw const TableRefused(TableFault.notATable);
    var unpacked = 0;
    String? read(String path) {
      final part = parts[path];
      if (part == null) return null;
      unpacked += part.size;
      if (unpacked > _mostUnpacked) throw const TableRefused(TableFault.tooLarge);
      return utf8.decode(part.content as List<int>);
    }

    var from1904 = false;
    final names = <({String name, String id})>[];
    for (final start in _starts(read('xl/workbook.xml')!)) {
      if (start.localName == 'workbookPr') {
        from1904 = const ['1', 'true'].contains(_attribute(start, 'date1904'));
      } else if (start.localName == 'sheet') {
        names.add((name: _attribute(start, 'name') ?? '', id: _attribute(start, 'id') ?? ''));
      }
    }
    final targets = {
      for (final start in _starts(read('xl/_rels/workbook.xml.rels') ?? ''))
        if (start.localName == 'Relationship')
          _attribute(start, 'Id') ?? '': _attribute(start, 'Target') ?? '',
    };
    final shared = _sharedTexts(read('xl/sharedStrings.xml') ?? '');
    final sheets = <TableSheet>[];
    for (final sheet in names) {
      final target = targets[sheet.id] ?? '';
      final text = read(target.startsWith('/') ? target.substring(1) : 'xl/$target');
      // A sheet with a chart has no cells.
      if (text == null || !target.contains('worksheets/')) continue;
      final rows = _rows(text, shared);
      final first = rows.indexWhere((row) => row.any((cell) => cell.trim().isNotEmpty));
      if (first < 0) continue;
      sheets.add((
        name: names.length == 1 ? name : '$name · ${sheet.name}',
        content: TableContentCells(rows: rows.sublist(first), from1904: from1904),
        firstRow: first + 1,
      ));
    }
    if (sheets.isEmpty) throw const TableRefused(TableFault.empty);
    return sheets;
  } on TableRefused {
    rethrow;
  } on Object {
    // A damaged zip, or XML that is none.
    throw const TableRefused(TableFault.notATable);
  }
}

Iterable<XmlStartElementEvent> _starts(String xml) =>
    parseEvents(xml).whereType<XmlStartElementEvent>();

String? _attribute(XmlStartElementEvent event, String local) =>
    event.attributes.where((one) => one.localName == local).firstOrNull?.value;

/// The texts that cells point to. How a word is pronounced is not part of it.
List<String> _sharedTexts(String xml) {
  final texts = <String>[];
  final now = StringBuffer();
  var inText = false, aside = 0;
  for (final event in parseEvents(xml)) {
    switch (event) {
      case XmlStartElementEvent(localName: 'si', :final isSelfClosing):
        now.clear();
        if (isSelfClosing) texts.add('');
      case XmlStartElementEvent(localName: 'rPh', isSelfClosing: false):
        aside++;
      case XmlStartElementEvent(localName: 't', :final isSelfClosing):
        inText = !isSelfClosing && aside == 0;
      case XmlEndElementEvent(localName: 't'):
        inText = false;
      case XmlEndElementEvent(localName: 'rPh'):
        aside--;
      case XmlEndElementEvent(localName: 'si'):
        texts.add('$now');
      case XmlTextEvent(:final value) when inText:
        now.write(value);
      case XmlCDATAEvent(:final value) when inText:
        now.write(value);
      default:
    }
  }
  return texts;
}

/// Every row at its place: rows and cells that are empty are left out of the file.
List<List<String>> _rows(String xml, List<String> shared) {
  final rows = <List<String>>[];
  var row = <String>[];
  var at = 0, column = -1;
  var kind = '';
  var inValue = false;
  final value = StringBuffer();
  void put() {
    if (column < 0 || column >= _mostColumns || value.isEmpty) return;
    final raw = '$value';
    while (row.length <= column) {
      row.add('');
    }
    row[column] = switch (kind) {
      's' => shared[int.parse(raw)],
      // #N/A and its like: the core shows the row.
      _ => raw,
    };
  }

  for (final event in parseEvents(xml)) {
    switch (event) {
      case XmlStartElementEvent(localName: 'row'):
        final said = int.tryParse(_attribute(event, 'r') ?? '');
        at = said ?? at + 1;
        if (at > _mostRows) return rows;
        while (rows.length < at) {
          rows.add([]);
        }
        row = rows[at - 1];
        column = -1;
      case XmlStartElementEvent(localName: 'c'):
        column = _column(_attribute(event, 'r')) ?? column + 1;
        kind = _attribute(event, 't') ?? '';
        value.clear();
      case XmlStartElementEvent(localName: 'v' || 't', :final isSelfClosing):
        inValue = !isSelfClosing;
      case XmlEndElementEvent(localName: 'v' || 't'):
        inValue = false;
      case XmlEndElementEvent(localName: 'c'):
        put();
      case XmlTextEvent(value: final text) when inValue:
        value.write(text);
      case XmlCDATAEvent(value: final text) when inValue:
        value.write(text);
      default:
    }
  }
  return rows;
}

/// "C7" is column 2.
int? _column(String? place) {
  if (place == null) return null;
  var column = 0;
  for (final letter in place.codeUnits) {
    if (letter < 0x41 || letter > 0x5A) break;
    column = column * 26 + letter - 0x40;
  }
  return column == 0 ? null : column - 1;
}
