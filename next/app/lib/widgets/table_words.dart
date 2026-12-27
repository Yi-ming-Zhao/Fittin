/// The words of workouts and plans from a table, in English and Simplified Chinese.
library;

import 'package:flutter/widgets.dart' show StringCharacters;

import '../app/strings.dart';
import '../bridge/core.dart';
import 'table_files.dart';

class TableWords {
  const TableWords(this.s);

  final Strings s;

  String _of(String en, String zh) => s.zh ? zh : en;

  String get title => _of('Workouts from a table', '从表格导入训练');
  String get rowSub =>
      _of('Your old log from Excel, Google Sheets or a CSV file', 'Excel、Google 表格或 CSV 中的旧训练记录');
  String get intro => _of(
    'One row for each set, with the names of the columns in the first row: date, exercise, weight and reps. '
        'Nothing here is written over, and the same file twice adds nothing.',
    '每行一组，第一行是列名：日期、动作、重量、次数。这里已有的训练不会被改动，同一个文件导入两次也不会重复。',
  );
  String get chooseFile => _of('Choose a file', '选择文件');
  String get addFile => _of('Add a file', '再加一个文件');
  String get paste => _of('Paste cells', '粘贴单元格');
  String get pasteHint => _of(
    'Copy the cells in your spreadsheet, with the names of the columns.',
    '在表格里复制单元格，连同列名一起。',
  );
  String get pasted => _of('Pasted cells', '粘贴的单元格');
  String get read => _of('Read them', '读取');
  String get remove => _of('Remove', '移除');
  String removeOf(String name) => _of('Remove $name', '移除 $name');
  String get tables => _of('Tables', '表格');
  String get columns => _of('Columns', '列');
  String get ready => _of('Can be read', '可以读取');
  String get problems => _of('What is not clear', '不清楚的地方');
  String get dates => _of('How are the dates written?', '日期是怎么写的？');
  String get dayFirst => _of('Day first', '日在前');
  String get monthFirst => _of('Month first', '月在前');
  String dateExample({required bool day}) => day
      ? _of('03/04/2025 is 3 April', '03/04/2025 是 4 月 3 日')
      : _of('03/04/2025 is 4 March', '03/04/2025 是 3 月 4 日');
  String get unit => _of('What unit are the weights in?', '重量用什么单位？');
  String get choose => _of('Choose', '选择');
  String whichColumn(TableField field) =>
      _of('Which column has: ${this.field(field)}?', '哪一列是“${this.field(field)}”？');
  String get automatic => _of('As found', '自动识别');
  String row(int n) => _of('Row $n', '第 $n 行');
  String more(int n) => _of('And $n more', '还有 $n 处');
  String count(int n) => _of(n == 1 ? '1 problem' : '$n problems', '$n 处问题');
  String get answerFirst => _of('Answer the question first', '请先回答问题');
  String get fixInFile => _of(
    'Correct these rows in the file, then choose it again. Until then nothing is imported.',
    '请在文件里改好这些行，再重新选择。在此之前不会导入任何内容。',
  );
  String get willAdd => _of('Will be added', '将会添加');
  String get newWorkouts => _of('New', '新的');
  String get same => _of('Here already', '已有');
  String get kept => _of('Left as is', '保持原样');
  String get keptNote => _of(
    'Of these the app has another version, or you deleted them. They stay as they are.',
    '这些训练在应用里有不同的版本，或已被你删除，会保持原样。',
  );
  String get unknown => _of('Exercises the library does not have', '动作库中没有的动作');
  String get unknownNote => _of('They keep their names.', '它们会保留原来的名称。');
  String moreWorkouts(int n) => _of('And $n more workouts', '还有 $n 次训练');
  String get nothingNew => _of('There is nothing new in it.', '其中没有新的训练。');
  String import(int n) => _of(n == 1 ? 'Add 1 workout' : 'Add $n workouts', '添加 $n 次训练');
  String added(int n) => _of(n == 1 ? '1 workout added.' : '$n workouts added.', '已添加 $n 次训练。');

  String fault(TableFault fault) => switch (fault) {
    TableFault.notATable => _of(
      'This is not a table. Choose a CSV, TSV or XLSX file.',
      '这不是表格。请选择 CSV、TSV 或 XLSX 文件。',
    ),
    TableFault.oldExcel => _of(
      'This is an old Excel file (.xls). Save it as .xlsx first.',
      '这是旧版 Excel 文件（.xls）。请先另存为 .xlsx。',
    ),
    TableFault.encoding => _of(
      'The letters in this file cannot be read. Save it as “CSV UTF-8” or as .xlsx.',
      '无法识别文件中的文字。请另存为“CSV UTF-8”或 .xlsx。',
    ),
    TableFault.tooLarge => _of('This file is too large. Import it in parts.', '文件太大，请分几次导入。'),
    TableFault.empty => _of('There is nothing in this file.', '文件里没有内容。'),
  };

  String field(TableField field) => switch (field) {
    TableFieldDate() => _of('Date', '日期'),
    TableFieldTime() => _of('Time of day', '时间'),
    TableFieldWorkout() => _of('Workout', '训练'),
    TableFieldWorkoutId() => _of('Number of the workout', '训练编号'),
    TableFieldExercise() => _of('Exercise', '动作'),
    TableFieldExerciseId() => _of('Number of the exercise', '动作编号'),
    TableFieldWeight() => _of('Weight', '重量'),
    TableFieldUnit() => _of('Unit', '单位'),
    TableFieldReps() => _of('Reps', '次数'),
    TableFieldSeconds() => _of('Seconds', '秒数'),
    TableFieldSets() => _of('How many sets', '组数'),
    TableFieldSet() => _of('Which set', '第几组'),
    TableFieldRpe() => 'RPE',
    TableFieldLeft() => _of('Reps left', '剩余次数'),
    TableFieldNote() => _of('Note', '备注'),
    TableFieldStatus() => _of('Done or not', '是否完成'),
    TableFieldRole() => _of('Warm-up or work set', '热身组或正式组'),
    TableFieldSetup() => _of('Setup', '器械设置'),
    TableFieldRest() => _of('Rest', '休息'),
    _ => _of('Something else', '其他'),
  };

  /// What is wrong in [issue], with what stands in the cell when [columns] say which it is.
  String issue(TableIssue issue, List<TableColumn> columns) {
    final problem = issue.problem;
    if (problem is! TableProblemValue) return this.problem(problem);
    final column = columns.where((one) => one.field == problem.field).firstOrNull?.column;
    final cell = column == null ? null : issue.cells.elementAtOrNull(column)?.trim();
    if (cell == null) return this.problem(problem);
    if (cell.isEmpty) return _of('Empty: ${field(problem.field)}', '未填写：${field(problem.field)}');
    final short = cell.characters.length > 24 ? '${cell.characters.take(24)}…' : cell;
    return switch (problem.field) {
      TableFieldReps() => _of('“$short” is not a number of reps', '“$short”不是有效的次数'),
      TableFieldSets() => _of('“$short” is not a number of sets', '“$short”不是有效的组数'),
      TableFieldWeight() => _of('“$short” is not a weight', '“$short”不是有效的重量'),
      TableFieldRpe() => _of('“$short” is not an RPE', '“$short”不是有效的 RPE'),
      TableFieldDate() => _of('“$short” is not a date', '“$short”不是有效的日期'),
      TableFieldRest() => _of('“$short” is not a rest time', '“$short”不是有效的休息时间'),
      TableFieldSeconds() => _of('“$short” is not a time in seconds', '“$short”不是有效的秒数'),
      TableFieldUnit() => _of('“$short” is not kg or lb', '“$short”不是 kg 或 lb'),
      final of => _of('${field(of)}: “$short” cannot be read', '${field(of)}：无法读取“$short”'),
    };
  }

  String problem(TableProblem problem) => switch (problem) {
    TableProblemColumn(field: final of) => _of(
      'No column for: ${field(of)}',
      '没有“${field(of)}”这一列',
    ),
    TableProblemValue(field: final of) => _of('Cannot be read: ${field(of)}', '无法读取：${field(of)}'),
    TableProblemUnit() => _of('kg or lb is not clear', '不清楚是 kg 还是 lb'),
    TableProblemOtherWorkout() => _of(
      'Another time or name than the rest of its workout',
      '与同一次训练的其他行时间或名称不同',
    ),
    TableProblemSameSet() => _of('This set number is there twice', '这个组号出现了两次'),
    TableProblemTooMany() => _of('Too many rows: import the table in parts', '行数太多，请分几次导入'),
    _ => _of('A quotation mark is never closed', '有一个引号没有闭合'),
  };
}

/// What a lifter can choose a column for, the needed ones first.
const tableFields = <TableField>[
  TableFieldDate(),
  TableFieldExercise(),
  TableFieldWeight(),
  TableFieldReps(),
  TableFieldTime(),
  TableFieldWorkout(),
  TableFieldUnit(),
  TableFieldSets(),
  TableFieldSet(),
  TableFieldSeconds(),
  TableFieldRpe(),
  TableFieldLeft(),
  TableFieldRole(),
  TableFieldStatus(),
  TableFieldNote(),
  TableFieldSetup(),
];

/// The same for a plan.
const planFields = <TableField>[
  TableFieldExercise(),
  TableFieldSets(),
  TableFieldReps(),
  TableFieldWeight(),
  TableFieldWorkout(),
  TableFieldUnit(),
  TableFieldSeconds(),
  TableFieldRest(),
  TableFieldRpe(),
  TableFieldRole(),
  TableFieldNote(),
];
