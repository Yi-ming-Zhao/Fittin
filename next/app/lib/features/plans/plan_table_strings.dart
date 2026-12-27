/// The words of a plan from a table, in English and Simplified Chinese. What both kinds of
/// tables say is in widgets/table_words.dart.
library;

import '../../app/strings.dart';

class PlanTableWords {
  const PlanTableWords(this.s);

  final Strings s;

  String _of(String en, String zh) => s.zh ? zh : en;

  String get title => _of('Plan from a table', '从表格制定计划');
  String get addTitle => _of('Exercises from a table', '从表格添加动作');
  String get intro => _of(
    'One row for equal sets of an exercise, with the names of the columns in the first row: '
        'exercise, sets, reps and weight. A column “workout” names the day; unit, rest, RPE, role and note can be there too.',
    '每行是一个动作的若干相同组，第一行是列名：动作、组数、次数、重量。“训练日”一列写明是哪一天；还可以有单位、休息、RPE、组型和备注。',
  );
  String get startEmpty => _of('Start with an empty table', '从空表格开始');
  String get emptyName => _of('Plan from a table', '表格计划');

  /// The names of the columns of an empty table, as the core knows them.
  List<String> get columns => s.zh
      ? const ['训练日', '动作', '组数', '次数', '公斤', '休息', 'RPE', '备注']
      : const ['Workout', 'Exercise', 'Sets', 'Reps', 'kg', 'Rest', 'RPE', 'Note'];

  String get sheet => _of('Sheet', '工作表');
  String get otherTable => _of('Another table', '换一个表格');
  String get addRow => _of('Add a row', '加一行');
  String get redo => _of('Redo', '重做');
  String get undone => _of('Undone', '已撤销');
  String get emptyCell => _of('empty', '空');
  String get cannotRead => _of('cannot be read', '无法读取');
  String get rowsBefore => _of('Rows before', '前面的行');
  String get rowsAfter => _of('Rows after', '后面的行');
  String rowsOf(int first, int last, int all) =>
      _of('Rows $first–$last of $all', '第 $first–$last 行，共 $all 行');

  // Under the keys
  String cellsChosen(int n) => _of(n == 1 ? '1 cell' : '$n cells', '$n 格');
  String get chooseTo => _of('Choose to here', '选到…');
  String get tapLast => _of('Tap the last cell', '点最后一格');
  String get fillDown => _of('Fill down', '向下填充');
  String get pasteCells => _of('Paste', '粘贴');
  String get nothingCopied => _of('Nothing is copied.', '没有复制内容。');
  String get done => _of('Done', '完成');

  // What comes of it
  String get becomes => _of('What it becomes', '生成的内容');
  String day(int n) => _of('Day $n', '第 $n 天');
  String get nothingYet => _of('Fill in a row to see the plan here.', '填好一行，这里就会显示计划。');
  String get make => _of('Make the plan', '生成计划');
  String add(int n) => _of(n == 1 ? 'Add 1 exercise' : 'Add $n exercises', '添加 $n 个动作');
  String added(int n) => _of(n == 1 ? '1 exercise added.' : '$n exercises added.', '已添加 $n 个动作。');
  String made(String name) => _of('$name is in your plans.', '“$name”已加入你的计划。');

  // Print, calendar
  String get print => _of('Print or save as a page', '打印或存为网页');
  String get printSub => _of('Every week with its sets', '每一周的全部组次');
  String get toCalendar => _of('Put it in the calendar', '加入日历');
  String get notGiven => _of('The file could not be handed over.', '无法导出文件。');
  String get whichDate => _of('Which day will you train it?', '哪天练？');
}
