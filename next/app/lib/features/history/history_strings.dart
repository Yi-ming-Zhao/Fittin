/// The words of History and of the workouts put away, in English and Simplified Chinese.
library;

import '../../app/strings.dart';
import '../../widgets/workout_strings.dart';

class HistoryStrings {
  const HistoryStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get eyebrow => _('Training log', '训练日志');
  String get title => s.t('history');
  String sessions(int n) => _('$n session${n == 1 ? '' : 's'}', '$n 次');
  String get emptyTitle => _('No workouts yet', '还没有训练记录');
  String get emptyBody => _('Your finished workouts appear here.', '完成的训练会显示在这里。');
  String get errorTitle => _('History could not be read', '无法读取历史记录');
  String get errorBody => _('Your workouts are safe. Try again.', '你的训练记录没有丢失，请重试。');
  String get calendar => _('Calendar', '日历');
  String get more => _('More', '更多');
  String get end => _('That is everything.', '已显示全部记录。');

  String get putAway => WorkoutStrings(s).putAway;
  String get putAwaySub => _(
    'Workouts you discarded are kept for 30 days. A restored one opens again where you left it.',
    '放弃的训练会保留 30 天。恢复后可以从中断处继续。',
  );
  String get putAwayMenu => _('Discarded workouts, kept 30 days', '放弃的训练，保留 30 天');
  String get putAwayEmpty => _('Nothing put away', '没有放弃的训练');
  String get putAwayEmptyBody =>
      _('A workout you discard waits here for 30 days.', '放弃的训练会在这里保留 30 天。');
  String daysLeft(int n) => _('$n day${n == 1 ? '' : 's'} left', '还剩 $n 天');
}
