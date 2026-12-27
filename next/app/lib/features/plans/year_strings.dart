/// The words of the plan of the year, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import 'plans_strings.dart';

extension YearText on Strings {
  String ys(String key, [Map<String, Object?> values = const {}]) {
    final text = (zh ? _zh[key] : _en[key]) ?? _en[key];
    if (text == null) return ps(key, values);
    return text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (match) => '${values[match[1]]}');
  }

  /// `<key>1` when [n] is 1, else `<key>N`.
  String yn(String key, int n) => ys(n == 1 ? '${key}1' : '${key}N', {'n': n});

  String yearProblem(YearProblem problem) => ys(switch (problem) {
    YearProblemName() => 'pName',
    YearProblemOverlap() => 'pOverlap',
    YearProblemPast() => 'pPast',
    YearProblemNumber() => 'pNumber',
    _ => 'pUnreadable',
  });

  /// "21 Dec", with its year when that is not the year of [today].
  String yearDay(Date date, Date today) {
    final text = shortDateText(this, DateTime(date.year, date.month, date.day));
    if (date.year == today.year) return text;
    return zh ? '${date.year}年$text' : '$text ${date.year}';
  }

  /// "21 Dec – 4 Jan 2027".
  String yearSpan(Date first, Date last, Date today) =>
      first == last ? yearDay(first, today) : '${yearDay(first, today)} – ${yearDay(last, today)}';
}

const _en = <String, String>{
  'planYear': 'Plan the year',
  'planYearSub': 'Put this and other plans on dates',
  'yearTitle': 'Your year',
  'yearSays': 'Dates only: no weight changes, and nothing is marked as trained.',
  'emptyTitle': 'Nothing on dates yet',
  'emptyBody': 'Lay your plans one after the other, with days to recover between them.',
  'badTitle': 'This calendar cannot be read',
  'badBody': 'It may be from a newer version of the app. It is kept as it is.',
  'errYear': 'Your year could not be loaded',
  'errYearBody': 'Nothing was lost. Try again.',
  'phases': 'Phases',
  'addPhase': 'Add a phase',
  'addRecovery': 'Add days to recover',
  'now': 'Now',
  'over': 'Over',
  'days1': '1 day',
  'daysN': '{n} days',
  'sessions1': '1 session',
  'sessionsN': '{n} sessions',
  'nextSession': 'Next: {name}, {date}',
  'daySession': 'training',
  'dayPhase': 'no training',
  'moveStart': 'Move the start',
  'moveStartSub': 'Every later phase moves as much',
  'moveEnd': 'Move the last day',
  'moveEndSub': 'Or the day of a test; its sessions from today move too',
  'rename': 'Rename',
  'remove': 'Remove',
  'removeSub': 'Only its dates; your workouts stay',
  'removeBody': 'Its dates are taken out. Your workouts and your plan stay.',
  'content': 'What you train',
  'noSessions': 'Days without sessions',
  'noSessionsSub': 'A holiday, or training you do not plan here',
  'name': 'Name',
  'recovery': 'Recovery',
  'firstDay': 'First day',
  'lastDay': 'Last day',
  'weeks': 'Weeks of the plan',
  'every': 'A session every',
  'length': 'Length',
  'weekUnit1': 'week',
  'weekUnitN': 'weeks',
  'dayUnit1': 'day',
  'dayUnitN': 'days',
  'becomes': 'It will be',
  'alsoMoves': 'Also moves',
  'was': 'was {span}',
  'save': 'Save',
  'add': 'Add to the year',
  'pName': 'Give it a name of up to 80 characters.',
  'pOverlap': 'Another phase already has one of these days.',
  'pPast': 'What is past cannot be moved, and nothing can start before today.',
  'pNumber': 'That is too long, too short or too many sessions.',
  'pUnreadable': 'The calendar cannot be read, so it is not changed.',
};

const _zh = <String, String>{
  'planYear': '安排全年',
  'planYearSub': '把计划放到日期上',
  'yearTitle': '全年安排',
  'yearSays': '只安排日期：不改重量，也不会记为已练。',
  'emptyTitle': '还没有安排日期',
  'emptyBody': '把计划一个接一个排好，中间留出恢复的日子。',
  'badTitle': '无法读取这份日历',
  'badBody': '它可能来自更新版本的应用。内容会原样保留。',
  'errYear': '无法载入全年安排',
  'errYearBody': '没有丢失数据，请重试。',
  'phases': '阶段',
  'addPhase': '添加阶段',
  'addRecovery': '添加恢复日',
  'now': '进行中',
  'over': '已结束',
  'days1': '1 天',
  'daysN': '{n} 天',
  'sessions1': '1 次训练',
  'sessionsN': '{n} 次训练',
  'nextSession': '下一次：{name}，{date}',
  'daySession': '有训练',
  'dayPhase': '没有训练',
  'moveStart': '移动开始日',
  'moveStartSub': '后面的阶段一起移动',
  'moveEnd': '移动最后一天',
  'moveEndSub': '也可以是测试日；今天起的训练一起移动',
  'rename': '重命名',
  'remove': '移除',
  'removeSub': '只去掉日期，训练记录不变',
  'removeBody': '只去掉它的日期。训练记录和计划都不变。',
  'content': '练什么',
  'noSessions': '没有训练的日子',
  'noSessionsSub': '假期，或不在这里安排的训练',
  'name': '名称',
  'recovery': '恢复',
  'firstDay': '第一天',
  'lastDay': '最后一天',
  'weeks': '计划的周数',
  'every': '训练间隔',
  'length': '长度',
  'weekUnit1': '周',
  'weekUnitN': '周',
  'dayUnit1': '天',
  'dayUnitN': '天',
  'becomes': '结果',
  'alsoMoves': '一起移动',
  'was': '原为 {span}',
  'save': '保存',
  'add': '加入全年安排',
  'pName': '请填写名称，最多 80 个字符。',
  'pOverlap': '其中有一天已属于另一个阶段。',
  'pPast': '过去的不能移动，也不能从今天以前开始。',
  'pNumber': '时间太长、太短，或训练次数太多。',
  'pUnreadable': '无法读取日历，所以没有改动。',
};
