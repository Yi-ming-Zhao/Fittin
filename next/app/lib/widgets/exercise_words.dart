/// The words for what an exercise is done with and what it trains, in both languages.
library;

import '../app/strings.dart';
import '../bridge/core.dart';

/// In the order they are offered: what a lifter uses most comes first.
const equipmentKinds = <EquipmentKind>[
  EquipmentKindBarbell(),
  EquipmentKindDumbbell(),
  EquipmentKindMachine(),
  EquipmentKindCable(),
  EquipmentKindBodyweight(),
  EquipmentKindKettlebell(),
  EquipmentKindBand(),
  EquipmentKindMixed(),
];

/// From the top of the body down.
const muscles = <Muscle>[
  MuscleChest(),
  MuscleAnteriorDeltoids(),
  MuscleLateralDeltoids(),
  MuscleRearDeltoids(),
  MuscleRotatorCuff(),
  MuscleTriceps(),
  MuscleBiceps(),
  MuscleForearms(),
  MuscleLats(),
  MuscleUpperBack(),
  MuscleLowerBack(),
  MuscleCore(),
  MuscleGlutes(),
  MuscleQuadriceps(),
  MuscleHamstrings(),
  MuscleAdductors(),
  MuscleHipFlexors(),
  MuscleCalves(),
  MuscleTibialisAnterior(),
];

String equipmentText(Strings s, EquipmentKind kind) {
  final (en, zh) = switch (kind) {
    EquipmentKindBarbell() => ('Barbell', '杠铃'),
    EquipmentKindDumbbell() => ('Dumbbell', '哑铃'),
    EquipmentKindKettlebell() => ('Kettlebell', '壶铃'),
    EquipmentKindCable() => ('Cable', '绳索'),
    EquipmentKindMachine() => ('Machine', '器械'),
    EquipmentKindBodyweight() => ('Bodyweight', '自重'),
    EquipmentKindBand() => ('Band', '弹力带'),
    _ => ('Other', '其他'),
  };
  return s.zh ? zh : en;
}

String muscleText(Strings s, Muscle muscle) {
  final (en, zh) = switch (muscle) {
    MuscleChest() => ('Chest', '胸'),
    MuscleAnteriorDeltoids() => ('Front shoulder', '肩前束'),
    MuscleLateralDeltoids() => ('Side shoulder', '肩中束'),
    MuscleRearDeltoids() => ('Rear shoulder', '肩后束'),
    MuscleTriceps() => ('Triceps', '肱三头肌'),
    MuscleBiceps() => ('Biceps', '肱二头肌'),
    MuscleForearms() => ('Forearms', '前臂'),
    MuscleLats() => ('Lats', '背阔肌'),
    MuscleUpperBack() => ('Upper back', '上背'),
    MuscleLowerBack() => ('Lower back', '下背'),
    MuscleCore() => ('Core', '核心'),
    MuscleGlutes() => ('Glutes', '臀'),
    MuscleQuadriceps() => ('Quads', '股四头肌'),
    MuscleHamstrings() => ('Hamstrings', '腘绳肌'),
    MuscleCalves() => ('Calves', '小腿'),
    MuscleAdductors() => ('Inner thigh', '大腿内侧'),
    MuscleRotatorCuff() => ('Rotator cuff', '肩袖'),
    MuscleHipFlexors() => ('Hip flexors', '髋屈肌'),
    MuscleTibialisAnterior() => ('Shins', '胫骨前肌'),
    _ => ('', ''),
  };
  return s.zh ? zh : en;
}

/// "Barbell · Chest, triceps": what is under the name of an exercise.
String exerciseAbout(Strings s, ExerciseCard card) {
  final muscles = [for (final muscle in card.muscles.take(3)) muscleText(s, muscle)];
  final trained = muscles.join(s.zh ? '、' : ', ').toLowerCase();
  final equipment = card.equipment == null ? null : equipmentText(s, card.equipment!);
  if (trained.isEmpty) return equipment ?? '';
  return equipment == null ? sentence(trained) : '$equipment · $trained';
}

String sentence(String words) => words[0].toUpperCase() + words.substring(1);
