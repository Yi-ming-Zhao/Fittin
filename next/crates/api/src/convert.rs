//! Between the values of the core and the values that cross to the app.

use fittin_core::{Equipment, Loaded, Loads, Mass, Ratio, Rpe, Sides, Suggestion, WorkingLoad};
use fittin_engine::run::{self, DayRef, Performed, PlannedCopy, WeekRef};
use fittin_plan::program as plan;

use crate::wire::{
    DayPlace, DoneSet, DropSet, EquipmentKind, Failure, Formula, Grip, Laterality, Load,
    LoadMeaning, MaxKind, Measurement, Missing, Movement, Muscle, Observed, Outcome, PalettePart,
    Pick, PlateChange, PlateCount, Plates, Position, Reps, Role, TableField, Target, Technique,
    Variation, WeekKind, Weight, WeightUnit, Why,
};

/// Enums that have the same words on both sides, and the way there and back.
macro_rules! same_words {
    ($($library:ident :: $core:ident => $wire:ident { $($word:ident),+ })+) => {$(
        impl From<$library::$core> for $wire {
            fn from(word: $library::$core) -> Self {
                match word {
                    $($library::$core::$word => Self::$word,)+
                }
            }
        }

        impl From<$wire> for $library::$core {
            fn from(word: $wire) -> Self {
                match word {
                    $($wire::$word => Self::$word,)+
                }
            }
        }
    )+};
}
pub(crate) use same_words;

same_words! {
    plan::MaxKind => MaxKind { TrainingMax, OneRepMax, FiveRepMax }
    plan::WeekKind => WeekKind { Normal, Deload, Taper, Test }
    fittin_tables::Field => TableField { Date, Time, Workout, WorkoutId, Exercise, ExerciseId, Weight, Unit, Reps, Seconds, Sets, Set, Rpe, Left, Note, Status, Role, Setup, Rest }
    fittin_session::Outcome => Outcome { Missed, Failed, Assisted, Partial }
    fittin_core::Kind => EquipmentKind { Barbell, Dumbbell, Kettlebell, Cable, Machine, Bodyweight, Band, Mixed }
    fittin_library::Movement => Movement { Squat, Hinge, HorizontalPress, VerticalPress, HorizontalPull, VerticalPull, KneeDominant, HipExtension, ElbowFlexion, ElbowExtension, ShoulderAbduction, ShoulderExternalRotation, Locomotion, Core, KneeFlexion, HipAbduction, HipAdduction, HipFlexion, AnklePlantarFlexion, AnkleDorsiflexion, WristFlexion, WristExtension, ShoulderFlexion, HorizontalAdduction, ScapularElevation, OlympicLift }
    fittin_library::Muscle => Muscle { Chest, AnteriorDeltoids, LateralDeltoids, RearDeltoids, Triceps, Biceps, Forearms, Lats, UpperBack, LowerBack, Core, Glutes, Quadriceps, Hamstrings, Calves, Adductors, RotatorCuff, HipFlexors, TibialisAnterior }
    fittin_library::LoadMeaning => LoadMeaning { TotalExternal, PerDumbbell, CableStack, MachineStack, Bodyweight, BodyweightPlusExternal, BandResistance }
    fittin_library::Variation => Variation { TrapBar, SmithMachine, EzBar, SafetyBar, Landmine, Rings, Suspension, MedicineBall, Sled, ResistanceBand }
    fittin_library::Laterality => Laterality { Bilateral, Unilateral, Alternating }
    fittin_library::Grip => Grip { Standard, Pronated, Supinated, Neutral, Mixed, Hook }
    fittin_library::Position => Position { Standing, Seated, Supine, Prone, Incline, Decline, Hanging, Kneeling }
    fittin_library::Measurement => Measurement { Repetitions, Duration, Distance }
    fittin_look::Part => PalettePart { Background, Surface, Foreground, MutedForeground, Accent, AccentInk, Strength, Cardio, Success, Warning, Danger }
    fittin_library::Technique => Technique { Paused, Tempo, DropSet, TwentyOne, Assisted, Explosive, Isometric, Partial, Deficit, Elevated, ConstantTension }
}

pub(crate) fn core_unit(unit: WeightUnit) -> fittin_core::WeightUnit {
    match unit {
        WeightUnit::Kg => fittin_core::WeightUnit::Kg,
        WeightUnit::Lbs => fittin_core::WeightUnit::Lbs,
    }
}

pub(crate) fn wire_unit(unit: fittin_core::WeightUnit) -> WeightUnit {
    match unit {
        fittin_core::WeightUnit::Kg => WeightUnit::Kg,
        fittin_core::WeightUnit::Lbs => WeightUnit::Lbs,
    }
}

pub(crate) fn formula(formula: fittin_core::OneRepMaxFormula) -> Formula {
    use fittin_core::OneRepMaxFormula as Core;
    match formula {
        Core::Epley => Formula::Epley,
        Core::Brzycki => Formula::Brzycki,
        Core::Landers => Formula::Landers,
        Core::Lombardi => Formula::Lombardi,
        Core::Mayhew => Formula::Mayhew,
        Core::Oconner => Formula::Oconner,
        Core::Wathan => Formula::Wathan,
    }
}

pub(crate) fn core_formula(formula: Formula) -> fittin_core::OneRepMaxFormula {
    use fittin_core::OneRepMaxFormula as Core;
    match formula {
        Formula::Epley => Core::Epley,
        Formula::Brzycki => Core::Brzycki,
        Formula::Landers => Core::Landers,
        Formula::Lombardi => Core::Lombardi,
        Formula::Mayhew => Core::Mayhew,
        Formula::Oconner => Core::Oconner,
        Formula::Wathan => Core::Wathan,
    }
}

pub(crate) fn weight(weight: fittin_core::Weight) -> Weight {
    Weight { value: weight.value(), unit: wire_unit(weight.unit()) }
}

/// A weight the app sent. Not every number is one.
pub(crate) fn core_weight(weight: Weight) -> Result<fittin_core::Weight, Failure> {
    fittin_core::Weight::new(weight.value, core_unit(weight.unit))
        .ok_or_else(|| bad(format!("{} is not a weight", weight.value)))
}

pub(crate) fn core_weight_or_none(
    weight: Option<Weight>,
) -> Result<Option<fittin_core::Weight>, Failure> {
    weight.map(core_weight).transpose()
}

pub(crate) fn bad(detail: impl Into<String>) -> Failure {
    Failure::BadRequest { detail: detail.into() }
}

pub(crate) fn day_place(at: DayRef) -> DayPlace {
    DayPlace { round: at.week.round, block: at.week.block, week: at.week.week, day: at.day }
}

pub(crate) fn core_day_place(at: DayPlace) -> DayRef {
    DayRef { week: WeekRef { round: at.round, block: at.block, week: at.week }, day: at.day }
}

/// Milliseconds as the app holds them.
pub(crate) fn ms(at: i64) -> f64 {
    at as f64
}

/// The furthest a date of Dart or JavaScript reaches from 1970, either way, in milliseconds.
const MAX_MS: f64 = 8.64e15;

/// A time the app sent. One that no date of the app can hold is a mistake of the app.
pub(crate) fn core_ms(at: f64) -> Result<i64, Failure> {
    if at.is_nan() || at.abs() > MAX_MS {
        return Err(bad(format!("{at} is not a time")));
    }
    Ok(at as i64)
}

pub(crate) fn share(ratio: Ratio) -> f64 {
    f64::from(ratio.millionths()) / 1_000_000.0
}

pub(crate) fn role(role: plan::Role) -> Role {
    match role {
        plan::Role::Warmup => Role::Warmup,
        plan::Role::Work => Role::Work,
    }
}

pub(crate) fn core_role(role: Role) -> plan::Role {
    match role {
        Role::Warmup => plan::Role::Warmup,
        Role::Work => plan::Role::Work,
    }
}

pub(crate) fn reps(reps: plan::Reps) -> Reps {
    match reps {
        plan::Reps::Fixed(reps) => Reps::Fixed { reps },
        plan::Reps::Range { min, max } => Reps::Range { min, max },
        plan::Reps::Amrap { min, cap } => Reps::Amrap { min, cap },
        plan::Reps::Seconds(seconds) => Reps::Seconds { seconds },
    }
}

pub(crate) fn core_reps(reps: Reps) -> plan::Reps {
    match reps {
        Reps::Fixed { reps } => plan::Reps::Fixed(reps),
        Reps::Range { min, max } => plan::Reps::Range { min, max },
        Reps::Amrap { min, cap } => plan::Reps::Amrap { min, cap },
        Reps::Seconds { seconds } => plan::Reps::Seconds(seconds),
    }
}

pub(crate) fn done(done: Performed) -> DoneSet {
    DoneSet { weight: done.weight.map(weight), reps: done.reps, rpe: done.rpe.map(Rpe::value) }
}

pub(crate) fn performed(done: DoneSet) -> Result<Performed, Failure> {
    let rpe = match done.rpe {
        None => None,
        Some(rpe) => Some(Rpe::new(rpe).ok_or_else(|| bad(format!("{rpe} is not an RPE")))?),
    };
    Ok(Performed { weight: core_weight_or_none(done.weight)?, reps: done.reps, rpe })
}

pub(crate) fn dropped(dropped: &fittin_session::Dropped) -> DropSet {
    DropSet { weight: dropped.weight.map(weight), reps: dropped.reps }
}

pub(crate) fn core_dropped(drop: &DropSet) -> Result<fittin_session::Dropped, Failure> {
    Ok(fittin_session::Dropped { weight: core_weight_or_none(drop.weight)?, reps: drop.reps })
}

pub(crate) fn observed(observed: &fittin_session::Observed) -> Observed {
    Observed {
        left: observed.left,
        outcome: observed.outcome.map(Into::into),
        standard_met: observed.standard_met,
        setup: observed.setup.clone(),
    }
}

pub(crate) fn core_observed(observed: &Observed) -> fittin_session::Observed {
    fittin_session::Observed {
        left: observed.left,
        outcome: observed.outcome.map(Into::into),
        standard_met: observed.standard_met,
        setup: observed.setup.trim().to_string(),
    }
}

pub(crate) fn pick(pick: Pick) -> fittin_core::Pick {
    match pick {
        Pick::Nearest => fittin_core::Pick::Nearest,
        Pick::Heavier => fittin_core::Pick::Heavier,
        Pick::Lighter => fittin_core::Pick::Lighter,
    }
}

fn why(why: fittin_core::Why) -> Why {
    use fittin_core::Why as Core;
    match why {
        Core::Fixed => Why::Fixed,
        Core::PercentOfOneRepMax { share: of, max } => {
            Why::PercentOfOneRepMax { share: share(of), max: weight(max) }
        }
        Core::PercentOfTrainingMax { share: of, max } => {
            Why::PercentOfTrainingMax { share: share(of), max: weight(max) }
        }
        Core::Rpe { reps, rpe, share: of, max } => {
            Why::Rpe { reps, rpe: rpe.value(), share: share(of), max: weight(max) }
        }
        Core::PercentOfTopSet { share: of, top_set, rpe } => Why::PercentOfTopSet {
            share: share(of),
            top_set: weight(top_set),
            rpe: rpe.map(fittin_core::Rpe::value),
        },
        Core::Step { last, by, heavier } => {
            Why::Step { last: weight(last), by: weight(by), heavier }
        }
        Core::PercentOfWorking { share: of, working } => {
            Why::PercentOfWorking { share: share(of), working: weight(working) }
        }
        Core::EmptyBar => Why::EmptyBar,
        Core::WarmUp { share: of, work } => Why::WarmUp { share: share(of), work: weight(work) },
    }
}

/// The plates of a load, when the equipment is loaded with plates.
pub(crate) fn plates(equipment: Option<&Equipment>, loaded: &Loaded) -> Option<Plates> {
    let Some(Equipment::Plates(rack)) = equipment else { return None };
    Some(Plates {
        bar: weight(rack.bar()),
        collar_each: weight(rack.collar_each()),
        both_sides: rack.sides() == Sides::Both,
        per_side: loaded
            .per_side
            .iter()
            .map(|&(plate, count)| PlateCount { plate: weight(plate), count })
            .collect(),
        over_sleeve: rack.over_sleeve(loaded),
    })
}

/// The plates for exactly this weight. Nothing when the equipment cannot make it.
pub(crate) fn plates_for(
    equipment: Option<&Equipment>,
    wanted: fittin_core::Weight,
) -> Option<Plates> {
    let loaded = equipment?.nearest(wanted.mass());
    (loaded.total == wanted.mass()).then(|| plates(equipment, &loaded)).flatten()
}

/// What changes on the bar from one weight to the next. Nothing when the equipment cannot
/// make one of them, or not with plates.
pub(crate) fn plate_changes(
    equipment: Option<&Equipment>,
    before: fittin_core::Weight,
    after: fittin_core::Weight,
) -> Option<Vec<PlateChange>> {
    let Some(Equipment::Plates(rack)) = equipment else { return None };
    let made = |wanted: fittin_core::Weight| {
        let loaded = rack.nearest(wanted.mass());
        (loaded.total == wanted.mass()).then_some(loaded)
    };
    let changes = made(after)?.plate_changes(&made(before)?);
    let change = |(plate, count)| PlateChange { plate: weight(plate), count: count as i32 };
    Some(changes.into_iter().map(change).collect())
}

/// How far it is from the weight of the equipment nearest to `shown` to the next heavier
/// one. Nothing when there is none.
pub(crate) fn step_at(equipment: Option<&Equipment>, shown: fittin_core::Weight) -> Option<Weight> {
    let equipment = equipment?;
    let here = equipment.nearest(shown.mass()).total;
    let next = equipment.load(here, fittin_core::Pick::Heavier)?;
    Some(weight((next.total - here).to_weight(next.weight().unit())))
}

fn exact(load: WorkingLoad) -> Weight {
    weight(load.exact().to_weight(load.unit()))
}

fn loaded(equipment: Option<&Equipment>, suggestion: &Suggestion) -> Load {
    Load {
        weight: weight(suggestion.total()),
        exact: exact(suggestion.load),
        why: why(suggestion.load.why()),
        plates: plates(equipment, &suggestion.loaded),
    }
}

/// A load with what there is here to make it.
pub(crate) fn explained(equipment: Option<&Equipment>, load: WorkingLoad) -> Load {
    match equipment {
        Some(here) => loaded(equipment, &load.on(here)),
        None => {
            Load { weight: exact(load), exact: exact(load), why: why(load.why()), plates: None }
        }
    }
}

pub(crate) fn target(equipment: Option<&Equipment>, target: &run::Target) -> Target {
    match target {
        run::Target::Open => Target::Open,
        run::Target::Missing(what) => Target::Missing {
            what: match what {
                run::Missing::Max => Missing::Max,
                run::Missing::WorkingWeight => Missing::WorkingWeight,
                run::Missing::TopSet => Missing::TopSet,
            },
        },
        run::Target::Exact(load) => Target::Load(explained(None, *load)),
        run::Target::Loaded(suggestion) => Target::Load(loaded(equipment, suggestion)),
    }
}

/// What is left of a suggestion in a workout that cannot be planned again: the weight
/// as the plan named it.
pub(crate) fn target_of_copy(equipment: Option<&Equipment>, planned: &PlannedCopy) -> Target {
    match planned.weight {
        None => Target::Open,
        Some(kept) => Target::Load(Load {
            weight: weight(kept),
            exact: weight(kept),
            why: Why::Fixed,
            plates: plates_for(equipment, kept),
        }),
    }
}

pub(crate) fn mass(wanted: Weight) -> Result<Mass, Failure> {
    Mass::from_f64(wanted.value, core_unit(wanted.unit))
        .ok_or_else(|| bad(format!("{} is not a weight", wanted.value)))
}
