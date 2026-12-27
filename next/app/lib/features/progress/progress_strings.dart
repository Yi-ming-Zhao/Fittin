/// The words of the progress pages, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';
import '../../widgets/exercise_words.dart';
import '../../widgets/set_words.dart';

class ProgressStrings {
  const ProgressStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  // ---- Small words used on every page ----

  /// "23 Dec", with the year when it is not this one.
  String day(DateTime day) {
    if (day.year == DateTime.now().year) return shortDateText(s, day);
    return s.zh ? '${day.year}年${day.month}月${day.day}日' : '${shortDateText(s, day)} ${day.year}';
  }

  String dayOf(double at_) => day(at(at_));

  /// "150 × 3 @9", "BW × 8" without a weight, "45 s".
  String done(DoneSet done, {bool timed = false}) {
    if (timed || done.weight != null) return shortDone(done, timed: timed);
    return '${_('BW', '自重')} ${shortDone(done)}';
  }

  String workouts(int n) => _('$n workout${n == 1 ? '' : 's'}', '$n 次训练');
  String days(int n) => _('$n day${n == 1 ? '' : 's'}', '$n 天');
  String sets(int n) => _('$n set${n == 1 ? '' : 's'}', '$n 组');
  String setsHalf(double n) => _('${number1(n)} set${n == 1 ? '' : 's'}', '${number1(n)} 组');
  String hardSets(int n) => _('$n hard set${n == 1 ? '' : 's'}', '$n 组有效组');
  String get in30 => _('in 30 days', '近 30 天');
  String get in30Short => _('30 d', '30 天');
  String get openWorkout => _('Open the workout', '查看这次训练');
  String get failedTitle => _('This page could not be read', '无法读取这一页');
  String get failedBody => _('Your workouts are safe. Try again.', '你的训练记录没有丢失，请重试。');
  String get noDate => _('Never done', '还没练过');

  // ---- The PR tab ----

  String get eyebrow => _('Progress', '进步');
  String get title => _('Records', '力量纪录');
  String get calendar => _('Calendar', '日历');
  String get estimated => _('Estimated 1RM', '估算 1RM');
  String get lifted => _('Lifted 1RM', '实测 1RM');
  String get totalEstimated => _('Squat + bench + deadlift', '深蹲 + 卧推 + 硬拉');
  String get totalLifted => _('Your best singles together', '三大项实测之和');
  String get emptyTitle => _('Your records start here', '纪录从这里开始');
  String get emptyBody => _(
    'Finish a workout, and this page shows what you can lift, how it grows and where the work goes.',
    '完成一次训练后，这里会显示你的力量水平、进步曲线和训练量。',
  );
  String get toToday => _('Go to Today', '去今天');
  String get noEstimate => _('No estimate yet', '暂无估算');
  String get noSingle => _('No single yet', '还没有单次');
  String asOf(String day) => _('as of $day', '截至 $day');
  String details(String lift) => _('More about $lift', '$lift详情');
  String get detailsShort => _('Details', '详情');
  String lastWorkouts(int n) => _('Last $n workouts', '最近 $n 次');
  String singlesOf(int n) => _('$n heaviest single${n == 1 ? '' : 's'}', '$n 次单次最佳');
  String get chartEmpty => _(
    'No weight for 1 to 12 reps yet, so there is nothing to estimate from.',
    '还没有 1–12 次的负重组，暂时无法估算。',
  );
  String noSingles(String? heaviest) => _(
    'Only a single is a real 1RM, and there is none yet.'
        '${heaviest == null ? '' : ' Heaviest so far: $heaviest.'}',
    '只有做 1 次的重量才是真正的 1RM，目前还没有。${heaviest == null ? '' : '目前最重：$heaviest。'}',
  );
  String from(String set, String day) => _('From $set on $day', '来自 $day 的 $set');
  String chartLabel(String lift, int n) =>
      _('$lift, $n workouts. Swipe up or down to go through them.', '$lift，$n 次训练。上下滑动逐个查看。');

  String get milestones => _('Milestones', '里程碑');
  String get viewAll => _('View all', '查看全部');
  String unread(int n) => _('$n new', '$n 条新纪录');
  String get toRecords => _('All records', '查看全部纪录');
  String get noMilestones =>
      _('From the second workout on, every new best stands here.', '从第二次训练开始，每个新的最佳都会显示在这里。');
  String get otherLifts => _('Other lifts', '其他动作');
  String allLifts(int n) => _('All $n lifts', '全部 $n 个动作');
  String get training => _('Your training', '训练情况');
  String get volume => _('Volume', '训练量');
  String volumeSub(int sets, String volume) =>
      _('This week $sets hard sets, $volume', '本周 $sets 组有效组，$volume');
  String get volumeNone => _('Nothing this week yet', '本周还没有训练');
  String get muscles => _('Muscles', '肌肉');
  String musclesSub(String muscle, String sets) =>
      _('Most in 7 days: ${muscle.toLowerCase()}, $sets', '近 7 天最多：$muscle，$sets');
  String get musclesNone => _('No hard sets in 7 days', '近 7 天没有有效组');
  String calendarSub(int days) => _('${this.days(days)} in the last 30', '近 30 天练了 $days 天');
  String get log => _('Training log', '训练日志');

  // ---- Milestones ----

  /// "Bench" for the bench press, where a card or a chip is narrow.
  String shortName(ExerciseName exercise) => switch (exercise.id) {
    'squat' => group(const LiftGroupSquat()),
    'bench_press' => group(const LiftGroupBench()),
    'deadlift' => group(const LiftGroupDeadlift()),
    _ => exercise.name,
  };

  String milestoneTitle(Milestone m) => switch (m.kind) {
    RecordKindEstimatedMax(:final e1rm) => '${m.exercise.name} e1RM ${estimateText(e1rm)}',
    _ => '${m.exercise.name} ${done(DoneSet(weight: m.set.done.weight, reps: m.set.done.reps))}',
  };

  String milestoneSub(Milestone m) => switch (m.kind) {
    RecordKindEstimatedMax(:final before) => _(
      'From ${done(m.set.done)}, before ${estimateText(before)}',
      '来自 ${done(m.set.done)}，之前 ${estimateText(before)}',
    ),
    RecordKindWeight(:final before) =>
      m.set.done.reps == 1
          ? _('Heaviest ever, before ${weightText(before)}', '史上最重，之前 ${weightText(before)}')
          : _(
              'Heaviest for ${m.set.done.reps} reps, before ${weightText(before)}',
              '${m.set.done.reps} 次最重，之前 ${weightText(before)}',
            ),
    _ => '',
  };

  String get newMark => _('New', '新');
  String get allTypes => _('All', '全部');
  String get typeEstimated => _('Estimated', '估算');
  String get typeLifted => _('Lifted', '实测');
  String get anyTime => _('All time', '全部时间');
  String lastDays(int n) => _(n == 365 ? 'Last year' : 'Last $n days', n == 365 ? '近一年' : '近 $n 天');
  String get anyLift => _('All lifts', '全部动作');
  String get filterLift => _('Lift', '动作');
  String get filterTime => _('Time', '时间');
  String get milestonesEmptyTitle => _('No milestones here', '这里还没有里程碑');
  String get milestonesEmptyBody => _(
    'A milestone is an estimate or a weight better than all before it. The first workout only says where you start.',
    '超过以往所有成绩的估算值或重量就是里程碑。第一次训练只作为起点。',
  );
  String get showAll => _('Show all', '显示全部');
  String milestonesOf(int n) => _('$n milestone${n == 1 ? '' : 's'}', '$n 个里程碑');
  String get milestonesHelp => _('Milestones are kept for your main lifts.', '里程碑只统计你的主要动作。');

  // ---- Stalled ----

  String get stalled => _('Stalled', '停滞');
  String stalledTitle(String lift) => _('$lift has stalled', '$lift停滞了');
  String awayTitle(String lift) => _('No $lift lately', '最近没练$lift');
  String stuckReason({
    required String best,
    required String bestDay,
    required int sessions,
    required int days,
    required String since,
  }) => _(
    'No new best since $bestDay ($best). ${workouts(sessions)} in ${this.days(days)} since then, the best at $since.',
    '自 $bestDay（$best）以来没有新的最佳。之后 $days 天练了 $sessions 次，最好是 $since。',
  );
  String awayReason(int days, String day) =>
      _('Last done on $day, ${this.days(days)} ago.', '上次练是 $day，已经过去 $days 天。');

  // ---- One lift ----

  String get liftEyebrow => _('Lift', '动作');
  String get e1rmNow => _('Estimated 1RM', '估算 1RM');
  String get bestOf30 => _('best of the last 30 days', '近 30 天最佳');
  String bestUpTo(String day) => _('best of the 30 days up to $day', '截至 $day 的 30 天内最佳');
  String get nothingToEstimate =>
      _('An estimate needs a weight for 1 to 12 reps.', '需要 1–12 次的负重组才能估算。');
  String get bestSingle => _('Best single', '最佳单次');
  String get bestSet => _('Best set', '最佳组');
  String get heaviestSet => _('Heaviest', '最重');
  String get times => _('Workouts', '训练次数');
  String sinceDay(String day) => _('last $day', '最近 $day');
  String get strength => _('Strength over time', '力量曲线');
  String get range3m => _('3 months', '3 个月');
  String get range1y => _('1 year', '1 年');
  String get rangeAll => _('All', '全部');
  String rm(int n) => '${n}RM';
  String get linesHelp => _(
    'What you can lift for 1, 3 and 5 reps, from the best set of each workout.',
    '按每次训练的最佳组估算 1、3、5 次能做的重量。',
  );
  String get repRecords => _('Rep records', '次数纪录');
  String get colReps => _('Reps', '次数');
  String get colBest => _('Best lifted', '最佳实测');
  String get colNow => _('Now, about', '现在约');
  String get coveredHelp => _(
    'Grey: you have lifted as much for more reps. “Now, about” is estimated from what you did in the last 30 days.',
    '灰色：你用同样或更重的重量做过更多次。“现在约”根据近 30 天的训练估算。',
  );
  String get history => _('Workouts with it', '训练记录');
  String showMore(int n) => _('Show all $n', '显示全部 $n 次');
  String get volumeWord => _('volume', '训练量');

  // ---- Where an estimate comes from ----

  String get whyTitle => _('Where it comes from', '这个数字怎么来的');
  String whySingle(String weight) => _(
    'You lifted $weight once, so that is your max that day. Nothing is estimated.',
    '你做了 1 次 $weight，这就是当天的 1RM，不需要估算。',
  );
  String whyChart(int reps, String rpe, String share, String weight, String max) => _(
    '$reps reps at RPE $rpe are $share% of your max (RPE chart). $weight ÷ $share% = $max.',
    '根据 RPE 表，RPE $rpe 做 $reps 次相当于最大重量的 $share%。$weight ÷ $share% = $max。',
  );
  String whyFormula(int reps, String formula, String weight, String max) => _(
    'This set has no RPE, so it counts as one with nothing left. For $weight × $reps, $formula says $max.',
    '这一组没有填 RPE，按力竭计算。$formula 公式由 $weight × $reps 得出 $max。',
  );
  String get rounded =>
      _('Shown to the nearest half kilogram or pound.', '显示时取最接近的 0.5 kg 或 1 lb。');
  String get monthBefore => _('The 30 days before', '再往前 30 天');
  String get noneBefore => _('Nothing to compare with', '没有可比较的数据');
  String bestOfN(int n) => _('Best of ${workouts(n)}', '$n 次训练中最佳');

  // ---- The formula ----

  String get formula => _('Formula', '计算公式');
  String get formulaTitle => _('How to estimate a 1RM', '如何估算 1RM');
  String get formulaBody => _(
    'Only for sets without an RPE. With an RPE, the RPE chart is used, and a single is its own max. '
        'Whatever you choose is used everywhere in the app.',
    '只用于没有填 RPE 的组。填了 RPE 就用 RPE 表，只做 1 次的重量就是最大重量。你选的公式会用于整个应用。',
  );
  String formulaName(Formula formula) => switch (formula) {
    FormulaBrzycki() => 'Brzycki',
    FormulaLanders() => 'Landers',
    FormulaLombardi() => 'Lombardi',
    FormulaMayhew() => 'Mayhew',
    FormulaOconner() => 'O’Conner',
    FormulaWathan() => 'Wathan',
    _ => 'Epley',
  };
  String formulaHelp(Formula formula) => switch (formula) {
    FormulaBrzycki() => _(
      'A little lower than Epley. Good up to 10 reps.',
      '比 Epley 略低，适合 10 次以内。',
    ),
    FormulaLanders() => _('Close to Brzycki.', '与 Brzycki 接近。'),
    FormulaLombardi() => _('Higher for 2 or 3 reps, lower for many.', '2–3 次时偏高，次数多时偏低。'),
    FormulaMayhew() => _('Made from bench press tests.', '根据卧推测试得出。'),
    FormulaOconner() => _('The most careful one.', '最保守。'),
    FormulaWathan() => _('Close to Epley, a little higher from 5 reps on.', '与 Epley 接近，5 次以上略高。'),
    _ => _('The usual one: 3.3% more for each rep.', '最常用：每多 1 次加 3.3%。'),
  };

  // ---- Volume ----

  String get allKinds => _('All', '全部');
  String get strengthKind => _('Strength', '力量');
  String get cardio => _('Cardio', '有氧');
  String get time => _('Time', '时间');
  String get distance => _('Distance', '距离');
  String get activities => _('Activities', '次数');
  String activitiesOf(int n) => _('$n ${n == 1 ? 'activity' : 'activities'}', '$n 次');
  String get earlierWeek => _('Earlier week', '上一周');
  String get laterWeek => _('Later week', '下一周');
  String get dayByDay => _('Day by day', '每天');
  String get cardioEmptyTitle => _('No cardio yet', '还没有有氧记录');
  String get cardioEmptyBody =>
      _('Record or enter an activity on the Body page.', '在“身体”页记录或手动输入一次有氧。');
  String get noCardioThisWeek => _('No cardio in this week.', '这一周没有有氧。');
  String get bothEmptyBody => _(
    'Finish a workout or an activity to see how much you do in a week.',
    '完成一次训练或有氧后，就能看到每周的量。',
  );
  String get byWeek => _('Weeks', '自然周');
  String get byPlan => _('Plan weeks', '计划周');
  String group(LiftGroup? group) => switch (group) {
    LiftGroupSquat() => _('Squat', '深蹲'),
    LiftGroupBench() => _('Bench', '卧推'),
    LiftGroupDeadlift() => _('Deadlift', '硬拉'),
    LiftGroupOther() => _('Other', '其他'),
    _ => _('All', '全部'),
  };

  /// "8–14 Dec", "29 Nov – 5 Dec", "12月8日–14日".
  String span(Date first, Date last) {
    final a = DateTime(first.year, first.month, first.day);
    final b = DateTime(last.year, last.month, last.day);
    if (a == b) return day(a);
    final year = b.year == DateTime.now().year;
    if (a.month == b.month && a.year == b.year) {
      if (s.zh) return '${year ? '' : '${b.year}年'}${b.month}月${a.day}日–${b.day}日';
      return '${a.day}–${day(b)}';
    }
    return s.zh ? '${day(a)}–${day(b)}' : '${day(a)} – ${day(b)}';
  }

  /// "22 Dec", "12/22": under a bar.
  String dayMonth(Date date) => s.zh
      ? '${date.month}/${date.day}'
      : shortDateText(s, DateTime(date.year, date.month, date.day));
  String get thisWeek => _('This week', '本周');
  String planWeek(int n) => _('Week $n', '第 $n 周');
  String planWeekShort(int n) => _('W$n', '$n周');
  String get hardSetsWord => _('Hard sets', '有效组');
  String setsWord(int n) => _(n == 1 ? 'set' : 'sets', '组');
  String get tonnage => _('Tonnage', '总容量');
  String get madeOf => _('What it is made of', '组成');
  String get nothingThisWeek => _('Nothing done in this week.', '这一周没有训练。');
  String get nothingOfGroup => _('None of these in this week.', '这一周没有这类动作。');
  String get volumeHelp => _(
    'A hard set is a work set at RPE 6 or more, or without an RPE. Squat, bench and deadlift '
        'count every exercise that moves the same way: a front squat is a squat.',
    '有效组是 RPE 6 以上或没有填 RPE 的正式组。深蹲、卧推、硬拉包含动作模式相同的所有动作，比如前蹲也算深蹲。',
  );
  String get volumeEmptyTitle => _('No volume yet', '还没有训练量');
  String get volumeEmptyBody =>
      _('Finish a workout to see how much you do in a week.', '完成一次训练后，就能看到每周的训练量。');
  String get planEmpty => _('No workout of your program yet.', '当前计划还没有训练记录。');
  String kind(WeekKind kind) => switch (kind) {
    WeekKindDeload() => _('Deload', '减载'),
    WeekKindTaper() => _('Taper', '赛前减量'),
    WeekKindTest() => _('Test', '测试'),
    _ => '',
  };

  // ---- Muscles ----

  String get week7 => _('7 days', '7 天');
  String get weeks4 => _('28 days', '28 天');
  String get front => _('Front', '正面');
  String get back => _('Back', '背面');
  String get side => _('Side', '侧面');
  String get allViews => _('All three views', '返回三视图');
  String get less => _('Less', '少');
  String get more => _('More', '多');
  String get tapMuscle => _('Tap a muscle to see what trained it.', '点一块肌肉，看看哪些动作练到了它。');
  String muscle(Muscle muscle) => s.muscle(muscle);

  /// "4.5": sets counted by halves.
  String count(double sets) => number1(sets);
  String get setsUnit => _('sets', '组');
  String get byMuscle => _('Hard sets by muscle', '各肌肉的有效组');
  String get perWeek => _('all · a week', '合计 · 每周');
  String inDays(int days) => _('in $days days', '近 $days 天');
  String aWeek(String sets) => _('$sets a week', '每周 $sets');
  String get trainedBy => _('Trained by', '练到它的动作');
  String countsFull(int n) => _('$n × 1, trains it first', '$n × 1，主要练它');
  String countsHalf(int n) => _('$n × ½, trains it too', '$n × ½，也会练到');
  String get notTrained => _('No hard set in these days.', '这段时间没有有效组。');
  String get musclesHelp => _(
    'A hard set counts 1 for the muscles an exercise trains first, and ½ for those it trains too.',
    '一组有效组，对动作主要锻炼的肌肉算 1 组，对也会练到的肌肉算 ½ 组。',
  );
  String unknownSets(int n) => _(
    '${sets(n)} of exercises whose muscles nobody knows ${n == 1 ? 'is' : 'are'} not here.',
    '有 $n 组动作不知道练哪里，没有计入。',
  );
  String get musclesEmptyTitle => _('Nothing in these days', '这段时间没有训练');
  String get musclesEmptyBody =>
      _('Hard sets show here as soon as a workout is finished.', '完成训练后，这里会显示有效组。');

  // ---- Calendar ----

  String get month => _('Month', '月');
  String get weeks8 => _('8 weeks', '8 周');
  String get plan => _('Plan', '计划');
  String get today => _('Today', '今天');
  String monthSum(int workouts, String volume) => '${this.workouts(workouts)} · $volume';
  String get restDay => _('A day off.', '休息日。');
  String get restWeek => _('No workout in this week.', '这一周没有训练。');
  String get shadeHelp =>
      _('The stronger the colour, the more tonnage that day.', '颜色越深，当天的总容量越大。');
  String get markHelp => _('A dot in the corner is cardio.', '右上角的圆点表示有氧。');
  String get calendarEmptyTitle => _('No workouts yet', '还没有训练记录');
  String get calendarEmptyBody => _('The days you train are marked here.', '训练过的日子会标在这里。');
  String fromDay(String day) => _('from $day', '$day起');
  String trained(int days) => _('$days of 7', '7 天练 $days 天');
  String dayLabel(String day, int workouts, int cardio) => [
    day,
    if (workouts > 0) this.workouts(workouts),
    if (cardio > 0) cardioTimes(cardio),
  ].join(', ');
  String cardioTimes(int n) => _('$n × cardio', '$n 次有氧');

  // ---- All lifts ----

  String get listTitle => _('All lifts', '全部动作');
  String get mainLifts => _('Main lifts', '主要动作');
  String get listHelp => _(
    'The number is the best estimate of the last 30 days, and the change is against the 30 days before. Grey: not done for longer.',
    '数字是近 30 天的最佳估算，变化与再往前 30 天相比。灰色：更久没有练。',
  );
  String get done30 => _('Workouts done', '完成训练');
  String get trainedDays => _('Days trained', '训练天数');
  String get volume30 => _('Tonnage', '总容量');
  String get mostImproved => _('Most improved', '进步最大');
  String get allTime => _('in all', '总计');
  String get none => '—';
  String single(String weight) => _('single $weight', '单次 $weight');
}
