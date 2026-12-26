//! The words an exercise is described with, and what each is called. The search looks for
//! these too, so "chest" and "胸" find what trains the chest.

use fittin_core::Kind;
use serde::{Deserialize, Serialize};

/// An enum of words, each with its English and Chinese name.
macro_rules! words {
    ($(#[$doc:meta])* $name:ident {
        $($(#[$about:meta])* $word:ident = $english:literal / $chinese:literal,)+
    }) => {
        $(#[$doc])*
        #[derive(
            Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize,
        )]
        #[serde(rename_all = "camelCase")]
        pub enum $name {
            $($(#[$about])* $word,)+
        }

        impl $name {
            pub const ALL: &[Self] = &[$(Self::$word,)+];

            /// Its name in English and in Chinese.
            pub fn labels(self) -> [&'static str; 2] {
                match self {
                    $(Self::$word => [$english, $chinese],)+
                }
            }
        }
    };
}

words! {
    /// The pattern of the movement.
    Movement {
        Squat = "squat" / "蹲",
        Hinge = "hinge" / "髋关节铰链",
        HorizontalPress = "horizontal press" / "水平推",
        VerticalPress = "vertical press" / "垂直推",
        HorizontalPull = "horizontal pull" / "水平拉",
        VerticalPull = "vertical pull" / "垂直拉",
        KneeDominant = "knee dominant" / "膝主导",
        HipExtension = "hip extension" / "伸髋",
        ElbowFlexion = "elbow flexion" / "屈肘",
        ElbowExtension = "elbow extension" / "伸肘",
        ShoulderAbduction = "shoulder abduction" / "肩外展",
        ShoulderExternalRotation = "shoulder external rotation" / "肩外旋",
        Locomotion = "locomotion" / "移动",
        Core = "core" / "核心",
        KneeFlexion = "knee flexion" / "屈膝",
        HipAbduction = "hip abduction" / "髋外展",
        HipAdduction = "hip adduction" / "髋内收",
        HipFlexion = "hip flexion" / "屈髋",
        AnklePlantarFlexion = "ankle plantar flexion" / "踝跖屈",
        AnkleDorsiflexion = "ankle dorsiflexion" / "踝背屈",
        WristFlexion = "wrist flexion" / "屈腕",
        WristExtension = "wrist extension" / "伸腕",
        ShoulderFlexion = "shoulder flexion" / "肩屈曲",
        HorizontalAdduction = "horizontal adduction" / "肩水平内收",
        ScapularElevation = "scapular elevation" / "肩胛上提",
        OlympicLift = "olympic lift" / "奥林匹克举重",
    }
}

words! {
    Muscle {
        Chest = "chest" / "胸",
        AnteriorDeltoids = "anterior deltoids" / "三角肌前束",
        LateralDeltoids = "lateral deltoids" / "三角肌中束",
        RearDeltoids = "rear deltoids" / "三角肌后束",
        Triceps = "triceps" / "肱三头肌",
        Biceps = "biceps" / "肱二头肌",
        Forearms = "forearms" / "前臂",
        Lats = "lats" / "背阔肌",
        UpperBack = "upper back" / "上背",
        LowerBack = "lower back" / "下背",
        Core = "core" / "核心",
        Glutes = "glutes" / "臀肌",
        Quadriceps = "quadriceps" / "股四头肌",
        Hamstrings = "hamstrings" / "腘绳肌",
        Calves = "calves" / "小腿",
        Adductors = "adductors" / "内收肌",
        RotatorCuff = "rotator cuff" / "肩袖肌群",
        HipFlexors = "hip flexors" / "髋屈肌群",
        TibialisAnterior = "tibialis anterior" / "胫骨前肌",
    }
}

words! {
    /// What the number on a set of the exercise means.
    LoadMeaning {
        /// All of the weight, with the bar.
        TotalExternal = "total weight" / "外部总重",
        /// The weight in one hand.
        PerDumbbell = "per dumbbell" / "单只哑铃",
        CableStack = "cable stack" / "绳索配重",
        MachineStack = "machine stack" / "器械配重",
        Bodyweight = "bodyweight" / "自重",
        /// What is added to the lifter's own weight.
        BodyweightPlusExternal = "bodyweight plus weight" / "自重加负重",
        BandResistance = "band resistance" / "弹力带阻力",
    }
}

words! {
    /// A special piece of equipment, next to the kind it belongs to.
    Variation {
        TrapBar = "trap bar" / "六角杠",
        SmithMachine = "smith machine" / "史密斯机",
        EzBar = "ez bar" / "曲杆",
        SafetyBar = "safety bar" / "安全杠",
        Landmine = "landmine" / "地雷架",
        Rings = "rings" / "吊环",
        Suspension = "suspension" / "悬吊带",
        MedicineBall = "medicine ball" / "药球",
        Sled = "sled" / "雪橇",
        ResistanceBand = "resistance band" / "弹力带",
    }
}

words! {
    #[derive(Default)]
    Laterality {
        #[default]
        Bilateral = "bilateral" / "双侧",
        Unilateral = "unilateral" / "单侧",
        Alternating = "alternating" / "交替",
    }
}

words! {
    #[derive(Default)]
    Grip {
        #[default]
        Standard = "standard grip" / "常规握法",
        Pronated = "pronated" / "正握",
        Supinated = "supinated" / "反握",
        Neutral = "neutral grip" / "中立握",
        Mixed = "mixed grip" / "正反握",
        Hook = "hook grip" / "锁握",
    }
}

words! {
    #[derive(Default)]
    Position {
        #[default]
        Standing = "standing" / "站姿",
        Seated = "seated" / "坐姿",
        Supine = "supine" / "仰卧",
        Prone = "prone" / "俯卧",
        Incline = "incline" / "上斜",
        Decline = "decline" / "下斜",
        Hanging = "hanging" / "悬垂",
        Kneeling = "kneeling" / "跪姿",
    }
}

words! {
    /// What is counted.
    #[derive(Default)]
    Measurement {
        #[default]
        Repetitions = "repetitions" / "次数",
        Duration = "duration" / "计时",
        Distance = "distance" / "距离",
    }
}

words! {
    Technique {
        Paused = "paused" / "暂停",
        Tempo = "tempo" / "节奏控制",
        DropSet = "drop set" / "递减组",
        TwentyOne = "twenty one" / "21 次分段",
        Assisted = "assisted" / "辅助",
        Explosive = "explosive" / "爆发",
        Isometric = "isometric" / "等长保持",
        Partial = "partial" / "部分幅度",
        Deficit = "deficit" / "站高位",
        Elevated = "elevated" / "垫高",
        ConstantTension = "constant tension" / "持续张力",
    }
}

/// The name of a kind of equipment in English and in Chinese.
pub fn kind_labels(kind: Kind) -> [&'static str; 2] {
    match kind {
        Kind::Barbell => ["barbell", "杠铃"],
        Kind::Dumbbell => ["dumbbell", "哑铃"],
        Kind::Kettlebell => ["kettlebell", "壶铃"],
        Kind::Cable => ["cable", "绳索"],
        Kind::Machine => ["machine", "器械"],
        Kind::Bodyweight => ["bodyweight", "自重"],
        Kind::Band => ["band", "弹力带"],
        Kind::Mixed => ["mixed", "混合"],
    }
}
