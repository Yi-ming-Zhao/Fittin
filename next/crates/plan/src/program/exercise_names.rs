//! The exercise names of the built-in plans that 1.x wrote in one language only, in
//! both. The Chinese ones are those of the exercise catalog of 1.x
//! (`assets/exercises/exercise_library.v1.json`), the English ones those of the plan's own
//! English description.
//!
//! A name is looked up whole, never by the id of its exercise, so a name the lifter made
//! up is never replaced by another one.

use super::model::Text;
use crate::model::Localized;

/// English, Chinese.
const NAMES: [(&str, &str); 28] = [
    ("Bench", "卧推"),
    ("Close Grip Bench Press", "窄握卧推"),
    ("Close-Grip Pulldown", "窄握高位下拉"),
    ("OHP", "站姿杠铃推举"),
    ("Barbell Curl (21s)", "杠铃弯举（21响礼炮）"),
    ("Flat Barbell Bench Press", "平板杠铃卧推"),
    ("Bulgarian Split Squat (Each Leg)", "保加利亚分腿蹲（每腿）"),
    ("Cable Chest Fly", "绳索夹胸"),
    ("Cable Triceps Extension", "绳索臂屈伸"),
    ("Close-Grip Push-Up", "窄距俯卧撑"),
    ("Hammer Curl", "锤式弯举"),
    ("Leg Extension", "腿屈伸"),
    ("Machine Shoulder Press", "器械推肩"),
    ("One-Arm Dumbbell Row (Each Side)", "单臂哑铃划船（每侧）"),
    ("Parallel-Bar Dip", "双杠臂屈伸"),
    ("Preacher Curl", "牧师凳弯举"),
    ("Reverse Fly", "反向飞鸟"),
    ("Seated Barbell Shoulder Press", "坐姿杠铃推举"),
    ("Seated Leg Curl", "坐姿腿弯举"),
    ("Seated Machine or Cable Row", "坐姿划船（器械或绳索）"),
    ("Straight-Arm Pulldown", "直臂下压"),
    ("Weighted Bench Dip", "凳上臂屈伸（负重）"),
    ("Dumbbell Lateral Raise (Drop Sets)", "哑铃侧平举（递减组）"),
    ("High Cable Face Pull", "面拉（高位）"),
    ("Incline Dumbbell Bench Press", "上斜哑铃卧推"),
    ("Leg Press", "倒蹬机"),
    ("Wide-Grip Pull-Up", "引体向上（宽握）"),
    ("Barbell Squat", "杠铃深蹲"),
];

/// A name in both languages. One that differs between them already stays as it is.
pub(super) fn both(name: &str, localized: &Localized) -> Text {
    let written = Text { text: name.to_string(), translations: localized.clone() };
    if written.in_language("en") != written.in_language("zh") {
        return written;
    }
    let Some((english, chinese)) = NAMES.iter().find(|(en, zh)| [*en, *zh].contains(&name)) else {
        return written;
    };
    let mut translations = written.translations;
    translations.remove("en");
    translations.insert("zh".to_string(), (*chinese).to_string());
    Text { text: (*english).to_string(), translations }
}
