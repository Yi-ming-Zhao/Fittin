// Old workouts from tables on the real core: files, pasted cells, the questions, what would
// be added, and that nothing is added twice.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:fittin/bridge/core.dart';
import 'package:fittin/features/me/table_files.dart';
import 'package:fittin/features/me/table_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _log =
    'Date,Workout,Exercise,Weight,Unit,Reps\n'
    '2025-02-25,Legs,Squat,140,kg,5\n'
    '2025-02-25,Legs,Zercher Hold,80,kg,10\n'
    '2025-02-27,Push,Bench Press,100,kg,5\n';

/// Neither the order of its dates nor its unit is clear.
const _unclear =
    'Date,Exercise,Weight,Reps\n'
    '03/04/2025,Squat,140,5\n'
    '05/04/2025,Bench Press,100,5\n';

extension on Harness {
  TableWords get w => TableWords(state.s);
  Finder key(String name) => find.byKey(Key(name));

  Future<void> openTables() async {
    await openTab('me');
    await show(key('me-data'));
    await tap(key('me-data'));
    await settle(frames: const Duration(milliseconds: 800));
    await show(key('import-tables'));
    await tap(key('import-tables'));
    await settle(frames: const Duration(milliseconds: 800));
  }

  Future<void> choose(String name, String text) async {
    phone.files.choose(name, text);
    await show(key('table-file'));
    await tap(key('table-file'));
    await settle();
  }

  Future<int> workouts() async =>
      (await tester.runAsync(() => state.core.history(limit: 200)))!.length;
}

Uint8List _xlsx(Map<String, String> files) {
  final archive = Archive();
  for (final MapEntry(:key, :value) in files.entries) {
    final bytes = utf8.encode(value);
    archive.addFile(ArchiveFile(key, bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}

/// What Excel writes: shared words, a date as a number, an empty cell left out.
Uint8List _workbook({bool from1904 = false}) => _xlsx({
  'xl/workbook.xml':
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<workbookPr date1904="${from1904 ? 1 : 0}"/>'
      '<sheets><sheet name="Log" sheetId="1" r:id="rId1"/></sheets></workbook>',
  'xl/_rels/workbook.xml.rels':
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="worksheet" Target="worksheets/sheet1.xml"/></Relationships>',
  'xl/sharedStrings.xml':
      '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<si><t>date</t></si><si><t>exercise</t></si><si><t>kg</t></si><si><t>reps</t></si>'
      '<si><r><t>Bench </t></r><r><t>Press</t></r></si></sst>',
  'xl/worksheets/sheet1.xml':
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>'
      '<row r="2"><c r="A2" t="s"><v>0</v></c><c r="B2" t="s"><v>1</v></c>'
      '<c r="D2" t="s"><v>2</v></c><c r="E2" t="s"><v>3</v></c></row>'
      '<row r="3"><c r="A3"><v>45713</v></c><c r="B3" t="s"><v>4</v></c>'
      '<c r="D3"><v>102.5</v></c><c r="E3"><v>5</v></c></row>'
      '</sheetData></worksheet>',
});

void main() {
  setUpAll(loadFonts);

  group('the files', () {
    List<List<String>> cells(TableSheet sheet) => (sheet.content as TableContentCells).rows;
    Matcher refuses(TableFault fault) =>
        throwsA(isA<TableRefused>().having((e) => e.fault, 'fault', fault));

    test('a workbook gives the raw text of its cells, in their places', () {
      final sheet = readTables('log.xlsx', _workbook()).single;
      expect(sheet.name, 'log.xlsx');
      expect(sheet.firstRow, 2, reason: 'the first row is empty');
      expect(cells(sheet), [
        ['date', 'exercise', '', 'kg', 'reps'],
        ['45713', 'Bench Press', '', '102.5', '5'],
      ]);
      expect((sheet.content as TableContentCells).from1904, isFalse);
      final mac = readTables('log.xlsx', _workbook(from1904: true)).single;
      expect((mac.content as TableContentCells).from1904, isTrue);
    });

    test('text in UTF-8 and in UTF-16', () {
      String text(List<int> bytes) =>
          (readTables('a.csv', Uint8List.fromList(bytes)).single.content as TableContentText).text;
      expect(text(utf8.encode('日期,动作')), '日期,动作');
      expect(text([0xFF, 0xFE, 0xE5, 0x65, 0x2C, 0x00]), '日,');
      expect(text([0xFE, 0xFF, 0x65, 0xE5, 0x00, 0x2C]), '日,');
    });

    test('says what is wrong with a file', () {
      final old = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      expect(() => readTables('a.xls', Uint8List.fromList(old)), refuses(TableFault.oldExcel));
      expect(() => readTables('a.csv', Uint8List(0)), refuses(TableFault.empty));
      expect(
        () => readTables('a.csv', Uint8List.fromList([0xC8, 0xD5, 0xC6, 0xDA])),
        refuses(TableFault.encoding),
      );
      expect(
        () => readTables('a.xlsx', _xlsx({'hello.txt': 'hello'})),
        refuses(TableFault.notATable),
      );
    });
  });

  testWidgets('a file: what is in it, and its workouts once', (tester) async {
    final app = await Harness.start(tester);
    await app.openTables();
    final before = await app.workouts();
    await app.choose('old.csv', _log);
    expect(find.text(app.w.ready), findsOneWidget, reason: screenText());
    expect(find.text('Zercher Hold'), findsOneWidget);
    expect(find.textContaining('2025'), findsOneWidget, reason: 'the months, with their year');
    expect(await app.workouts(), before, reason: 'nothing is saved yet');
    await app.show(app.key('table-import'));
    expect(find.text(app.w.import(2)), findsOneWidget);
    await app.tap(app.key('table-import'));
    await app.settle(frames: const Duration(milliseconds: 800));
    expect(find.text(app.w.added(2)), findsOneWidget, reason: screenText());
    expect(await app.workouts(), before + 2);

    await tester.pump(const Duration(seconds: 11));
    await app.show(app.key('import-tables'));
    await app.tap(app.key('import-tables'));
    await app.settle(frames: const Duration(milliseconds: 800));
    await app.choose('old.csv', _log);
    expect(find.text(app.w.nothingNew), findsOneWidget, reason: screenText());
    expect(app.key('table-import'), findsNothing);
  });

  testWidgets('an import can be taken back', (tester) async {
    final app = await Harness.start(tester);
    await app.openTables();
    final before = await app.workouts();
    await app.choose('old.csv', _log);
    await app.show(app.key('table-import'));
    await app.tap(app.key('table-import'));
    await app.settle(frames: const Duration(milliseconds: 800));
    await app.tapText(app.t('undo'));
    await app.settle();
    expect(await app.workouts(), before);
  });

  testWidgets('a workbook of Excel', (tester) async {
    final app = await Harness.start(tester);
    await app.openTables();
    app.phone.files.next = (name: 'log.xlsx', bytes: _workbook());
    await app.tap(app.key('table-file'));
    await app.settle();
    expect(find.text(app.w.import(1)), findsOneWidget, reason: screenText());
  });

  testWidgets('pasted cells, and the questions about dates and unit', (tester) async {
    final app = await Harness.start(tester);
    await app.openTables();
    await app.tap(app.key('table-paste'));
    await app.settle();
    await tester.enterText(app.key('table-text'), _unclear.replaceAll(',', '\t'));
    await app.settle();
    await app.tap(app.key('table-read'));
    await app.settle();
    expect(find.text(app.w.dates), findsOneWidget, reason: screenText());
    expect(app.key('table-import'), findsNothing);
    expect(find.text(app.w.answerFirst), findsOneWidget, reason: 'the file has no fault');
    await app.tapText(app.w.monthFirst);
    expect(find.text(app.w.dateExample(day: false)), findsOneWidget);
    expect(find.text(app.w.unit), findsOneWidget, reason: screenText());
    await app.tapText('kg');
    await app.settle();
    // The questions stay, so an answer can be changed.
    expect(find.text(app.w.dates), findsOneWidget);
    await app.show(app.key('table-import'));
    expect(find.text(app.w.import(2)), findsOneWidget, reason: screenText());
  });

  testWidgets('a column with an unknown name, and rows that cannot be read', (tester) async {
    final app = await Harness.start(tester);
    await app.openTables();
    await app.choose('odd.csv', 'Date,Blah,kg,Reps\n2025-02-25,Squat,140,5\n');
    expect(find.text(app.w.whichColumn(const TableFieldExercise())), findsOneWidget);
    await app.tap(app.key('table-choose-TableFieldExercise'));
    await app.settle();
    await app.tap(app.key('table-column-1'));
    await app.settle();
    await app.show(app.key('table-import'));
    expect(find.text(app.w.import(1)), findsOneWidget, reason: screenText());

    await app.choose('bad.csv', 'Date,Exercise,kg,Reps\n2025-02-26,Squat,140,five\n');
    expect(find.textContaining(app.w.row(2)), findsOneWidget, reason: screenText());
    expect(find.text(app.w.fixInFile), findsOneWidget);
    expect(app.key('table-import'), findsNothing, reason: 'all or nothing');
    await app.show(app.key('table-remove-1'));
    await app.tap(app.key('table-remove-1'));
    await app.settle();
    await app.show(app.key('table-import'));
    expect(app.key('table-import'), findsOneWidget);
  });

  testWidgets('a file that is no table', (tester) async {
    final app = await Harness.start(tester);
    await app.openTables();
    app.phone.files.next = (name: 'photo.csv', bytes: Uint8List.fromList([1, 0, 2, 0]));
    await app.tap(app.key('table-file'));
    await app.settle();
    expect(find.text(app.w.fault(TableFault.notATable)), findsOneWidget, reason: screenText());
  });
}
