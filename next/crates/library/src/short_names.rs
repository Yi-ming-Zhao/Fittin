//! What a built-in exercise is called where there is little room: on a phone in the
//! gym, in a list. The full names say everything ("Standing Barbell Overhead Press") and
//! stay in the library file.

use crate::exercise::Names;

/// Id, English, Chinese. Empty: the full name is short enough.
const SHORT: [(&str, &str, &str); 67] = [
    ("abdominal_training_slot", "Abdominal Training", ""),
    ("athlete_movement_choice_slot", "Movement of Choice", ""),
    ("auxiliary_squat_slot", "Squat Assistance", "辅助深蹲"),
    ("back_extension_45", "45° Back Extension", ""),
    ("cable_triceps_pressdown", "Cable Pressdown", "绳索下压"),
    ("close_grip_bench_press", "Close-Grip Bench", ""),
    ("close_grip_lat_pulldown", "Close-Grip Pulldown", ""),
    ("seated_dumbbell_press", "Seated DB Press", ""),
    ("incline_dumbbell_press", "Incline DB Bench", ""),
    ("dumbbell_lateral_raise", "DB Lateral Raise", ""),
    ("leg_press_or_hack_squat_slot", "Leg Press/Hack Squat", "腿举或哈克深蹲"),
    ("neutral_underhand_lat_pulldown", "Neutral/Under Pulldown", "中立／反握下拉"),
    ("overhead_press", "Overhead Press", ""),
    ("secondary_bench_press_slot", "Secondary Bench", "次要卧推"),
    ("select_assistance_press_slot", "Assistance Press", "辅助推动作"),
    ("slingshot_bench_press", "Slingshot Bench", ""),
    ("weighted_back_extension", "Loaded Back Extension", ""),
    ("dumbbell_romanian_deadlift", "Dumbbell RDL", ""),
    ("reverse_dumbbell_lunge", "DB Reverse Lunge", ""),
    ("overhead_dumbbell_triceps_extension", "Overhead DB Extension", ""),
    ("dumbbell_rear_delt_fly", "DB Rear-Delt Fly", ""),
    ("wide_grip_lat_pulldown", "Wide-Grip Pulldown", ""),
    ("single_leg_rdl", "1-Leg Dumbbell RDL", "单腿哑铃硬拉"),
    ("single_leg_glute_bridge", "1-Leg Glute Bridge", ""),
    ("hip_abduction_machine", "Hip Abduction", ""),
    ("hip_adduction_machine", "Hip Adduction", ""),
    ("standing_leg_curl", "Standing Leg Curl", ""),
    ("nordic_curl", "Nordic Curl", ""),
    ("reverse_hyperextension", "Reverse Hyper", ""),
    ("single_leg_calf_raise", "1-Leg Calf Raise", ""),
    ("incline_barbell_press", "Incline Bench Press", ""),
    ("decline_barbell_press", "Decline Bench Press", ""),
    ("decline_dumbbell_press", "Decline DB Bench", ""),
    ("smith_bench_press", "Smith Bench Press", ""),
    ("smith_incline_press", "Smith Incline Press", ""),
    ("iso_lateral_chest_press", "1-Arm Chest Press", ""),
    ("low_to_high_cable_fly", "Low-High Cable Fly", ""),
    ("high_to_low_cable_fly", "High-Low Cable Fly", ""),
    ("assisted_dip", "Assisted Dip", "辅助臂屈伸"),
    ("assisted_pull_up", "Assisted Pull-Up", ""),
    ("band_assisted_pull_up", "Band Pull-Up", "弹力带引体向上"),
    ("straight_arm_pulldown", "Straight-Arm Pulldown", ""),
    ("one_arm_lat_pulldown", "1-Arm Pulldown", ""),
    ("underhand_barbell_row", "Underhand Row", ""),
    ("seated_barbell_press", "Seated Barbell Press", ""),
    ("smith_shoulder_press", "Smith Shoulder Press", ""),
    ("landmine_press", "Landmine Press", ""),
    ("leaning_cable_lateral_raise", "Leaning Cable Raise", ""),
    ("drop_set_lateral_raise", "Lateral Raise Drop Set", ""),
    ("cable_external_rotation", "External Rotation", ""),
    ("incline_dumbbell_curl", "Incline DB Curl", ""),
    ("bayesian_curl", "Bayesian Curl", ""),
    ("twenty_one_curl", "", "杠铃弯举21响"),
    ("dumbbell_skull_crusher", "DB Skull Crusher", ""),
    ("overhead_cable_extension", "Overhead Cable Ext.", ""),
    ("rope_pushdown", "Rope Pushdown", ""),
    ("reverse_grip_pushdown", "Reverse-Grip Pushdown", ""),
    ("single_arm_pushdown", "1-Arm Pushdown", ""),
    ("dumbbell_kickback", "Triceps Kickback", ""),
    ("machine_triceps_extension", "Triceps Machine", ""),
    ("farmer_carry", "Farmer Carry", ""),
    ("cable_crunch", "Cable Crunch", ""),
    ("machine_crunch", "Machine Crunch", ""),
    ("captains_chair_leg_raise", "Captain's Chair Raise", ""),
    ("ab_wheel", "Ab Wheel Rollout", ""),
    ("kettlebell_clean", "1-Arm KB Clean", ""),
    ("kettlebell_snatch", "1-Arm KB Snatch", ""),
];

/// The short names of a built-in exercise or choice; none where the full name is short.
pub(crate) fn short_names(id: &str) -> Names {
    let found = SHORT.iter().find(|(of, _, _)| *of == id);
    found.map_or_else(Names::default, |(_, en, zh)| Names { en: (*en).into(), zh: (*zh).into() })
}

/// The ids in the table, for the test that all of them exist.
#[cfg(test)]
pub(crate) fn ids() -> impl Iterator<Item = &'static str> {
    SHORT.iter().map(|(id, _, _)| *id)
}
