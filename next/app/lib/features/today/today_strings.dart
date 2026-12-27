/// The words of Today, in English and Simplified Chinese.
library;

import '../../app/strings.dart';
import '../../widgets/workout_strings.dart';

class TodayStrings {
  const TodayStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String greeting(DateTime now, String? name) {
    final part = now.hour >= 5 && now.hour < 12
        ? _('Good morning', '早上好')
        : now.hour >= 12 && now.hour < 18
        ? _('Good afternoon', '下午好')
        : _('Good evening', '晚上好');
    return name == null || name.isEmpty ? part : '$part${s.zh ? '，' : ', '}$name';
  }

  String get sharePlan => _('Share plan', '分享计划');

  // The hero card.
  String get nextSession => _('Next session', '下一次训练');
  String get chosenSession => _('Chosen session', '已选训练');
  String get inProgress => _('In progress', '训练进行中');
  String week(int n) => _('Week $n', '第 $n 周');
  String day(int n) => _('Day $n', '第 $n 天');
  String dayOf(int n, int all) => _('Day $n of $all', '第 $n 天，共 $all 天');
  String about(int minutes) => _('≈ $minutes min', '约 $minutes 分钟');
  String exercises(int n) => _('$n exercise${n == 1 ? '' : 's'}', '$n 个动作');
  String more(int n) => _('+ $n more', '还有 $n 个动作');
  String sets(int n) => _('$n set${n == 1 ? '' : 's'}', '$n 组');
  String upTo(String sets) => _('up to $sets', '最多 $sets');

  /// The button of the trophy: milestones that were not looked at.
  String get newMilestones => _('New milestones', '新里程碑');

  String get start => _('Start workout', '开始训练');
  String get startAgain => _('Do it again', '再练一次');
  String get doneThisWeek => _('Done this week', '本周已完成');
  String get resume => _('Resume workout', '继续训练');
  String resumeSets(int done, int all) => _('Resume · $done of $all sets', '继续 · 已完成 $done/$all 组');
  String startedAt(String time) => _('Started $time', '$time 开始');
  String get enterMax => _('Enter max', '填写最大重量');
  String get fromTopSet => _('From top set', '按顶组计算');
  String get whyWeight => _('why this weight', '查看重量依据');
  String get dayPlan => _('The whole session', '完整安排');

  String get noPlan => _('No active plan', '没有进行中的计划');
  String get noPlanTitle => _('Choose a training plan', '选择训练计划');
  String get noPlanBody => _(
    'Pick a plan from the library and your next workout shows up here, with every weight worked out.',
    '从计划库选择一个计划，下一次训练和每组重量就会显示在这里。',
  );
  String get programDone => _('Program finished', '计划已完成');
  String get programDoneBody =>
      _('Every week is done. Choose what comes next, or run it again.', '所有周次都已完成。选择下一个计划，或再来一轮。');
  String get browse => _('Browse plans', '浏览计划');
  String get freeTraining => WorkoutStrings(s).freeTraining;
  String get cardio => _('Record cardio', '记录有氧');
  String get coming => _('Coming in 2.0', '2.0 即将推出');
  String get cardioComing => _('Cardio recording is still being built for 2.0.', '有氧记录正在为 2.0 开发。');

  String get dayFailed => _('The weights could not be read.', '无法读取这天的重量。');

  // Choosing the day.
  String get chooseDay => _("Choose today's workout", '选择今天的训练');
  String get chooseDaySub =>
      _('Any order works. The days you leave stay open this week.', '顺序不限，没练的训练日会留在本周。');
  String get next => _('Next', '下一个');
  String fromWeek(int n) => _('From week $n', '第 $n 周留下的');
  String get trainNow => _('Train it now', '现在练');
  String get leaveOut => _('Leave it out', '不练了');
  String skipDay(String name) => _('Skip $name this week', '本周跳过$name');
  String skipTitle(String name) => _('Skip $name?', '跳过$name？');
  String get skipBody => _(
    'The week goes on without it. Nothing is recorded, and no weight goes up or down.',
    '本周继续下一次训练。不留记录，重量也不变。',
  );
  String get skipYes => _('Skip', '跳过');
  String skipped(String name) => _('$name skipped', '已跳过$name');
  String get leaveTitle => _('Leave this workout out?', '不再练这一次？');
  String get leaveBody =>
      _('It will not be offered again. Your plan goes on as it is.', '以后不再提示，计划照常进行。');
  String get done => _('Done', '已完成');

  // The two stat cards.
  String get cycle => _('Cycle', '周期');
  String get thisWeek => _('This week', '本周');
  String weekOf(int n, int all) => _('Week $n of $all', '第 $n 周，共 $all 周');
  String round(int n) => _('Round $n', '第 $n 轮');
  String get days30 => _('in 30 days', '30 天内');
  String get days30Short => _('30 d', '30 天');
  String sessions(int n) => _('$n session${n == 1 ? '' : 's'}', '$n 次训练');
  String get nextLift => _('next lift', '下一个动作');

  // Below them.
  String get recent => _('Recent', '最近');
  String get history => s.t('history');
  String get noRecent => _('Your finished workouts appear here.', '完成的训练会显示在这里。');
  String get quick => _('Also', '其他');
  String get maxes => _('Your maxes', '你的最大重量');
  String maxesMissing(int n) => _('$n to enter', '$n 项待填写');
  String get maxesSub => _('The weights of your plan come from these.', '计划中的重量由这些数值计算。');
}
