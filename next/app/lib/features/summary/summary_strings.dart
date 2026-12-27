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
  'deleted': 'Workout moved to Discarded',
  'openAgain': 'Back to the workout',
  'doneButton': 'Done',
  'note': 'Note',
  'records': 'New records',
  'recordMax': 'Highest e1RM: {to}, before {from}',
  'recordReps': 'Most weight for {reps} reps, before {from}',
  'recordOne': 'Heaviest single, before {from}',
  'recordTag': 'New record',
  'share': 'Share',
  'shareTitle': 'Share this workout',
  'sharePreview': 'The picture of this workout',
  'sharePicture': 'Share the picture',
  'savePicture': 'Save the picture',
  'copyText': 'Copy as text',
  'shareCopied': 'Copied',
  'shareFailed': 'The picture could not be made',
  'shareMore': '{n} more exercises',
  'setsDone1': '1 set',
  'setsDoneN': '{n} sets',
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
  'deleted': '训练已移到“已放弃”',
  'openAgain': '回到训练',
  'doneButton': '完成',
  'note': '备注',
  'records': '新纪录',
  'recordMax': '最高 e1RM：{to}，之前 {from}',
  'recordReps': '{reps} 次的最大重量，之前 {from}',
  'recordOne': '最重的单次，之前 {from}',
  'recordTag': '新纪录',
  'share': '分享',
  'shareTitle': '分享这次训练',
  'sharePreview': '这次训练的图片',
  'sharePicture': '分享图片',
  'savePicture': '保存图片',
  'copyText': '复制为文字',
  'shareCopied': '已复制',
  'shareFailed': '图片没有生成',
  'shareMore': '还有 {n} 个动作',
  'setsDone1': '1 组',
  'setsDoneN': '{n} 组',
  'failedTitle': '无法打开这次训练',
  'failedBody': '数据没有丢失，请重试。',
  'bw': '自重',
};
