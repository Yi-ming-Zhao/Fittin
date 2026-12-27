/// The words of the exercise picker, in English and Simplified Chinese.
library;

import '../app/strings.dart';

extension ExerciseText on Strings {
  /// A string of the picker, or the app's string of [key] when it has none.
  String xs(String key, [Map<String, Object?> values = const {}]) {
    final own = (zh ? exerciseZh[key] : exerciseEn[key]) ?? exerciseEn[key];
    if (own == null) return t(key, values);
    return own.replaceAllMapped(RegExp(r'\{(\w+)\}'), (match) => '${values[match[1]]}');
  }

  /// `<key>1` when [n] is 1, else `<key>N`.
  String xn(String key, int n) => xs(n == 1 ? '${key}1' : '${key}N', {'n': n});
}

const exerciseEn = <String, String>{
  'all': 'All',
  'lately': 'Done lately',
  'more': 'All exercises',
  'searchHint': 'Search exercises',
  'none': 'No exercise like this. Type a name to make a new one.',
  'noneHere': 'Nothing here with this equipment.',
  'makeNew': 'New exercise “{name}”',
  'own': 'Your own',
  'add0': 'Choose exercises',
  'add1': 'Add 1 exercise',
  'addN': 'Add {n} exercises',
  'eqBarbell': 'Barbell',
  'eqDumbbell': 'Dumbbell',
  'eqKettlebell': 'Kettlebell',
  'eqCable': 'Cable',
  'eqMachine': 'Machine',
  'eqBodyweight': 'Bodyweight',
  'eqBand': 'Band',
  'eqMixed': 'Other',
};

const exerciseZh = <String, String>{
  'all': '全部',
  'lately': '最近练过',
  'more': '全部动作',
  'searchHint': '搜索动作',
  'none': '没有这个动作。输入名称可以新建。',
  'noneHere': '没有用这种器械的动作。',
  'makeNew': '新建动作“{name}”',
  'own': '自建',
  'add0': '选择动作',
  'add1': '添加 1 个动作',
  'addN': '添加 {n} 个动作',
  'eqBarbell': '杠铃',
  'eqDumbbell': '哑铃',
  'eqKettlebell': '壶铃',
  'eqCable': '绳索',
  'eqMachine': '器械',
  'eqBodyweight': '自重',
  'eqBand': '弹力带',
  'eqMixed': '其他',
};
