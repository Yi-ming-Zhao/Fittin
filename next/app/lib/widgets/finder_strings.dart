/// The words of the exercise finder, in English and Simplified Chinese.
library;

import '../app/strings.dart';

extension FinderText on Strings {
  String fs(String key, [Map<String, Object?> values = const {}]) {
    var text = (zh ? finderZh[key] : finderEn[key]) ?? finderEn[key] ?? t(key);
    for (final MapEntry(key: name, :value) in values.entries) {
      text = text.replaceAll('{$name}', '$value');
    }
    return text;
  }
}

const finderEn = <String, String>{
  'search': 'Name, muscle or equipment',
  'clear': 'Clear the search',
  'equipment': 'Equipment',
  'muscle': 'Muscle',
  'own': 'Yours',
  'allEquipment': 'All equipment',
  'allMuscles': 'All muscles',
  'chosen': 'Chosen',
  'lately': 'Done lately',
  'allByName': 'All by name',
  'found': 'Found',
  'noneHere': 'Nothing here',
  'noneCalled': 'Nothing found for “{name}”',
  'noneBody': 'Try another word, or fewer filters.',
  'addIt': 'Add it as your own',
  'addNamed': 'Add “{name}” as your own',
  'similar': 'Like this one',
  'errExercises': 'The exercises did not load',
};

const finderZh = <String, String>{
  'search': '名称、肌肉或器材',
  'clear': '清除搜索',
  'equipment': '器材',
  'muscle': '肌肉',
  'own': '自己添加',
  'allEquipment': '全部器材',
  'allMuscles': '全部肌肉',
  'chosen': '已选择',
  'lately': '最近做过',
  'allByName': '全部，按名称',
  'found': '找到',
  'noneHere': '这里没有动作',
  'noneCalled': '没有找到“{name}”',
  'noneBody': '换一个词，或减少筛选条件。',
  'addIt': '添加为自己的动作',
  'addNamed': '添加“{name}”为自己的动作',
  'similar': '类似的动作',
  'errExercises': '动作没有加载出来',
};
