//! 2.0 against 1.x, workout by workout (design D7, task 2.4).
//!
//! One lifter trains a built-in plan in both engines at once. The 1.x side is the port in
//! this crate (`ProgramEngine`), which CI proves equal to the Dart engine. The 2.0 side
//! starts from [`import`] of the 1.x state on day one. Before every workout the weights of
//! all sets are compared; then both get the same performance.
//!
//! Every difference must be one of the intended ones below, and the outcome of each plan
//! is stored in `tests/snapshots/import_parity/`, so a change in either engine shows up as
//! a changed line. To update:
//!
//! ```sh
//! FITTIN_WRITE_SNAPSHOTS=1 cargo test -p fittin-engine --test import_parity
//! ```

use std::collections::BTreeMap;
use std::fmt::Write as _;
use std::path::PathBuf;

use fittin_core::rack::{PlateStock, Rack};
use fittin_core::{Loads, Weight, round_to_increment};
use fittin_engine::run::{
    Change, Event, Gym, Imported, Performed, PlannedDay, SetDone, SlotDone, State, Target, Workout,
    apply, import, next_day, plan_day, start,
};
use fittin_engine::{ProgramEngine, ProgramInstance, TrainingState, WorkoutSession};
use fittin_plan::program::{self, Reps, Role, check};
use fittin_plan::{EngineFamily, Exercise, LoadUnitWire, PlanTemplate, SetRole, builtin};
use serde_json::json;

/// Why a set's weight is not the 1.x weight. The list of intended differences in loads.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Differs {
    /// 1.x rounded the base weight and then the set (audit B9), or rounded the working
    /// weight after every rule. 2.0 keeps exact weights and rounds once, at the rack.
    RoundedOnce,
    /// Exactly between two loads, 1.x took the heavier and 2.0 takes the lighter.
    HalfwayLighter,
    /// 1.x read reps above 12 and RPE below 6.5 from the nearest row of its RPE table
    /// (audit B10). The chart goes on to 15.5 reps to failure, so 6 reps at RPE 6 are
    /// lighter than at RPE 6.5.
    ChartGoesOn,
    /// The same, past the end of the chart: the lifter chooses the weight.
    NoChartRow,
}

impl Differs {
    fn text(self) -> &'static str {
        match self {
            Self::RoundedOnce => "rounded once, not twice (B9)",
            Self::HalfwayLighter => "halfway between two loads: the lighter one",
            Self::ChartGoesOn => "below RPE 6.5 or above 12 reps: its own chart row (B10)",
            Self::NoChartRow => "past the end of the chart: the lifter chooses (B10)",
        }
    }
}

/// A rack that makes every multiple of `increment` kilograms, as 1.x rounding assumed.
fn steps(increment: f64) -> Rack {
    let size = |value: f64| Weight::kg(value).expect("a valid plate");
    let plates = (0..9)
        .map(|power| PlateStock { plate: size(increment / 2.0 * f64::from(1 << power)), pairs: 1 });
    Rack::new(size(increment), size(0.0), plates.collect()).expect("a valid rack")
}

/// The rounding step of 1.x for each movement of a plan.
struct Steps(BTreeMap<String, Rack>);

impl Steps {
    fn of(template: &PlanTemplate) -> Self {
        let mut racks = BTreeMap::new();
        for exercise in template.workouts().flat_map(|workout| &workout.exercises) {
            if exercise.rounding_increment > 0.0 {
                racks
                    .entry(exercise.exercise_id.clone())
                    .or_insert_with(|| steps(exercise.rounding_increment));
            }
        }
        Self(racks)
    }
}

impl Gym for Steps {
    fn equipment(&self, exercise: &program::Exercise) -> Option<&dyn Loads> {
        self.0.get(&exercise.id).map(|rack| rack as &dyn Loads)
    }
}

/// What the lifter does with a set that asks for `reps`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Lifter {
    /// Every set as written; the fewest reps of an AMRAP set.
    AsPlanned,
    /// Six more reps on every AMRAP set.
    Strong,
    /// In every third workout, one rep short on the last work set of each exercise.
    Misses,
}

impl Lifter {
    fn reps(self, step: usize, last_work_set: bool, amrap: bool, target: i64) -> i64 {
        match self {
            Self::Strong if amrap => target + 6,
            Self::Misses if step % 3 == 2 && last_work_set => (target - 1).max(0),
            _ => target,
        }
    }
}

/// A 1.x plan on its first day, as the app would have started it.
fn first_day(template: &PlanTemplate) -> ProgramInstance {
    let maxes = [("squat", 142.5), ("bench", 102.5), ("deadlift", 185.0), ("overhead_press", 62.5)];
    let profile: BTreeMap<&str, f64> = maxes
        .into_iter()
        .filter(|(lift, _)| template.required_training_max_keys.iter().any(|key| key == lift))
        .collect();
    let five_rep_max = template.engine_config.uses_five_rep_max();
    let mut number = 0.0;
    let states: Vec<TrainingState> = template
        .workouts()
        .flat_map(|workout| workout.exercises.iter().map(move |exercise| (workout, exercise)))
        .map(|(workout, exercise)| {
            number += 1.0;
            let from_max = exercise.training_max_lift.as_deref().and_then(|lift| {
                let second_tier = five_rep_max && exercise.tier == fittin_plan::Tier::T2;
                let share = exercise.training_max_multiplier * if second_tier { 0.85 } else { 1.0 };
                Some(round_to_increment(profile.get(lift)? * share, exercise.rounding_increment))
            });
            let base_weight = match from_max {
                Some(weight) => weight,
                None if exercise.initial_base_weight > 0.0 => exercise.initial_base_weight,
                // A weight the lifter could have entered: one that can be loaded.
                None => round_to_increment(20.0 + 2.5 * number, exercise.rounding_increment),
            };
            TrainingState {
                workout_id: workout.id.clone(),
                exercise_id: exercise.id.clone(),
                exercise_name: exercise.name.clone(),
                base_weight,
                current_stage_id: exercise.stages[0].id.clone(),
                history: vec![],
            }
        })
        .collect();
    serde_json::from_value(json!({
        "instanceId": "i", "templateId": template.id, "currentWorkoutIndex": 0,
        "trainingMaxProfile": profile, "engineState": {}, "states": states,
    }))
    .expect("the instance decodes")
}

/// What the 1.x app did around the engine when a workout was finished
/// (`normalizeMicrocycleAfterAdvance`).
fn advance(template: &PlanTemplate, instance: &mut ProgramInstance, session: &WorkoutSession) {
    let engine = ProgramEngine::for_template(template);
    let result = engine.conclude(template, instance, session).expect("1.x concludes");
    instance.states = result.updated_states;
    instance.engine_state = result.updated_engine_state;
    instance.current_workout_index = result.next_workout_index;
    if result.next_workout_index == 0 {
        let generation = instance.engine_state.microcycle_generation();
        instance.engine_state.0.remove("microcycleOrder");
        if template.engine_config.retest_week_stage().is_some() {
            instance.engine_state.set("workbookScheduleVersion", 1);
        }
        instance.engine_state.set("microcycleGeneration", generation + 1);
    }
}

#[derive(Default)]
struct Outcome {
    workouts: usize,
    same: usize,
    open: usize,
    differs: BTreeMap<Differs, (usize, String)>,
    /// Proposals to raise a max that 1.x would not have acted on, by lift.
    proposed: BTreeMap<String, usize>,
    raised: BTreeMap<String, usize>,
    end: String,
}

/// The weight of a 1.x set; zero stood for "none".
fn old_weight(value: f64) -> Option<f64> {
    (value > 0.0).then_some(value)
}

fn in_unit(exercise: &Exercise, weight: Weight) -> f64 {
    let unit = match exercise.load_unit {
        LoadUnitWire::Lbs => fittin_core::WeightUnit::Lbs,
        _ => fittin_core::WeightUnit::Kg,
    };
    weight.mass().in_unit(unit)
}

/// Compares one set, and says why it differs when it does. `beyond` is for a set that
/// 1.x read from its RPE table with more than 12 reps or an RPE below 6.5.
fn compare(exercise: &Exercise, old: Option<f64>, new: &Target, beyond: bool) -> Option<Differs> {
    let step = exercise.rounding_increment;
    let close = |a: f64, b: f64| (a - b).abs() < 1e-6;
    match (old, new) {
        (None, Target::Open) => None,
        (Some(old), Target::Loaded(suggestion)) => {
            let new = in_unit(exercise, suggestion.total());
            if close(old, new) {
                return None;
            }
            if beyond {
                assert!(new < old, "{}: 1.x {old}, 2.0 {new}", exercise.id);
                return Some(Differs::ChartGoesOn);
            }
            let load = &suggestion.load;
            let exact = in_unit(exercise, load.exact().to_weight(load.unit()));
            assert!(
                (old - exact).abs() <= step + 1e-6 && close((old - new).abs(), step),
                "{}: 1.x {old}, 2.0 {new} from {exact}: more than rounding",
                exercise.id
            );
            let halfway = close((exact / step).fract(), 0.5);
            Some(if halfway && old > new { Differs::HalfwayLighter } else { Differs::RoundedOnce })
        }
        (Some(_), Target::Open) if beyond => Some(Differs::NoChartRow),
        (old, new) => panic!("{}: 1.x {old:?}, 2.0 {new:?}", exercise.id),
    }
}

fn train(template: &PlanTemplate, lifter: Lifter, workouts: usize) -> Outcome {
    let mut instance = first_day(template);
    let Imported { program, checkpoint, .. } = import(template, &instance);
    assert_eq!(check(&program), vec![], "{}", template.id);
    let mut state: State = start(&program, &checkpoint);
    let engine = ProgramEngine::for_template(template);
    let gym = Steps::of(template);
    let mut outcome = Outcome::default();

    for step in 0..workouts {
        let old_workout =
            template.workout_by_index(instance.current_workout_index).expect("a workout");
        let mut session =
            engine.build_session(template, &instance, old_workout).expect("1.x builds");
        let Some(day) = next_day(&program, &state) else {
            assert!(state.finished);
            let week = instance.engine_state.current_week_index().unwrap_or(0);
            outcome.end = format!(
                "2.0 is finished after {step} workouts; 1.x goes on in its week {} with the last week's sets (B1)",
                week + 1
            );
            break;
        };
        assert_eq!(day.day as usize, instance.current_workout_index, "{} step {step}", template.id);
        let plan: PlannedDay = plan_day(&program, &state, day, &gym).expect("the day exists");
        assert_eq!(plan.slots.len(), session.exercises.len(), "{} step {step}", template.id);

        let mut slots = Vec::new();
        for (old, new) in session.exercises.iter_mut().zip(&plan.slots) {
            let exercise = template.find_exercise(&old.id).expect("in the plan");
            let old_stage =
                exercise.stages.iter().find(|stage| stage.id == old.stage_id).expect("its stage");
            assert_eq!(old.sets.len(), new.sets.len(), "{} step {step}", old.id);
            let last_work =
                old.sets.iter().rposition(|set| set.role == SetRole::Working).unwrap_or(0);
            // What the lifter puts on the bar when no weight is given.
            let chosen = round_to_increment(
                old.sets
                    .iter()
                    .filter_map(|set| old_weight(set.target_weight))
                    .fold(0.0, f64::max)
                    .max(30.0 + 2.5 * step as f64),
                exercise.rounding_increment,
            );
            let weighted = exercise.load_unit != LoadUnitWire::Bodyweight;
            let mut sets = Vec::new();
            for (index, (old_set, new_set)) in old.sets.iter_mut().zip(&new.sets).enumerate() {
                let old_target = old_weight(old_set.target_weight).filter(|_| weighted);
                let written = &old_stage.sets[index];
                let beyond = !old_stage.engine_config.uses_fixed_base()
                    && (written.intensity <= 0.001 || written.intensity == 1.0)
                    && written.target_rpe.is_some_and(|rpe| rpe < 6.5 || written.target_reps > 12);
                let differs = compare(exercise, old_target, &new_set.target, beyond);
                match (differs, old_target) {
                    (Some(why), _) => {
                        let shown = |weight: Option<f64>| match weight {
                            Some(weight) => weight.to_string(),
                            None => "none".to_string(),
                        };
                        let example = format!(
                            "workout {}, {} set {}: 1.x {}, 2.0 {}",
                            step + 1,
                            old.id,
                            index + 1,
                            shown(old_target),
                            shown(new_set.target.weight().map(|weight| in_unit(exercise, weight)))
                        );
                        let entry = outcome.differs.entry(why).or_insert((0, example));
                        entry.0 += 1;
                    }
                    (None, Some(_)) => outcome.same += 1,
                    (None, None) => outcome.open += 1,
                }

                let reps =
                    lifter.reps(step, index == last_work, old_set.is_amrap, old_set.target_reps);
                // Each engine's lifter loads what that engine says; a weight that only
                // one of them gives, or neither, is the same on both sides.
                let old_does = old_target.unwrap_or(if weighted { chosen } else { 0.0 });
                let new_does = match (new_set.target.weight(), weighted) {
                    (Some(weight), _) => Some(weight),
                    (None, true) => Weight::kg(old_does),
                    (None, false) => None,
                };
                old_set.weight = old_does;
                old_set.completed_reps = reps;
                old_set.is_completed = true;
                sets.push(SetDone {
                    role: new_set.role,
                    planned: Some(new_set.copy()),
                    done: Some(Performed { weight: new_does, reps: reps as u32, rpe: None }),
                });
                assert_eq!(new_set.role == Role::Work, old_set.role == SetRole::Working);
                if let Reps::Fixed(planned) | Reps::Amrap { min: planned, .. } = new_set.reps {
                    assert_eq!(i64::from(planned), old_set.target_reps);
                }
            }
            slots.push(SlotDone { slot: new.slot, sets });
        }

        advance(template, &mut instance, &session);
        let workout = Workout { id: format!("w{step}"), day, slots };
        apply(&program, &mut state, &Event::Workout(workout));
        // A proposal is accepted where 1.x raised the weight by itself, and declined
        // where 1.x ignored the rule (audit B8), so that the loads stay comparable.
        for proposal in state.proposals.clone() {
            let accept = template
                .find_exercise(&proposal.lift)
                .is_some_and(|exercise| exercise.training_max_lift.is_none());
            let count = if accept { &mut outcome.raised } else { &mut outcome.proposed };
            *count.entry(proposal.lift.clone()).or_default() += 1;
            let decide = Change::Decide { proposal: proposal.id.clone(), accept };
            apply(&program, &mut state, &Event::Change(decide));
        }
        assert!(state.proposals.is_empty());
        outcome.workouts += 1;
    }
    outcome
}

fn report(template: &PlanTemplate, workouts: usize) -> String {
    let mut out = format!("{}\n", template.id);
    for lifter in [Lifter::AsPlanned, Lifter::Strong, Lifter::Misses] {
        let outcome = train(template, lifter, workouts);
        writeln!(out, "\n{lifter:?}: {} workouts", outcome.workouts).unwrap();
        writeln!(out, "  sets with the same weight: {}", outcome.same).unwrap();
        writeln!(out, "  sets without a weight in both: {}", outcome.open).unwrap();
        for (why, (count, example)) in &outcome.differs {
            writeln!(out, "  {}: {count} sets, first in {example}", why.text()).unwrap();
        }
        for (lift, count) in &outcome.raised {
            writeln!(out, "  max raised as in 1.x: {lift} x{count}").unwrap();
        }
        for (lift, count) in &outcome.proposed {
            writeln!(
                out,
                "  proposed where 1.x ignored the rule (B8), declined here: {lift} x{count}"
            )
            .unwrap();
        }
        if !outcome.end.is_empty() {
            writeln!(out, "  {}", outcome.end).unwrap();
        }
    }
    out
}

#[test]
fn every_built_in_plan_gives_the_1x_loads_except_for_the_intended_differences() {
    for template in builtin::all().unwrap() {
        // Long enough to pass the end of a periodized plan, and two GZCLP retest weeks.
        let workouts = match template.engine_family {
            EngineFamily::PeriodizedTm => 80,
            _ => 110,
        };
        let report = report(&template, workouts);
        let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("tests/snapshots/import_parity")
            .join(format!("{}.txt", template.id));
        if std::env::var_os("FITTIN_WRITE_SNAPSHOTS").is_some() {
            std::fs::create_dir_all(path.parent().unwrap()).unwrap();
            std::fs::write(&path, &report).unwrap();
        }
        // A checkout on Windows may have turned the line ends into "\r\n".
        let stored = std::fs::read_to_string(&path).unwrap_or_default().replace("\r\n", "\n");
        assert!(
            stored == report,
            "{} is out of date; run: FITTIN_WRITE_SNAPSHOTS=1 cargo test -p fittin-engine --test import_parity\n{report}",
            path.display()
        );
    }
}
