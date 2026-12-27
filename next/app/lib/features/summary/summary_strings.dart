/// The words of the summary, in English and Simplified Chinese; [SummaryText.su] falls
/// back to the app's strings.
library;

import '../../app/strings.dart';

extension SummaryText on Strings {
  String su(String key, [Map<String, Object?> values = const {}]) {
    final own = zh ? summaryZh[key] : summaryEn[key];
    if (own == null) return t(key, values);
    return own.replaceAllMapped(RegExp(r'\{(\w+)\}'), (match) {
      final value = values[match[1]];
      return value == null ? match[0]! : '$value';
    });
  }

  String sun(String key, int n, [Map<String, Object?> values = const {}]) =>
      su(n == 1 ? '${key}1' : '${key}N', {'n': n, ...values});
}

const summaryEn = <String, String>{
  'complete': 'Workout complete',
  'volume': 'Volume',
  'sets': 'Sets',
  'topE1rm': 'Top e1RM',
  'nextTime': 'Next time {to}',
  'nextSame': 'Stays at {to}',
  'stageMove': '{from} → {to}',
  'maxMove': '{kind} {from} → {to}',
  'maxFirst': '{kind} {to}',
  'weekDone': 'Week done',
  'weekDoneSub': 'The next one starts.',
  'programDone': 'Program done',
  'programDoneSub': 'Every week is finished.',
  'questions': 'Your call',
  'exercises': 'Exercises',
  'colSet': 'Set',
  'colDone': 'Weight × reps',
  'colRpe': 'RPE',
  'colE1rm': 'e1RM',
  'bestSet': 'Best set',
  'leftOut1': '1 set left out: {list}.',
  'leftOutN': '{n} sets left out: {list}.',
  'putAway': 'Delete workout',
  'putAwaySub': 'It moves to Discarded and is kept there for 30 days.',
  'putAwayQ': 'Delete this workout?',
  'putAwayBody': 'It goes to Discarded and is kept there for 30 days. You can restore it.',
  'putAwayYes': 'Delete',
  'deleteRelease': 'Delete and train it again',
  'deleteReleaseSub': 'The day is open again in your program.',
  'deleteOnly': 'Delete only',
  'deleteOnlySub': 'Your program stays where it is, with the loads it has now.',
  'when': 'Change date and time',
  'whenSub': 'For a workout that was entered later.',
  'whenTitle': 'When was this workout?',
  'whenHelp': 'It keeps its length: the end moves with the start.',
  'whenFuture': 'That is still to come. Choose an earlier time.',
  'whenSave': 'Move the workout',
  'whenKeepSub': 'The workout is moved; the program goes on with the loads it has now.',
  'whenMoved': 'Moved to {day}',
  'hourUnit': 'h',
  'hourLess': 'An hour earlier',
  'hourMore': 'An hour later',
  'minuteUnit': 'min',
  'minuteLess': 'Five minutes earlier',
  'minuteMore': 'Five minutes later',
  'deleted': 'Workout moved to Discarded',
  'openAgain': 'Back to the workout',
  'doneButton': 'Done',
  'note': 'Note',
  'failedTitle': 'The workout could not be opened',
  'failedBody': 'Nothing was lost. Try again.',
  'bw': 'BW',
};

const summaryZh = <String, String>{
  'complete': '训练完成',
  'volume': '总容量',
  'sets': '组数',
  'topE1rm': '最高 e1RM',
  'nextTime': '下次 {to}',
  'nextSame': '保持 {to}',
  'stageMove': '{from} → {to}',
  'maxMove': '{kind} {from} → {to}',
  'maxFirst': '{kind} {to}',
  'weekDone': '本周完成',
  'weekDoneSub': '接下来进入下一周。',
  'programDone': '计划完成',
  'programDoneSub': '所有周次都完成了。',
  'questions': '由你决定',
  'exercises': '动作',
  'colSet': '组',
  'colDone': '重量 × 次数',
  'colRpe': 'RPE',
  'colE1rm': 'e1RM',
  'bestSet': '最佳组',
  'leftOut1': '有 1 组没有做：{list}。',
  'leftOutN': '有 {n} 组没有做：{list}。',
  'putAway': '删除训练',
  'putAwaySub': '移到“已放弃”，保留 30 天。',
  'putAwayQ': '删除这次训练？',
  'putAwayBody': '它会移到“已放弃”并保留 30 天，期间可以恢复。',
  'putAwayYes': '删除',
  'deleteRelease': '删除并重练这一天',
  'deleteReleaseSub': '计划里的这一天会重新开放。',
  'deleteOnly': '只删除记录',
  'deleteOnlySub': '计划进度和现在的重量都不变。',
  'when': '修改日期和时间',
  'whenSub': '适合事后补录的训练。',
  'whenTitle': '这次训练是什么时候？',
  'whenHelp': '训练时长不变，结束时间会一起移动。',
  'whenFuture': '这个时间还没到，请选更早的时间。',
  'whenSave': '移动训练',
  'whenKeepSub': '训练会被移动，计划继续使用现在的重量。',
  'whenMoved': '已移到 {day}',
  'hourUnit': '时',
  'hourLess': '早一小时',
  'hourMore': '晚一小时',
  'minuteUnit': '分',
  'minuteLess': '早五分钟',
  'minuteMore': '晚五分钟',
  'deleted': '训练已移到“已放弃”',
  'openAgain': '回到训练',
  'doneButton': '完成',
  'note': '备注',
  'failedTitle': '无法打开这次训练',
  'failedBody': '数据没有丢失，请重试。',
  'bw': '自重',
};
