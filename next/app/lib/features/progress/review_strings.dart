/// The words of the lifter's own review, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import 'progress_strings.dart';

class ReviewStrings {
  const ReviewStrings(this.s);

  final Strings s;

  ProgressStrings get w => ProgressStrings(s);

  String _(String en, String zh) => s.zh ? zh : en;

  String get title => _('Review', '复盘');
  String get sub => _('Compare weeks, check sets', '对比不同时段，检查每一组');
  String get compare => _('Compare', '对比');
  String get intensity => _('Intensity', '强度');
  String get queue => _('To check', '待检查');

  // ---- Days and exercise ----

  String get week1 => _('1 week', '1 周');
  String get weeks4 => _('4 weeks', '4 周');
  String get weeks12 => _('12 weeks', '12 周');
  String get otherDays => _('Other days', '其他日期');
  String get exercise => _('Exercise', '动作');
  String get all => _('All exercises', '全部动作');
  String get choose => _('Choose', '选择');
  String get setup => _('Setup', '器械设置');
  String get anySetup => _('Any setup', '全部设置');
  String setupName(String name) => name.isEmpty ? _('None named', '未填写') : name;
  String get noExercises => _('No sets in these days or the days before.', '这段时间和之前一段时间都没有训练组。');

  // ---- Compare ----

  String get now => _('Now', '本期');
  String get before => _('Before', '之前');
  String get workouts => _('Workouts', '训练');
  String get workSets => _('Work sets', '正式组');
  String get hardSets => _('Hard sets', '高强度组');
  String get rated => _('Rated sets', '有强度记录的组');
  String get volume => _('Tonnage', '总容量');
  String ratedOf(int rated, int all) => _('$rated of $all', '$rated / $all');
  String get compareHelp => _(
    'Tap a number to see its sets. Hard here means RPE 8 or more, or 2 reps left or fewer; the volume page counts from RPE 6. A set without RPE or reps left is not rated: it may have been hard too.',
    '点数字查看对应的组。这里的高强度组指 RPE 8 以上，或剩余次数不超过 2 次；训练量页面从 RPE 6 算起。没有填 RPE 或剩余次数的组不作判断，它可能同样很重。',
  );
  String get noSets => _('No sets', '没有训练组');

  // ---- A set ----

  String setNumber(int n) => _('Set $n', '第 $n 组');
  String get notRated => _('not rated', '未记录强度');
  String get hard => _('hard', '高强度');

  /// What the lifter saw in a set, in short words.
  List<String> observed(Observed one) => [
    if (one.left case final left?) _('$left left', '剩余 $left 次'),
    ?switch (one.outcome) {
      OutcomeMissed() => _('missed reps', '次数不足'),
      OutcomeFailed() => _('failed', '失败'),
      OutcomeAssisted() => _('with help', '有辅助'),
      OutcomePartial() => _('partial', '半程'),
      _ => null,
    },
    if (one.standardMet == false) _('standard not met', '未达标准'),
    if (one.setup.isNotEmpty) one.setup,
  ];

  // ---- Intensity ----

  String get max => _('Measured max', '实测最大重量');
  String get enterMax => _('Enter', '填写');
  String get maxNote => _('Only for this page. Nothing else changes.', '只用于本页，不会影响其他内容。');
  String get atLeast => _('Count reps from', '统计不低于');
  String repsFrom(String percent) => _('Reps ≥ $percent%', '≥ $percent% 次数');
  String get inol => 'INOL';
  String get intensityStart => _(
    'Choose an exercise and enter a max you lifted. Each set is shown as a share of it.',
    '选择动作并填写实测的最大重量，每一组都会按它的百分比显示。',
  );
  String get intensityHelp => _(
    'INOL adds up reps ÷ (100 − percent of the max). A set that is left out says why.',
    'INOL 是每组“次数 ÷（100 − 最大重量的百分比）”之和。未计入的组会说明原因。',
  );
  String leftOut(LeftOut why) => switch (why) {
    LeftOutNoWeight() => _('not in INOL: no weight', '未计入 INOL：没有重量'),
    LeftOutNotComparable() => _('not in INOL: not a full, clean set', '未计入 INOL：不是独立完成的标准组'),
    LeftOutDrops() => _('not in INOL: drops followed', '未计入 INOL：后接递减组'),
    LeftOutAtMax() => _('not in INOL: at the max or above', '未计入 INOL：达到或超过最大重量'),
    _ => _('not in INOL', '未计入 INOL'),
  };

  // ---- The queue ----

  String filter(QueueFilter show, int n) => switch (show) {
    QueueFilterDeviations() => _('Not as planned $n', '与计划不同 $n'),
    QueueFilterNotes() => _('With notes $n', '有备注 $n'),
    _ => _('All $n', '全部 $n'),
  };
  String get queueHelp => _(
    'Work sets of the last 90 days that went another way than planned, or have a note. A set that is changed later comes back.',
    '近 90 天里与计划不同或写了备注的正式组。之后修改过的组会重新出现。',
  );
  String newest(int shown, int all) => _('The newest $shown of $all', '最近 $shown 组，共 $all 组');
  String get queueEmpty => _('Nothing to check', '没有待检查的组');
  String planned(PlannedAim aim) {
    final reps = repsText(s, aim.reps);
    final what = aim.weight == null ? reps : '${number(aim.weight!.value)} × $reps';
    // A set never breaks inside.
    return _('Planned $what', '计划 $what').replaceAll(' ', '\u00a0');
  }

  String get notDone => _('Not done', '未完成');
  String get mark => _('Mark as checked', '标为已检查');
  String markAll(int n) => _('Mark all $n as checked', '全部 $n 组标为已检查');
  String get markAllAsk => _('Mark them all?', '全部标为已检查？');
  String markAllBody(int n) => _(
    '${w.sets(n)} will leave this list. The workouts stay as they are.',
    '$n 组会从列表中移除，训练记录保持不变。',
  );
  String get keep => _('Keep them', '先保留');
}
