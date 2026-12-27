/// The words of the private check-in, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import 'body_strings.dart';

class CheckInStrings {
  const CheckInStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get title => _('Private check-in', '私密日记');

  /// Large, on a small phone, its line would end inside "check-in": a word joiner forbids it.
  String get pageTitle => title.replaceFirst('-', '-\u2060');
  String get rowSub => _('Sleep, recovery, how you feel', '睡眠、恢复和身体感受');
  String get promise => _(
    'Everything is optional. Fittin does not sync it, puts it in no backup, and the AI never sees it.',
    '全部自愿填写。Fittin 不会同步，不会放进备份，AI 也看不到。',
  );
  String get errorTitle => _('The check-in could not be read', '无法读取日记');

  // ---- The day ----

  String day(Date day) =>
      BodyStrings(s)
          .day(DateTime(day.year, day.month, day.day, 12).millisecondsSinceEpoch.toDouble());
  String get dayBefore => _('The day before', '前一天');
  String get dayAfter => _('The day after', '后一天');
  String chooseDay(String day) => _('$day. Choose a day', '$day，选择日期');

  // ---- How it feels ----

  String get feel => _('How you feel', '身体感受');
  String get scale => _('1 poor · 5 great', '1 很差 · 5 很好');
  String get sleepQuality => _('Sleep quality', '睡眠质量');
  String get energy => _('Energy', '精力');
  String get recovery => _('Recovery', '恢复');
  String get discomfort => _('Discomfort', '不适');
  String get discomfortScale => _('0 none · 10 worst', '0 没有 · 10 最严重');
  String get where => _('Where?', '哪里不适？');
  String part(BodyPart part) => switch (part) {
    BodyPartShoulder() => _('Shoulder', '肩'),
    BodyPartBack() => _('Back', '背'),
    BodyPartElbow() => _('Elbow', '肘'),
    BodyPartHip() => _('Hip', '髋'),
    BodyPartKnee() => _('Knee', '膝'),
    _ => _('Other', '其他'),
  };
  String get trigger => _('What sets it off', '什么动作会引起');
  String get triggerHint => _('Deep squats, the last pull…', '深蹲、最后一次拉……');

  // ---- Numbers ----

  String get numbers => _('Sleep and heart', '睡眠与心率');
  String get sleep => _('Sleep', '睡眠时长');
  String get heartRate => _('Resting heart rate', '静息心率');
  String get hrv => _('Heart rate variability', '心率变异性');
  String get hours => _('h', '小时');
  String get beats => _('bpm', '次/分');
  String get source => _('Where is it from?', '数据来源');
  String get own => _('My estimate', '自己估计');
  String get device => _('From a device', '来自设备');
  String reading(double value, String unit) => '${number(value)}\u00a0$unit';
  String get add => _('Add', '添加');

  // ---- Private entries ----

  String get private => _('Only for you', '仅自己可见');
  String get privateNote => _(
    'This page never shows what you wrote, only that there is an entry.',
    '这一页不会显示内容，只显示有没有记录。',
  );
  String kind(PrivateKind kind) => switch (kind) {
    PrivateKindCycle() => _('Menstrual cycle', '月经周期'),
    PrivateKindPostpartum() => _('Postpartum', '产后'),
    PrivateKindMedication() => _('Medication', '用药'),
    _ => _('Supplements', '补剂'),
  };
  String get recorded => _('Recorded', '已记录');
  String get adultTitle => _('For adults only', '仅限成年人');
  String get adultBody => _(
    'Do you want to keep this entry? It is saved on this device. Fittin does not sync it, puts it in no backup and never shows it to the AI. You can delete it at any time.',
    '要记录这一项吗？它保存在这台设备上。Fittin 不会同步，不会放进备份，也不会给 AI 看。你可以随时删除。',
  );
  String get adultYes => _('I am an adult, keep it', '我已成年，同意记录');
  String get notNow => _('Not now', '暂不记录');
  String get words => _('Your note', '内容');

  // ---- Saving and deleting ----

  String get save => _('Save', '保存');
  String get delete => _('Delete', '删除');
  String get clear => _('Clear this day', '清除这一天');
  String get clearTitle => _('Clear this day?', '清除这一天？');
  String get clearBody => _(
    'Everything you entered for this day is deleted at once, also the private entries. It cannot be brought back.',
    '这一天填写的全部内容会立即删除，包括私密记录，无法恢复。',
  );
  String get keep => _('Keep it', '保留');

  String problem(CheckInProblem problem) => switch (problem) {
    CheckInProblemWords() => _('At most 240 characters.', '最多 240 个字符。'),
    CheckInProblemSleepHours() => _('More than 0 and at most 24 hours.', '应大于 0，最多 24 小时。'),
    CheckInProblemHeartRate() => _('More than 0 and at most 300 bpm.', '应大于 0，最多 300 次/分。'),
    CheckInProblemHrv() => _('More than 0 and at most 3,000 ms.', '应大于 0，最多 3,000 ms。'),
    _ => _('That value is not on the scale.', '这个数值超出范围。'),
  };
}
