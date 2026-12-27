/// The words for everything the library knows about an exercise, in English and Simplified
/// Chinese. Every screen that shows an exercise uses these.
library;

import '../app/strings.dart';
import '../bridge/core.dart';

/// In the order a lifter looks for them.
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

/// From the shoulders down, front before back.
const muscles = <Muscle>[
  MuscleChest(),
  MuscleAnteriorDeltoids(),
  MuscleLateralDeltoids(),
  MuscleRearDeltoids(),
  MuscleTriceps(),
  MuscleBiceps(),
  MuscleForearms(),
  MuscleRotatorCuff(),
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

const movements = <Movement>[
  MovementSquat(),
  MovementHinge(),
  MovementHorizontalPress(),
  MovementVerticalPress(),
  MovementHorizontalPull(),
  MovementVerticalPull(),
  MovementKneeDominant(),
  MovementHipExtension(),
  MovementOlympicLift(),
  MovementElbowFlexion(),
  MovementElbowExtension(),
  MovementHorizontalAdduction(),
  MovementShoulderAbduction(),
  MovementShoulderFlexion(),
  MovementShoulderExternalRotation(),
  MovementScapularElevation(),
  MovementCore(),
  MovementKneeFlexion(),
  MovementHipAbduction(),
  MovementHipAdduction(),
  MovementHipFlexion(),
  MovementAnklePlantarFlexion(),
  MovementAnkleDorsiflexion(),
  MovementWristFlexion(),
  MovementWristExtension(),
  MovementLocomotion(),
];

const loadMeanings = <LoadMeaning>[
  LoadMeaningTotalExternal(),
  LoadMeaningPerDumbbell(),
  LoadMeaningCableStack(),
  LoadMeaningMachineStack(),
  LoadMeaningBodyweight(),
  LoadMeaningBodyweightPlusExternal(),
  LoadMeaningBandResistance(),
];

const lateralities = <Laterality>[
  LateralityBilateral(),
  LateralityUnilateral(),
  LateralityAlternating(),
];

const grips = <Grip>[
  GripStandard(),
  GripPronated(),
  GripSupinated(),
  GripNeutral(),
  GripMixed(),
  GripHook(),
];

const positions = <Position>[
  PositionStanding(),
  PositionSeated(),
  PositionSupine(),
  PositionProne(),
  PositionIncline(),
  PositionDecline(),
  PositionHanging(),
  PositionKneeling(),
];

const measurements = <Measurement>[
  MeasurementRepetitions(),
  MeasurementDuration(),
  MeasurementDistance(),
];

const techniques = <Technique>[
  TechniquePaused(),
  TechniqueTempo(),
  TechniqueDeficit(),
  TechniqueElevated(),
  TechniquePartial(),
  TechniqueExplosive(),
  TechniqueIsometric(),
  TechniqueConstantTension(),
  TechniqueAssisted(),
  TechniqueDropSet(),
  TechniqueTwentyOne(),
];

const variations = <Variation>[
  VariationEzBar(),
  VariationTrapBar(),
  VariationSafetyBar(),
  VariationSmithMachine(),
  VariationLandmine(),
  VariationRings(),
  VariationSuspension(),
  VariationMedicineBall(),
  VariationSled(),
  VariationResistanceBand(),
];

/// A word of a newer core. `test/exercise_words_test.dart` fails until it has its own.
const _none = ('', '');

/// The words of the library in the language of the app.
extension ExerciseWords on Strings {
  String _in((String, String) words) => zh ? words.$2 : words.$1;

  /// Items of a list in a sentence: "Chest, triceps", "胸部、肱三头肌". In English only the
  /// first keeps its capital.
  String listed(Iterable<String> words) {
    if (zh) return words.join('、');
    var first = true;
    return words
        .map((word) {
          if (first) {
            first = false;
            return word;
          }
          return word.isEmpty ? word : '${word[0].toLowerCase()}${word.substring(1)}';
        })
        .join(', ');
  }

  String equipment(EquipmentKind? kind) => _in(switch (kind) {
    EquipmentKindBarbell() => ('Barbell', '杠铃'),
    EquipmentKindDumbbell() => ('Dumbbell', '哑铃'),
    EquipmentKindKettlebell() => ('Kettlebell', '壶铃'),
    EquipmentKindCable() => ('Cable', '绳索'),
    EquipmentKindMachine() => ('Machine', '器械'),
    EquipmentKindBodyweight() => ('Bodyweight', '自重'),
    EquipmentKindBand() => ('Band', '弹力带'),
    EquipmentKindMixed() || null => ('Other', '其他'),
    _ => _none,
  });

  String muscle(Muscle muscle) => _in(switch (muscle) {
    MuscleChest() => ('Chest', '胸部'),
    MuscleAnteriorDeltoids() => ('Front delts', '三角肌前束'),
    MuscleLateralDeltoids() => ('Side delts', '三角肌中束'),
    MuscleRearDeltoids() => ('Rear delts', '三角肌后束'),
    MuscleTriceps() => ('Triceps', '肱三头肌'),
    MuscleBiceps() => ('Biceps', '肱二头肌'),
    MuscleForearms() => ('Forearms', '前臂'),
    MuscleLats() => ('Lats', '背阔肌'),
    MuscleUpperBack() => ('Upper back', '上背'),
    MuscleLowerBack() => ('Lower back', '下背'),
    MuscleCore() => ('Core', '核心'),
    MuscleGlutes() => ('Glutes', '臀部'),
    MuscleQuadriceps() => ('Quads', '股四头肌'),
    MuscleHamstrings() => ('Hamstrings', '腘绳肌'),
    MuscleCalves() => ('Calves', '小腿'),
    MuscleAdductors() => ('Adductors', '大腿内侧'),
    MuscleRotatorCuff() => ('Rotator cuff', '肩袖'),
    MuscleHipFlexors() => ('Hip flexors', '髋屈肌'),
    MuscleTibialisAnterior() => ('Shins', '胫骨前肌'),
    _ => _none,
  });

  String musclesOf(Iterable<Muscle> of) => listed(of.map(muscle));

  String movement(Movement movement) => _in(switch (movement) {
    MovementSquat() => ('Squat', '深蹲'),
    MovementHinge() => ('Hip hinge', '髋铰链'),
    MovementHorizontalPress() => ('Horizontal press', '水平推'),
    MovementVerticalPress() => ('Overhead press', '垂直推'),
    MovementHorizontalPull() => ('Row', '水平拉'),
    MovementVerticalPull() => ('Vertical pull', '垂直拉'),
    MovementKneeDominant() => ('Lunge or leg press', '弓步或腿举'),
    MovementHipExtension() => ('Hip extension', '伸髋'),
    MovementElbowFlexion() => ('Curl', '屈肘'),
    MovementElbowExtension() => ('Elbow extension', '伸肘'),
    MovementShoulderAbduction() => ('Side raise', '肩外展'),
    MovementShoulderExternalRotation() => ('Shoulder rotation', '肩外旋'),
    MovementLocomotion() => ('Carry, walk or drag', '行走或搬运'),
    MovementCore() => ('Core', '核心'),
    MovementKneeFlexion() => ('Leg curl', '屈膝'),
    MovementHipAbduction() => ('Leg out', '髋外展'),
    MovementHipAdduction() => ('Leg in', '髋内收'),
    MovementHipFlexion() => ('Leg raise', '屈髋'),
    MovementAnklePlantarFlexion() => ('Calf raise', '提踵'),
    MovementAnkleDorsiflexion() => ('Toe raise', '勾脚尖'),
    MovementWristFlexion() => ('Wrist curl', '屈腕'),
    MovementWristExtension() => ('Reverse wrist curl', '伸腕'),
    MovementShoulderFlexion() => ('Front raise', '肩前屈'),
    MovementHorizontalAdduction() => ('Fly', '夹胸'),
    MovementScapularElevation() => ('Shrug', '耸肩'),
    MovementOlympicLift() => ('Olympic lift', '奥林匹克举'),
    _ => _none,
  });

  /// What the number on a set means.
  String loadMeaning(LoadMeaning load) => _in(switch (load) {
    LoadMeaningTotalExternal() => ('Whole weight, with the bar', '总重量，含杠铃杆'),
    LoadMeaningPerDumbbell() => ('Weight in one hand', '单手重量'),
    LoadMeaningCableStack() => ('Weight on the cable', '绳索配重'),
    LoadMeaningMachineStack() => ('Weight on the machine', '器械配重'),
    LoadMeaningBodyweight() => ('Bodyweight only', '只用自重'),
    LoadMeaningBodyweightPlusExternal() => ('Added to bodyweight', '自重之外加的重量'),
    LoadMeaningBandResistance() => ('Band', '弹力带阻力'),
    _ => _none,
  });

  String variation(Variation variation) => _in(switch (variation) {
    VariationTrapBar() => ('Trap bar', '六角杠'),
    VariationSmithMachine() => ('Smith machine', '史密斯机'),
    VariationEzBar() => ('EZ bar', '曲杆'),
    VariationSafetyBar() => ('Safety bar', '安全深蹲杠'),
    VariationLandmine() => ('Landmine', '地雷管'),
    VariationRings() => ('Rings', '吊环'),
    VariationSuspension() => ('Suspension straps', '悬挂带'),
    VariationMedicineBall() => ('Medicine ball', '药球'),
    VariationSled() => ('Sled', '雪橇'),
    VariationResistanceBand() => ('With a band', '加弹力带'),
    _ => _none,
  });

  String laterality(Laterality laterality) => _in(switch (laterality) {
    LateralityBilateral() => ('Both sides', '双侧'),
    LateralityUnilateral() => ('One side', '单侧'),
    LateralityAlternating() => ('In turn', '交替'),
    _ => _none,
  });

  String grip(Grip grip) => _in(switch (grip) {
    GripStandard() => ('Usual', '常规'),
    GripPronated() => ('Overhand', '正握'),
    GripSupinated() => ('Underhand', '反握'),
    GripNeutral() => ('Palms facing', '对握'),
    GripMixed() => ('Mixed', '正反握'),
    GripHook() => ('Hook', '锁握'),
    _ => _none,
  });

  String position(Position position) => _in(switch (position) {
    PositionStanding() => ('Standing', '站姿'),
    PositionSeated() => ('Seated', '坐姿'),
    PositionSupine() => ('On the back', '仰卧'),
    PositionProne() => ('Face down', '俯卧'),
    PositionIncline() => ('Incline', '上斜'),
    PositionDecline() => ('Decline', '下斜'),
    PositionHanging() => ('Hanging', '悬垂'),
    PositionKneeling() => ('Kneeling', '跪姿'),
    _ => _none,
  });

  String measurement(Measurement measurement) => _in(switch (measurement) {
    MeasurementRepetitions() => ('Reps', '次数'),
    MeasurementDuration() => ('Time', '时间'),
    MeasurementDistance() => ('Distance', '距离'),
    _ => _none,
  });

  String technique(Technique technique) => _in(switch (technique) {
    TechniquePaused() => ('Paused', '停顿'),
    TechniqueTempo() => ('Slow tempo', '慢节奏'),
    TechniqueDropSet() => ('Drop set', '递减组'),
    TechniqueTwentyOne() => ('21s', '21 次法'),
    TechniqueAssisted() => ('Assisted', '辅助'),
    TechniqueExplosive() => ('Explosive', '爆发'),
    TechniqueIsometric() => ('Hold', '静力保持'),
    TechniquePartial() => ('Partial range', '半程'),
    TechniqueDeficit() => ('Deficit', '加大行程'),
    TechniqueElevated() => ('Raised', '垫高'),
    TechniqueConstantTension() => ('Constant tension', '持续张力'),
    _ => _none,
  });

  /// Why an exercise cannot be saved.
  String exerciseProblem(ExerciseProblem problem) => _in(switch (problem) {
    ExerciseProblemNoName() => ('Give it a name in one language', '请至少填写一种语言的名称'),
    ExerciseProblemName() => ('A name has at most 80 characters', '名称最多 80 个字'),
    ExerciseProblemStep() => ('The step is more than 0 and at most 25', '步长要大于 0，最多 25'),
    ExerciseProblemNoMuscle() => ('Choose a muscle it trains first of all', '请选择一个主要训练的肌肉'),
    ExerciseProblemMuscleTwice() => ('A muscle is chosen twice', '有肌肉被重复选择'),
    ExerciseProblemTechniques() => ('At most 6 details', '细节最多选 6 个'),
    ExerciseProblemTags() => ('At most 20 tags of 32 characters', '最多 20 个标签，每个 32 字以内'),
    _ => _none,
  });
}
