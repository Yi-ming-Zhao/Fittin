/// The words of the body page, in English and Simplified Chinese.
library;

import '../../app/format.dart';
import '../../app/strings.dart';
import '../../bridge/core.dart';

class BodyStrings {
  const BodyStrings(this.s);

  final Strings s;

  String _(String en, String zh) => s.zh ? zh : en;

  String get eyebrow => _('Body & cardio', '身体与有氧');
  String get body => _('Body', '身体');
  String get cardio => _('Cardio', '有氧');

  // ---- Weight ----

  String get bodyweight => _('Bodyweight', '体重');
  String get weighIn => _('Weigh in', '记录体重');
  String get all => _('All', '全部');
  String get firstTitle => _('Step on the scale', '先称一次体重');
  String get firstBody => _(
    'One number on most mornings is enough. The 7-day average shows where your weight goes.',
    '大多数早晨记一个数字就够了。7 日均值会告诉你体重的走向。',
  );
  String get oneMore => _('The chart begins with your second weigh-in.', '第二次记录后就会出现曲线。');
  String get average => _('7-day average', '7 日均值');
  String averageOf(String value) => _('average $value', '均值 $value');
  String get noAverage => _('Needs 2 days', '需要 2 天的数据');
  String get weekChange => _('Against last week', '与上周相比');
  String get dots => _('Each day', '每天');
  String get errorTitle => _('Your measurements could not be read', '无法读取测量记录');
  String get errorBody => _('Nothing is lost. Try again.', '数据没有丢失，请重试。');

  /// "Today", "Yesterday", or the date.
  String day(double ms) {
    final day = at(ms), now = DateTime.now();
    bool same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
    if (same(day, now)) return _('Today', '今天');
    if (same(day, DateTime(now.year, now.month, now.day - 1))) return _('Yesterday', '昨天');
    return dateText(s, ms);
  }

  /// "Today, 07:12".
  String dayTime(double ms) => '${day(ms)}${s.zh ? ' ' : ', '}${timeText(ms)}';

  /// "since yesterday", "since 18 Dec".
  String since(double ms) {
    final text = day(ms);
    if (text == _('Today', '今天')) return _('since the last one', '较上一次');
    if (text == _('Yesterday', '昨天')) return _('since yesterday', '较昨天');
    final date = shortDateText(s, at(ms));
    return _('since $date', '较 $date');
  }

  String sinceShort(double ms) => shortDateText(s, at(ms));

  static const ranges = <int?>[30, 90, 365, null];
  String range(int? days) => switch (days) {
    30 => _('30 d', '30 天'),
    90 => _('90 d', '90 天'),
    365 => _('1 y', '1 年'),
    _ => all,
  };
  String chart(String what, String from, String fromDate, String to, String toDate) =>
      _('$what from $from on $fromDate to $to on $toDate', '$what：$fromDate $from，$toDate $to');
  String get noneInRange => _('Nothing in these days', '这段时间没有记录');

  // ---- Body fat and waist ----

  String get bodyFat => _('Body fat', '体脂率');
  String get waist => _('Waist', '腰围');
  String get add => _('Add', '添加');
  String get measure => _('Measure', '测量');
  String lengthUnit(LengthUnit unit) => unit is LengthUnitCm ? 'cm' : 'in';

  // ---- The sheets ----

  String last(String weight, String day) => _('Last $weight · $day', '上次 $weight · $day');
  String get save => _('Save', '保存');
  String get more => _('Body fat, waist, note, date', '体脂率、腰围、备注、日期');
  String get newTitle => _('Measurement', '测量');
  String get when => _('When', '时间');
  String get note => _('Note', '备注');
  String get noteHint => _('Fasted, after travel…', '空腹、出差后……');
  String get delete => _('Delete', '删除');
  String get deleted => _('Deleted', '已删除');
  String savedWeight(String weight) => _('$weight saved', '已记录 $weight');

  String problem(MeasurementProblem problem, {required bool kg}) => switch (problem) {
    MeasurementProblemEmpty() => _('Enter at least one value.', '至少填写一项。'),
    MeasurementProblemWeight() =>
      kg
          ? _('A bodyweight is from 20 to 500 kg.', '体重应在 20 到 500 kg 之间。')
          : _('A bodyweight is from 44.1 to 1,102 lb.', '体重应在 44.1 到 1,102 lb 之间。'),
    MeasurementProblemBodyFat() => _('Body fat is from 1 to 75%.', '体脂率应在 1% 到 75% 之间。'),
    MeasurementProblemWaist() =>
      kg
          ? _('A waist is from 30 to 250 cm.', '腰围应在 30 到 250 cm 之间。')
          : _('A waist is from 11.9 to 98.4 in.', '腰围应在 11.9 到 98.4 in 之间。'),
    MeasurementProblemNote() => _('A note has at most 500 characters.', '备注最多 500 个字符。'),
    _ => _('That time has not come yet.', '这个时间还没有到。'),
  };

  // ---- The log ----

  String get logTitle => _('Weigh-ins', '体重记录');
  String logCount(int n) => _('$n entr${n == 1 ? 'y' : 'ies'}', '$n 条');

  // ---- Photos ----

  String get photos => _('Progress photos', '进度照片');
  String get addPhoto => _('Add photo', '添加照片');
  String get photosEmpty => _('See what the scale cannot show', '看见体重秤看不到的变化');
  String get photosEmptyBody => _(
    'One photo every few weeks, same place and light. They stay on this device.',
    '每隔几周在同样的位置和光线下拍一张。照片只保存在这台设备上。',
  );
  String get photosOne => _(
    'Take the next one in a few weeks, in the same place and light, to compare.',
    '几周后在同样的位置和光线下再拍一张，就可以对比。',
  );
  String get camera => _('Take a photo', '拍照');
  String get gallery => _('Choose from your photos', '从相册选择');
  String get useBefore => _('Use as before', '设为之前');
  String get useAfter => _('Use as after', '设为之后');
  String get whenTaken => _('When was it taken?', '这张照片是哪天拍的？');
  String get drag => _('Drag to compare', '拖动对比');
  String get photoDelete => _('Delete this photo?', '删除这张照片？');
  String get photoDeleteBody =>
      _('It is deleted from this device and cannot be brought back.', '它会从这台设备上删除，无法恢复。');
  String get photoGone => _('This photo is no longer on this device.', '这张照片已不在这台设备上。');
  String get photoFailed => _('The photo could not be saved. Try again.', '照片无法保存，请重试。');
  String get cameraDenied => _(
    'Fittin may not use the camera. You can allow it in the system settings.',
    'Fittin 无法使用相机。你可以在系统设置中允许。',
  );
  String get photosDenied => _(
    'Fittin may not open your photos. You can allow it in the system settings.',
    'Fittin 无法打开相册。你可以在系统设置中允许。',
  );
  String get onlyHere => _('Only on this device', '仅保存在这台设备上');

  /// "10 weeks apart".
  String apart(int days) {
    if (days < 14) return _('$days day${days == 1 ? '' : 's'} apart', '相隔 $days 天');
    final weeks = (days / 7).round();
    return _('$weeks weeks apart', '相隔 $weeks 周');
  }
}
