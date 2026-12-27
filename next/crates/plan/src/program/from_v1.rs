//! Turns a 1.x plan template into a 2.0 program (design D3 and the table after D7 of
//! `openspec/changes/fittin-2-0`).
//!
//! The program does what the 1.x engine did with the template, except for the faults the
//! audit lists. So the conversion follows the engine, not the names in the file:
//!
//! * `periodized_tm` plans have one stage per week. They become one block with a week per
//!   stage, and every slot writes that week's sets. Anything else is run by the linear
//!   engine: each exercise becomes a track, its stages the ladder.
//! * A target RPE with an intensity of 0 or 1 means "take the weight from the RPE table".
//!   Such a set becomes `NxR @rpe`, and its lift gets a one-rep max.
//!
//! What cannot be carried over is not dropped silently: every such thing is a [`Note`].

use std::collections::{BTreeMap, BTreeSet};

use fittin_core::load::chart;
use fittin_core::{Kind, Ratio, Rpe, Weight};

use super::check::MAX_MINUTES;
use super::exercise_names::both;
use super::model::{
    AtEnd, Block, Day, Exercise, Lift, MaxKind, MaxSource, Program, Rule, Slot, Stage, Start, Text,
    Then, Track, Week, WeekKind, When,
};
use super::sets::{Drop, DropLoad, Load, MAX_REPS, Rated, Reps, Role, SetGroup, Sets};
use crate::builtin;
use crate::config::CompletionMetric;
use crate::lookup::Condition;
use crate::model as v1;

#[derive(Debug, Clone, PartialEq)]
pub struct Converted {
    pub program: Program,
    pub notes: Vec<Note>,
}

/// Something of the 1.x plan that the program does not have, or has in another way.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Note {
    /// The 1.x exercise slot, and the stage when it is about one.
    pub at: String,
    pub what: Lost,
}

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum Lost {
    #[error("the exercise has no stages and was left out")]
    NoStages,
    #[error("the workout has no exercise with a stage and was left out")]
    EmptyWorkout,
    #[error("a target RPE that is not a whole or half step from 1 to 10 was moved to one")]
    Rpe,
    #[error("reps outside 1 to 999 were moved into that range")]
    Reps,
    #[error("an intensity or multiplier outside 0 to 10 was left open")]
    // For a set: it has no weight. For a lift: it has a max of its own.
    Share,
    #[error("a weight outside 0 to 10,000 was left out")]
    Weight,
    #[error("cable-stack numbers are shown as kilograms")]
    CableStack,
    #[error("the rule action {0} has no counterpart and was left out")]
    Action(String),
    #[error("the rule condition \"{0}\" is not understood and its rule was left out")]
    Condition(String),
    #[error("a rule that sends a lift to a stage that does not exist was shortened")]
    Stage,
    /// Not lost, but different: 1.x took the weights from `share` of the max of `of` and
    /// ignored the exercise's own rule. An importer starts the new max at that share.
    #[error("its rule adds weight, so it has a max of its own; 1.x took {share} of {of}")]
    OwnMax { of: String, share: Ratio },
}

/// The id of the only stage of a track that has no ladder.
pub const ONLY_STAGE: &str = "only";

/// Whether a 1.x workout becomes a day of the program: it has an exercise with a stage.
/// The days of a week are these workouts in their order, and the slots of a day are the
/// exercises with a stage in theirs.
pub fn becomes_day(workout: &v1::Workout) -> bool {
    workout.exercises.iter().any(|exercise| !exercise.stages.is_empty())
}

pub fn convert(template: &v1::PlanTemplate) -> Converted {
    let exercises = template.workouts().flat_map(|workout| &workout.exercises);
    let tiers: BTreeSet<&str> = exercises.map(|exercise| exercise.tier.as_wire()).collect();
    let mut convert = Convert {
        template,
        notes: Vec::new(),
        lifts: Vec::new(),
        main_lifts: 0,
        tracks: Vec::new(),
        tiers: tiers.len() > 1,
    };
    for workout in template.workouts().filter(|workout| !becomes_day(workout)) {
        convert.note(&workout.id, Lost::EmptyWorkout);
    }
    let blocks = if template.engine_family == v1::EngineFamily::PeriodizedTm {
        convert.periodized()
    } else {
        convert.linear()
    };
    let at_end = match template.engine_family {
        v1::EngineFamily::PeriodizedTm => AtEnd::Finish,
        _ => AtEnd::Repeat,
    };
    let program = Program {
        id: template.id.clone(),
        name: text(&template.name, &template.localized_name),
        description: text(&template.description, &template.localized_description),
        lifts: convert.lifts,
        tracks: convert.tracks,
        blocks,
        at_end,
    };
    Converted { program, notes: convert.notes }
}

fn text(original: &str, localized: &v1::Localized) -> Text {
    Text { text: original.to_string(), translations: localized.clone() }
}

/// 1.x knows the lifts with a max by a key and shows its own words for them. Here the
/// words belong to the program, so they are written out; an unknown key stays as it is.
fn lift_name(key: &str) -> Text {
    let (en, zh) = match key {
        "squat" => ("Squat", "深蹲"),
        "bench" => ("Bench press", "卧推"),
        "deadlift" => ("Deadlift", "硬拉"),
        "overhead_press" => ("Overhead press", "推举"),
        _ => return Text::plain(key),
    };
    Text { text: en.to_string(), translations: [("zh".to_string(), zh.to_string())].into() }
}

/// A multiplier as a share. `None` when it is 0 or not a share at all.
fn share(fraction: f64) -> Option<Ratio> {
    Ratio::fraction(fraction).filter(|share| share.millionths() > 0)
}

/// Whether 1.x takes this set's weight from the RPE table (`resolve_set_intensity`).
fn from_rpe_table(stage: &v1::Stage, set: &v1::SetDefinition) -> bool {
    set.target_rpe.is_some()
        && (set.intensity <= 0.001 || set.intensity == 1.0)
        && !stage.engine_config.uses_fixed_base()
}

fn uses_rpe_table(exercise: &v1::Exercise) -> bool {
    exercise.stages.iter().any(|s| s.sets.iter().any(|set| from_rpe_table(s, set)))
}

/// The main lift an exercise follows, and the share of its max that it takes. Instead of
/// the share, the reason why 2.0 gives the exercise a max of its own:
///
/// * The exercise has a rule that adds weight, and it is a variation of the lift or takes
///   only a share of it. 1.x ignored such a rule (audit B8). Raising the main lift's max
///   because a Romanian deadlift went well would be wrong, so the rule raises the
///   exercise's own max. The main lift itself keeps the shared max.
/// * The share is not one that can be kept.
fn tie(exercise: &v1::Exercise) -> Option<(&str, Result<Ratio, Lost>)> {
    let lift = exercise.training_max_lift.as_deref()?;
    let Some(share) = share(exercise.training_max_multiplier) else {
        return Some((lift, Err(Lost::Share)));
    };
    let adds = exercise.stages.iter().flat_map(|stage| &stage.rules).any(|rule| {
        rule.actions.iter().any(|action| {
            action.action_type == v1::ActionType::AddWeight && action.amount.unwrap_or(0.0) > 0.0
        })
    });
    let follows = share != Ratio::ONE || builtin::is_variation(&exercise.exercise_id);
    let own = adds && follows;
    Some((lift, if own { Err(Lost::OwnMax { of: lift.to_string(), share }) } else { Ok(share) }))
}

fn has_own_max(exercise: &v1::Exercise) -> bool {
    matches!(tie(exercise), Some((_, Err(_))))
}

/// What the exercise is loaded with, when the plan says so.
fn equipment(exercise: &v1::Exercise) -> Option<Kind> {
    match exercise.equipment_type {
        // 1.x takes everything with "squat" in its name for a barbell lift
        // ([`builtin::complete`]), also the choice between a leg press and a hack squat.
        v1::EquipmentType::Barbell if exercise.exercise_id.contains("leg_press") => None,
        v1::EquipmentType::Barbell => Some(Kind::Barbell),
        v1::EquipmentType::Dumbbell => Some(Kind::Dumbbell),
        v1::EquipmentType::Machine => Some(Kind::Machine),
        v1::EquipmentType::Cable => Some(Kind::Cable),
        v1::EquipmentType::Bodyweight => Some(Kind::Bodyweight),
        v1::EquipmentType::General | v1::EquipmentType::Unknown(_) => None,
    }
}

/// How the weights of an exercise are found.
#[derive(Debug, Clone, PartialEq)]
enum Mode {
    /// No weight at all.
    Bodyweight,
    /// A track with the exercise's stages as its ladder (linear engine).
    Ladder,
    /// Shares of the max of this lift, week by week.
    OfMax(String),
    /// Like `OfMax`, with a lift of its own whose max is estimated: in 1.x its base
    /// weight, which the RPE table was applied to.
    Estimated(String),
    /// A working weight that the lifter or the week's rules move; no ladder.
    Working,
}

struct Convert<'t> {
    template: &'t v1::PlanTemplate,
    notes: Vec<Note>,
    lifts: Vec<Lift>,
    /// How many of `lifts` are main lifts, whose max the lifter enters; they come first.
    main_lifts: usize,
    tracks: Vec<Track>,
    /// The exercises have different tiers. When all have the same one, it says nothing: 1.x
    /// gives every exercise the second tier unless it is told otherwise.
    tiers: bool,
}

impl Convert<'_> {
    fn note(&mut self, at: &str, what: Lost) {
        let note = Note { at: at.to_string(), what };
        if !self.notes.contains(&note) {
            self.notes.push(note);
        }
    }

    /// Adds the lift of a slot and gives the id it got: the slot's id, unless a main lift
    /// or a different lift of another slot has that id already.
    ///
    /// 1.x kept one state for each slot id, so two slots with the same id shared it. Here
    /// they share the lift when it is the same for both, and the track in any case, as
    /// the first of them was the slot 1.x looked up.
    fn lift(&mut self, mut lift: Lift) -> String {
        let wanted = lift.id.clone();
        // One of so many ids is free.
        for number in 2..=self.lifts.len() + 2 {
            match self.lifts.iter().position(|other| other.id == lift.id) {
                None => {
                    self.lifts.push(lift.clone());
                    break;
                }
                Some(at) if at >= self.main_lifts && self.lifts[at].max == lift.max => break,
                Some(_) => lift.id = format!("{wanted}-{number}"),
            }
        }
        lift.id
    }

    fn track(&mut self, track: Track) {
        if self.tracks.iter().all(|other| other.id != track.id) {
            self.tracks.push(track);
        }
    }

    fn weight(&mut self, at: &str, exercise: &v1::Exercise, value: f64) -> Option<Weight> {
        let weight = match exercise.load_unit {
            v1::LoadUnitWire::Lbs => Weight::lbs(value),
            _ => Weight::kg(value),
        };
        if weight.is_none() {
            self.note(at, Lost::Weight);
        }
        weight
    }

    /// The lifts whose max the lifter enters, in the order of the template.
    fn own_lifts(&mut self, one_rep: &BTreeSet<&str>) {
        let template = self.template;
        let used = template
            .workouts()
            .flat_map(|workout| &workout.exercises)
            .filter_map(|exercise| exercise.training_max_lift.as_ref());
        for key in template.required_training_max_keys.iter().chain(used) {
            if self.lifts.iter().all(|lift| lift.id != *key) {
                let kind = if one_rep.contains(key.as_str()) {
                    MaxKind::OneRepMax
                } else if template.engine_config.uses_five_rep_max() {
                    MaxKind::FiveRepMax
                } else {
                    MaxKind::TrainingMax
                };
                self.lifts.push(Lift {
                    id: key.clone(),
                    name: lift_name(key),
                    max: MaxSource::Own(kind),
                });
            }
        }
        self.main_lifts = self.lifts.len();
    }

    fn periodized(&mut self) -> Vec<Block> {
        let template = self.template;
        // A lift on which any set takes its weight from the RPE table is used as a
        // one-rep max; the others are training maxes.
        let one_rep: BTreeSet<&str> = template
            .workouts()
            .flat_map(|workout| &workout.exercises)
            .filter(|exercise| uses_rpe_table(exercise) && !has_own_max(exercise))
            .filter_map(|exercise| exercise.training_max_lift.as_deref())
            .collect();
        self.own_lifts(&one_rep);

        let weeks = template
            .workouts()
            .flat_map(|workout| &workout.exercises)
            .map(|exercise| exercise.stages.len())
            .max()
            .unwrap_or(0);
        let modes: Vec<Vec<Option<Mode>>> = template
            .workouts()
            .map(|workout| workout.exercises.iter().map(|e| self.periodized_mode(e)).collect())
            .collect();
        let weeks = (0..weeks)
            .map(|week| {
                let kept =
                    template.workouts().zip(&modes).filter(|(workout, _)| becomes_day(workout));
                let days = kept.map(|(workout, modes)| {
                    let slots =
                        workout.exercises.iter().zip(modes).filter_map(|(exercise, mode)| {
                            // After its last stage an exercise stays on it, as in 1.x.
                            let stage = exercise.stages.get(week).or(exercise.stages.last())?;
                            let mode = mode.as_ref()?;
                            let mut slot = self.slot(exercise, mode);
                            slot.sets = self.groups(exercise, stage, mode);
                            slot.rules = self.rules(exercise, stage, mode);
                            Some(slot)
                        });
                    day(workout, slots.collect())
                });
                Week { name: Text::default(), kind: WeekKind::Normal, days: days.collect() }
            })
            .collect();
        vec![Block { name: text(&template.name, &template.localized_name), weeks, review: vec![] }]
    }

    /// Decides how a periodized exercise is run, and adds the lift or track it needs.
    fn periodized_mode(&mut self, exercise: &v1::Exercise) -> Option<Mode> {
        let at = exercise.id.as_str();
        if exercise.stages.is_empty() {
            self.note(at, Lost::NoStages);
            return None;
        }
        self.unit_note(exercise);
        let name = both(&exercise.name, &exercise.localized_name);
        if let Some((lift, tie)) = tie(exercise) {
            let max = match tie {
                Ok(share) if share == Ratio::ONE => return Some(Mode::OfMax(lift.to_string())),
                Ok(share) => MaxSource::OfLift { lift: lift.to_string(), share },
                Err(why) => {
                    self.note(at, why);
                    MaxSource::Own(match uses_rpe_table(exercise) {
                        true => MaxKind::OneRepMax,
                        false => MaxKind::TrainingMax,
                    })
                }
            };
            return Some(Mode::OfMax(self.lift(Lift { id: exercise.id.clone(), name, max })));
        }
        if exercise.load_unit == v1::LoadUnitWire::Bodyweight {
            return Some(Mode::Bodyweight);
        }
        if uses_rpe_table(exercise) {
            let max = MaxSource::Own(MaxKind::OneRepMax);
            return Some(Mode::Estimated(self.lift(Lift { id: exercise.id.clone(), name, max })));
        }
        let start = self.start(exercise);
        // Without any rule the weight would stay where it started for ever. It follows
        // what was lifted instead.
        let rules = match exercise.stages.iter().all(|stage| stage.rules.is_empty()) {
            true => follow(),
            false => vec![],
        };
        let stage = Stage {
            id: ONLY_STAGE.into(),
            name: String::new(),
            translations: BTreeMap::new(),
            groups: vec![],
            rules,
        };
        self.track(Track { id: exercise.id.clone(), start, stages: vec![stage] });
        Some(Mode::Working)
    }

    fn unit_note(&mut self, exercise: &v1::Exercise) {
        if exercise.load_unit == v1::LoadUnitWire::CableStack {
            self.note(&exercise.id, Lost::CableStack);
        }
    }

    /// Where a track starts: the template's start weight, or the lifter is asked.
    fn start(&mut self, exercise: &v1::Exercise) -> Start {
        if exercise.initial_base_weight > 0.0
            && let Some(weight) = self.weight(&exercise.id, exercise, exercise.initial_base_weight)
        {
            return Start::Weight(weight);
        }
        Start::Ask
    }

    fn linear(&mut self) -> Vec<Block> {
        let template = self.template;
        self.own_lifts(&BTreeSet::new());
        let modes: Vec<Vec<Option<Mode>>> = template
            .workouts()
            .map(|workout| workout.exercises.iter().map(|e| self.ladder(e)).collect())
            .collect();
        let mut normal_days = || -> Vec<Day> {
            template
                .workouts()
                .zip(&modes)
                .filter(|(workout, _)| becomes_day(workout))
                .map(|(workout, modes)| {
                    let slots =
                        workout.exercises.iter().zip(modes).filter_map(|(exercise, mode)| {
                            let mode = mode.as_ref()?;
                            let mut slot = self.slot(exercise, mode);
                            // A lift without a weight has no track to take its sets from.
                            if *mode == Mode::Bodyweight {
                                slot.sets = self.groups(exercise, exercise.stages.first()?, mode);
                            }
                            Some(slot)
                        });
                    day(workout, slots.collect())
                })
                .collect()
        };
        let week = |days| Week { name: Text::default(), kind: WeekKind::Normal, days };
        let name = text(&template.name, &template.localized_name);
        let retest = template.engine_config.retest_week_stage().zip(
            template.engine_config.cycle_length_weeks().filter(|weeks| (1..=104).contains(weeks)),
        );
        let Some((retest, weeks)) = retest else {
            return vec![Block { name, weeks: vec![week(normal_days())], review: vec![] }];
        };

        // The 1.x workbook schedule: after `weeks` rounds of the workouts comes one round
        // in which a workout that has lifts with the retest stage does only those, each
        // from a weight the lifter chooses.
        let weeks = (0..weeks).map(|_| week(normal_days())).collect();
        let mut days = normal_days();
        let kept = template.workouts().zip(&modes).filter(|(workout, _)| becomes_day(workout));
        for ((workout, modes), day) in kept.zip(&mut days) {
            let tested: Vec<Slot> = workout
                .exercises
                .iter()
                .zip(modes)
                .filter(|(_, mode)| **mode == Some(Mode::Ladder))
                .filter_map(|(exercise, _)| {
                    let stage = stage_of(exercise, retest)?;
                    let mut slot = self.slot(exercise, &Mode::Ladder);
                    slot.sets = self.ladder_groups(exercise, stage, true);
                    slot.rules = self.ladder_rules(exercise, stage, true);
                    // A failed test leaves the lift waiting for the next one.
                    if slot.rules.iter().all(|rule| rule.when != When::Always) {
                        let wait = Then::GoToStage(retest.to_string());
                        slot.rules.push(Rule { when: When::Always, then: vec![wait] });
                    }
                    Some(slot)
                })
                .collect();
            if !tested.is_empty() {
                day.slots = tested;
                // The plan's time is that of the whole workout.
                day.minutes = None;
            }
        }
        let test_week = Week { name: Text::default(), kind: WeekKind::Test, days };
        vec![
            Block { name: name.clone(), weeks, review: vec![] },
            Block { name, weeks: vec![test_week], review: vec![] },
        ]
    }

    /// Adds the track of an exercise that the linear engine runs.
    fn ladder(&mut self, exercise: &v1::Exercise) -> Option<Mode> {
        let at = exercise.id.as_str();
        if exercise.stages.is_empty() {
            self.note(at, Lost::NoStages);
            return None;
        }
        if exercise.load_unit == v1::LoadUnitWire::Bodyweight {
            return Some(Mode::Bodyweight);
        }
        self.unit_note(exercise);
        let start = match &exercise.training_max_lift {
            None => self.start(exercise),
            Some(lift) => {
                // With five-rep maxes, a second-tier lift starts from the first tier's
                // start: 85 % of the max (1.x `_resolveStarterBaseWeight`).
                let second_tier = self.template.engine_config.uses_five_rep_max()
                    && exercise.tier == v1::Tier::T2;
                let basis = if second_tier { 0.85 } else { 1.0 };
                match share(exercise.training_max_multiplier * basis) {
                    Some(share) => Start::OfMax { lift: lift.clone(), share },
                    None => {
                        self.note(at, Lost::Share);
                        Start::Ask
                    }
                }
            }
        };
        let no_rules = exercise.stages.iter().all(|stage| stage.rules.is_empty());
        let stages = exercise
            .stages
            .iter()
            .map(|stage| {
                let entered = stage.engine_config.requires_entered_load();
                let mut before = exercise.stages.iter().take_while(|other| other.id != stage.id);
                let again = entered && before.any(|other| other.name == stage.name);
                let (name, translations) = stage_name(&stage.name, again);
                Stage {
                    id: stage.id.clone(),
                    name,
                    translations,
                    groups: self.ladder_groups(exercise, stage, entered),
                    rules: match no_rules {
                        true => follow(),
                        false => self.ladder_rules(exercise, stage, entered),
                    },
                }
            })
            .collect();
        self.track(Track { id: exercise.id.clone(), start, stages });
        Some(Mode::Ladder)
    }

    fn slot(&self, exercise: &v1::Exercise, mode: &Mode) -> Slot {
        let note = Text {
            text: exercise.engine_config.notes().unwrap_or_default().to_string(),
            translations: exercise.engine_config.localized_notes(),
        };
        let (lift, track) = match mode {
            Mode::Bodyweight => (None, None),
            Mode::Ladder | Mode::Working => (None, Some(exercise.id.clone())),
            Mode::OfMax(lift) | Mode::Estimated(lift) => (Some(lift.clone()), None),
        };
        Slot {
            exercise: Exercise {
                id: exercise.exercise_id.clone(),
                name: both(&exercise.name, &exercise.localized_name),
                equipment: equipment(exercise),
            },
            lift,
            track,
            sets: vec![],
            rest_seconds: u32::try_from(exercise.rest_seconds).ok().map(|rest| rest.min(3600)),
            note,
            rules: vec![],
            superset: None,
            tier: self.tiers.then(|| exercise.tier.as_wire().to_string()),
        }
    }

    fn ladder_groups(
        &mut self,
        exercise: &v1::Exercise,
        stage: &v1::Stage,
        entered: bool,
    ) -> Vec<SetGroup> {
        let at = format!("{}, stage {}", exercise.id, stage.id);
        let loads = stage.sets.iter().map(|set| {
            if entered {
                // The lifter enters the weight; 1.x starts such a stage from zero.
                return Load::Open;
            }
            let fraction = match (from_rpe_table(stage, set), self.set_reps_rpe(&at, set)) {
                (false, _) => share(set.intensity),
                (true, (Reps::Fixed(reps) | Reps::Amrap { min: reps, .. }, Some(rpe))) => {
                    chart(reps, rpe)
                }
                (true, _) => return Load::Open,
            };
            match fraction {
                Some(share) => Load::OfWorking(share),
                None => {
                    self.note(&at, Lost::Share);
                    Load::Open
                }
            }
        });
        let loads: Vec<Load> = loads.collect();
        self.grouped(&at, stage, &loads)
    }

    /// The sets of a stage for an exercise that has no ladder.
    fn groups(&mut self, exercise: &v1::Exercise, stage: &v1::Stage, mode: &Mode) -> Vec<SetGroup> {
        let at = format!("{}, stage {}", exercise.id, stage.id);
        // Only a training-max lift scales by the week's percentage (1.x `stage_base_weight`).
        let week = match mode {
            Mode::OfMax(_) => stage.base_percent,
            _ => 1.0,
        };
        let loads = stage.sets.iter().map(|set| {
            let table = from_rpe_table(stage, set);
            let fraction = match mode {
                Mode::Bodyweight | Mode::Ladder => return Load::Open,
                // The chart reads the weight from the lift's one-rep max.
                Mode::OfMax(_) | Mode::Estimated(_) if table && week == 1.0 => return Load::Open,
                Mode::OfMax(_) | Mode::Estimated(_) if table => match self.set_reps_rpe(&at, set) {
                    (Reps::Fixed(reps) | Reps::Amrap { min: reps, .. }, Some(rpe)) => {
                        chart(reps, rpe).and_then(|row| share(week * row.as_percent() / 100.0))
                    }
                    _ => return Load::Open,
                },
                _ => share(week * set.intensity),
            };
            match (fraction, mode) {
                (Some(share), Mode::Working) => Load::OfWorking(share),
                (Some(share), _) => Load::OfMax(share),
                (None, _) => {
                    self.note(&at, Lost::Share);
                    Load::Open
                }
            }
        });
        let loads: Vec<Load> = loads.collect();
        self.grouped(&at, stage, &loads)
    }

    fn set_reps_rpe(&mut self, at: &str, set: &v1::SetDefinition) -> (Reps, Option<Rpe>) {
        let wanted = set.target_reps;
        let reps = wanted.clamp(1, i64::from(MAX_REPS)) as u32;
        if i64::from(reps) != wanted {
            self.note(at, Lost::Reps);
        }
        let reps =
            if set.is_amrap { Reps::Amrap { min: reps, cap: None } } else { Reps::Fixed(reps) };
        let rpe = set.target_rpe.and_then(|value| {
            let nearest = ((value * 2.0).round() / 2.0).clamp(1.0, 10.0);
            let rpe = Rpe::new(nearest);
            if rpe.map(Rpe::value) != Some(value) {
                self.note(at, Lost::Rpe);
            }
            rpe
        });
        (reps, rpe)
    }

    /// Sets with their loads as groups: equal sets next to each other are one group.
    fn grouped(&mut self, at: &str, stage: &v1::Stage, loads: &[Load]) -> Vec<SetGroup> {
        // Its share is 90 % of the first work set, or 88 % of a hard one. Until that is rated
        // the sets keep the loads of the plan.
        let rule = stage.engine_config.uses_top_set_backoff();
        let rule = rule.then(|| Ratio::percent(90.0).zip(Ratio::percent(88.0))).flatten();
        let rule = rule.map(|(share, hard)| Rated { share, hard });
        let mut groups: Vec<SetGroup> = Vec::new();
        for (set, load) in stage.sets.iter().zip(loads) {
            let (reps, rpe) = self.set_reps_rpe(at, set);
            let role = match set.kind {
                v1::SetRole::Warmup => Role::Warmup,
                _ => Role::Work,
            };
            // The numbers were checked when the plan was read.
            let drops = set.drop_targets.iter().filter_map(|drop| {
                let load = DropLoad::Fixed(Weight::kg(drop.kg)?);
                Some(Drop { reps: u32::try_from(drop.reps).ok()?, load })
            });
            let drops = drops.collect();
            let after = groups.iter().any(|group| group.role == Role::Work);
            let rated = rule.filter(|_| role == Role::Work && after);
            let one = SetGroup { role, sets: Sets::Count(1), reps, load: *load, rated, rpe, drops };
            let same = groups
                .last()
                .is_some_and(|last| SetGroup { sets: one.sets, ..last.clone() } == one);
            match groups.last_mut() {
                Some(SetGroup { sets: Sets::Count(count), .. }) if same => *count += 1,
                _ => groups.push(one),
            }
        }
        groups
    }

    /// The rules of one week for an exercise without a ladder.
    fn rules(&mut self, exercise: &v1::Exercise, stage: &v1::Stage, mode: &Mode) -> Vec<Rule> {
        let at = format!("{}, stage {}", exercise.id, stage.id);
        // 1.x judged these set by set: every set done, none harder than its target.
        let success = When::All(vec![When::AllSetsDone, When::RpeAsPlanned]);
        let mut rules = Vec::new();
        for (condition, when) in
            [(Condition::OnSuccess, success.clone()), (Condition::OnFailure, When::Always)]
        {
            let Some(rule) = self.first_rule(&at, stage, condition) else { continue };
            let mut then = Vec::new();
            for action in &rule.actions {
                let amount = action.amount.unwrap_or(0.0);
                match (&action.action_type, mode) {
                    // A week's stage is the week; 1.x ignored jumps here too.
                    (v1::ActionType::StayStage | v1::ActionType::JumpToStage, _) => {}
                    (v1::ActionType::AddWeight, Mode::Working) => {
                        then.extend(self.add(&at, exercise, amount));
                    }
                    (v1::ActionType::MultiplyWeight, Mode::Working) => {
                        match share(action.multiplier.unwrap_or(1.0)) {
                            Some(share) => then.push(Then::Scale(share)),
                            None => self.note(&at, Lost::Action("MULTIPLY_WEIGHT".into())),
                        }
                    }
                    // What 1.x added to the base weight is added to the max it stood for.
                    (v1::ActionType::AddWeight, Mode::OfMax(lift) | Mode::Estimated(lift))
                        if amount > 0.0 =>
                    {
                        if let Some(by) = self.weight(&at, exercise, amount) {
                            then.push(Then::RaiseMax { lift: lift.clone(), by });
                        }
                    }
                    // Adding nothing changes nothing.
                    (v1::ActionType::AddWeight, _) if amount == 0.0 => {}
                    (other, _) => self.note(&at, Lost::Action(other.as_wire().to_string())),
                }
            }
            if !then.is_empty() {
                rules.push(Rule { when, then });
            }
        }
        only_after_a_failure(success, rules)
    }

    fn first_rule<'s>(
        &mut self,
        at: &str,
        stage: &'s v1::Stage,
        wanted: Condition,
    ) -> Option<&'s v1::ProgressionRule> {
        for rule in &stage.rules {
            if rule.condition().is_none() {
                self.note(at, Lost::Condition(rule.condition.clone()));
            }
        }
        stage.rules.iter().find(|rule| rule.condition() == Some(wanted))
    }

    fn add(&mut self, at: &str, exercise: &v1::Exercise, amount: f64) -> Option<Then> {
        let by = self.weight(at, exercise, amount.abs())?;
        match amount {
            amount if amount > 0.0 => Some(Then::Add(by)),
            amount if amount < 0.0 => Some(Then::Subtract(by)),
            _ => None,
        }
    }

    /// The rules of a ladder stage. With `entered`, the lifter chose the weight, so the
    /// next working weight starts from what was lifted.
    fn ladder_rules(
        &mut self,
        exercise: &v1::Exercise,
        stage: &v1::Stage,
        entered: bool,
    ) -> Vec<Rule> {
        let at = format!("{}, stage {}", exercise.id, stage.id);
        let success = match stage.engine_config.completion_metric() {
            None => When::All(vec![When::AllSetsDone, When::RpeAsPlanned]),
            Some(CompletionMetric::TotalWorkReps) => When::TotalRepsDone,
            Some(CompletionMetric::LastWorkReps { threshold }) => {
                match threshold.and_then(|reps| u32::try_from(reps).ok()).filter(|reps| *reps > 0) {
                    Some(at_least) => When::LastSetReps { at_least },
                    // 1.x never judged such a stage.
                    None => return vec![],
                }
            }
        };
        let mut rules = Vec::new();
        for (condition, when) in
            [(Condition::OnSuccess, success.clone()), (Condition::OnFailure, When::Always)]
        {
            let Some(rule) = self.first_rule(&at, stage, condition) else { continue };
            let mut then: Vec<Then> = Vec::new();
            if entered {
                then.push(Then::TakeLifted(Ratio::ONE));
            }
            for action in &rule.actions {
                match &action.action_type {
                    v1::ActionType::StayStage => {}
                    v1::ActionType::AddWeight => {
                        then.extend(self.add(&at, exercise, action.amount.unwrap_or(0.0)));
                    }
                    v1::ActionType::MultiplyWeight => {
                        let by = action.multiplier.unwrap_or(1.0);
                        let to_entered = rule.actions.iter().any(|other| {
                            other
                                .target_stage_id
                                .as_deref()
                                .and_then(|id| stage_of(exercise, id))
                                .is_some_and(|target| target.engine_config.requires_entered_load())
                        });
                        match (share(by), then.last_mut()) {
                            // "Times zero, then a stage where the weight is entered":
                            // the weight is asked for there, so nothing is lost here.
                            (None, _) if by == 0.0 && to_entered => {}
                            (None, _) => self.note(&at, Lost::Action("MULTIPLY_WEIGHT".into())),
                            (Some(share), Some(Then::TakeLifted(taken)))
                                if *taken == Ratio::ONE =>
                            {
                                *taken = share;
                            }
                            (Some(share), _) => then.push(Then::Scale(share)),
                        }
                    }
                    v1::ActionType::JumpToStage => match &action.target_stage_id {
                        Some(target) if stage_of(exercise, target).is_some() => {
                            // Staying where it is needs no rule.
                            if *target != stage.id || entered {
                                then.push(Then::GoToStage(target.clone()));
                            }
                        }
                        _ => self.note(&at, Lost::Stage),
                    },
                    other @ v1::ActionType::Unknown(_) => {
                        self.note(&at, Lost::Action(other.as_wire().to_string()));
                    }
                }
            }
            if !then.is_empty() {
                rules.push(Rule { when, then });
            }
        }
        only_after_a_failure(success, rules)
    }
}

/// The first rule that holds is the one applied, and what 1.x did after a failure is
/// written as "in any other case". So when a success changes nothing, it still gets a
/// rule, without actions, to keep the failure rule from being applied after it.
fn only_after_a_failure(success: When, mut rules: Vec<Rule>) -> Vec<Rule> {
    if rules.first().is_some_and(|rule| rule.when == When::Always) {
        rules.insert(0, Rule { when: success, then: vec![] });
    }
    rules
}

/// The name of a stage in English and in other languages. Where a ladder begins `again` from
/// a weight the lifter enters, under a name an earlier stage has already, the name says so.
fn stage_name(name: &str, again: bool) -> (String, BTreeMap<String, String>) {
    if !again {
        return (name.to_string(), BTreeMap::new());
    }
    let chinese = format!("{name}（重新开始）");
    (format!("{name} (restart)"), BTreeMap::from([("zh".to_string(), chinese)]))
}

/// The stage with exactly this id. (`Exercise::stage_by_id` falls back to the first one.)
fn stage_of<'e>(exercise: &'e v1::Exercise, id: &str) -> Option<&'e v1::Stage> {
    exercise.stages.iter().find(|stage| stage.id == id)
}

/// "The next working weight is what was lifted": for exercises without any rule.
fn follow() -> Vec<Rule> {
    vec![Rule { when: When::Always, then: vec![Then::TakeLifted(Ratio::ONE)] }]
}

fn day(workout: &v1::Workout, slots: Vec<Slot>) -> Day {
    let minutes = u32::try_from(workout.estimated_duration_minutes).ok();
    Day {
        name: text(&workout.name, &workout.localized_name),
        minutes: minutes.filter(|minutes| (1..=MAX_MINUTES).contains(minutes)),
        slots,
    }
}
