//! The first weights of a program, for the lifter to look at before the start
//! (`Request::StartReview`).
//!
//! Where the program asks for a weight, one is suggested from what the lifter has done,
//! in the way of 1.6 (`lib/src/domain/starting_load_estimator.dart`): enough reps are kept
//! in reserve, and the less is known, the lighter it is made. It is only used when the
//! lifter agrees, and it always says which set it rests on.

use std::collections::BTreeMap;

use fittin_core::{Equipment, Loads, OneRepMaxFormula, Pick, Rpe, Weight, weight_for_reps};
use fittin_engine::run::{Performed, State, Timeline, working_weight};
use fittin_library::{Exercise, Family, Found, LoadMeaning, built_in};
use fittin_plan::program::{Program, Reps, Role, Slot, Start, Track};

use crate::convert::{done, ms, reps, weight};
use crate::numbers::{e1rm, timed};
use crate::place::Place;
use crate::program::{groups_of, lift_named};
use crate::wire::{
    ExerciseName, Failure, FirstWeight, FirstWeightSource, LiftMax, NoSuggestion, Suggestion,
    SuggestionBasis, Sureness, TrackWeight,
};
use crate::workout::track_name;
use crate::{Core, Shown};

/// How many reps a first set should leave when the program says nothing about it.
const REPS_IN_RESERVE: u32 = 3;
/// The formulas are not good for more reps than this.
const MAX_REPS: u32 = 15;
/// After this many days the lifter may have lost some of it.
const OLD: i64 = 90 * 24 * 60 * 60 * 1000;

/// A work set that was done.
#[derive(Debug, Clone, Copy)]
struct Done {
    set: Performed,
    at: i64,
}

impl Done {
    /// How many reps it shows the lifter can do with this weight.
    fn could_do(&self) -> u32 {
        self.set.reps + self.set.rpe.map_or(0, in_reserve)
    }
}

/// Whole reps that are left at this RPE.
fn in_reserve(rpe: Rpe) -> u32 {
    (10.0 - rpe.value()).floor() as u32
}

/// What a suggestion rests on, before it is made lighter.
struct Basis<'a> {
    weight: Weight,
    basis: SuggestionBasis,
    sure: Sureness,
    from: &'a Done,
    max: Option<Weight>,
}

impl Core {
    pub(crate) fn start_review(
        &self,
        program: &str,
        entered: &[LiftMax],
        weights: &[TrackWeight],
    ) -> Result<Vec<FirstWeight>, Failure> {
        let (program, checkpoint) = self.beginning(program, entered, weights)?;
        let state = Timeline::default().replay(&program, &checkpoint).state;
        let review = Review {
            program: &program,
            state: &state,
            shown: &self.shown()?,
            place: &self.place()?,
            done: self.work_done()?,
            now: self.now_ms(),
        };
        let mut found: Vec<FirstWeight> = Vec::new();
        let weeks = program.blocks.iter().flat_map(|block| &block.weeks);
        for slot in weeks.flat_map(|week| &week.days).flat_map(|day| &day.slots) {
            let track = slot.track.as_deref();
            let track = program.tracks.iter().find(|known| Some(known.id.as_str()) == track);
            let Some(track) = track else { continue };
            if !found.iter().any(|first| first.track == track.id) {
                found.push(review.first_weight(slot, track));
            }
        }
        Ok(found)
    }

    /// Every work set with a weight the lifter ever did, by the exercise's id in the library.
    fn work_done(&self) -> Result<BTreeMap<String, Vec<Done>>, Failure> {
        let shown = self.shown()?;
        let mut found: BTreeMap<String, Vec<Done>> = BTreeMap::new();
        for row in self.store.finished_workouts()? {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            for entry in workout.entries.iter().filter(|entry| !timed(entry)) {
                let work = entry.sets.iter().filter(|set| set.role == Role::Work);
                let sets = work.filter_map(|set| set.done).filter(|done| {
                    done.reps > 0 && done.weight.is_some_and(|weight| !weight.is_zero())
                });
                let sets = sets.map(|set| Done { set, at: workout.started_at });
                found.entry(shown.known_id(&entry.exercise)).or_default().extend(sets);
            }
        }
        Ok(found)
    }
}

struct Review<'a> {
    program: &'a Program,
    state: &'a State,
    shown: &'a Shown,
    place: &'a Place,
    done: BTreeMap<String, Vec<Done>>,
    now: i64,
}

impl Review<'_> {
    fn first_weight(&self, slot: &Slot, track: &Track) -> FirstWeight {
        let equipment = self.place.equipment_for(&slot.exercise);
        let loading = self.place.loading(&slot.exercise);
        let (groups, _) = groups_of(self.program, slot);
        let first = groups.iter().find(|group| group.role == Role::Work);
        let entered = self.state.tracks.get(&track.id).is_some_and(|at| at.weight.is_some());
        let known = working_weight(self.program, self.state, &track.id);
        let (weight, source) = match &track.start {
            _ if entered => (known, FirstWeightSource::Entered),
            Start::Weight(_) => (known, FirstWeightSource::Program),
            Start::OfMax { lift, share } => {
                let max = fittin_engine::run::max_of(self.program, self.state, lift);
                let source = FirstWeightSource::OfMax {
                    lift: lift_named(self.program, Some(lift), &self.shown.language).0,
                    percent: share.as_percent(),
                    max: max.map(|max| weight(max.weight())),
                };
                (known, source)
            }
            Start::OfTrack { track, share } => {
                let track = track_name(self.program, track, self.shown);
                (known, FirstWeightSource::OfTrack { track, percent: share.as_percent() })
            }
            Start::Ask => {
                let wanted = first.map(|group| (group.reps, group.rpe));
                match self.suggested(slot, wanted, equipment) {
                    Ok((weight, suggestion)) => {
                        (Some(weight), FirstWeightSource::Suggested(suggestion))
                    }
                    Err(why) => (None, FirstWeightSource::Unknown { why }),
                }
            }
        };
        // What the lifter entered and what is suggested can be made already.
        let made = |weight: Weight| match equipment {
            Some(equipment) if !entered => equipment.nearest(weight.mass()).weight(),
            _ => weight,
        };
        FirstWeight {
            track: track.id.clone(),
            exercise: self.shown.exercise_name(&slot.exercise),
            equipment: loading.kind.map(Into::into),
            per_hand: loading.per_hand,
            tier: slot.tier.clone(),
            reps: first.map(|group| reps(group.reps)),
            weight: weight.map(|weight| crate::convert::weight(made(weight))),
            source,
        }
    }

    fn suggested(
        &self,
        slot: &Slot,
        wanted: Option<(Reps, Option<Rpe>)>,
        equipment: Option<&Equipment>,
    ) -> Result<(Weight, Suggestion), NoSuggestion> {
        let known = match self.shown.library.find(&slot.exercise.id, slot.exercise.names()) {
            Some(Found::Choice(_)) => return Err(NoSuggestion::Choice),
            Some(Found::Exercise(known)) => Some(known),
            None => None,
        };
        let no_weight = [LoadMeaning::Bodyweight, LoadMeaning::BandResistance];
        if known.is_some_and(|known| no_weight.contains(&known.load)) {
            return Err(NoSuggestion::NoWeight);
        }
        let (wanted, rpe) = wanted.ok_or(NoSuggestion::NothingDone)?;
        let reps = match wanted {
            Reps::Fixed(reps) | Reps::Range { min: reps, .. } | Reps::Amrap { min: reps, .. } => {
                reps + rpe.map_or(REPS_IN_RESERVE, in_reserve)
            }
            Reps::Seconds(_) => return Err(NoSuggestion::NoWeight),
        };
        let basis = self.basis(&self.shown.known_id(&slot.exercise), known, reps)?;
        let less_percent = match basis.sure {
            Sureness::High => 5.0,
            Sureness::Medium => 10.0,
            Sureness::Low => 15.0,
        };
        let lighter =
            Weight::new(basis.weight.value() * (100.0 - less_percent) / 100.0, basis.weight.unit());
        let lighter = lighter.ok_or(NoSuggestion::TooLight)?;
        let made = match equipment {
            None => lighter,
            Some(equipment) => at_most(equipment, lighter).ok_or(NoSuggestion::TooLight)?,
        };
        let suggestion = Suggestion {
            basis: basis.basis,
            sure: basis.sure,
            less_percent,
            done: done(basis.from.set),
            done_at: ms(basis.from.at),
            max: basis.max.map(weight),
        };
        Ok((made, suggestion))
    }

    /// The weight the lifter can do for `reps`, as far as the sets of the exercise tell, or
    /// else those of the main lift it goes with.
    fn basis(
        &self,
        id: &str,
        known: Option<&Exercise>,
        reps: u32,
    ) -> Result<Basis<'_>, NoSuggestion> {
        let formula = self.shown.formula;
        let machine = known.is_some_and(|known| {
            matches!(known.load, LoadMeaning::MachineStack | LoadMeaning::CableStack)
        });
        if let Some(own) = self.done.get(id) {
            if let Some(from) = heaviest(own.iter().filter(|done| done.could_do() >= reps))
                && let Some(weight) = from.set.weight
            {
                let sure = self.sure(Sureness::High, from, machine);
                return Ok(Basis {
                    weight,
                    basis: SuggestionBasis::SameReps,
                    sure,
                    from,
                    max: None,
                });
            }
            // A one-rep max of what hangs from a belt says nothing about the lifter's reps.
            let added =
                known.is_some_and(|known| known.load == LoadMeaning::BodyweightPlusExternal);
            if let Some((max, from)) = best_max(own, formula).filter(|_| !added) {
                let single = from.set.reps == 1;
                let basis =
                    if single { SuggestionBasis::ActualMax } else { SuggestionBasis::EstimatedMax };
                let sure = match from.set.reps {
                    1 if known.is_some() => Sureness::High,
                    1..=5 => Sureness::Medium,
                    _ => Sureness::Low,
                };
                let weight = for_reps(max, reps, formula)?;
                let sure = self.sure(sure, from, machine || reps > 10);
                return Ok(Basis { weight, basis, sure, from, max: Some(max) });
            }
        }
        if machine {
            return Err(NoSuggestion::Machine);
        }
        let usual = known.and_then(|known| known.ratio).ok_or(NoSuggestion::NothingDone)?;
        let lift = main_lift(usual.anchor).ok_or(NoSuggestion::NothingDone)?;
        let sets = self.done.get(&lift.id).map_or(&[][..], Vec::as_slice);
        let (max, from) = best_max(sets, formula).ok_or(NoSuggestion::NothingDone)?;
        let share = Weight::new(max.value() * usual.center, max.unit());
        let basis = SuggestionBasis::MainLift {
            lift: ExerciseName {
                id: lift.id.clone(),
                name: lift.short_name(&self.shown.language).to_string(),
            },
            percent: usual.center * 100.0,
        };
        Ok(Basis {
            weight: for_reps(share.ok_or(NoSuggestion::NothingDone)?, reps, formula)?,
            basis,
            sure: Sureness::Low,
            from,
            max: Some(max),
        })
    }

    /// Less sure of a set that is long ago, and of a number that is not the same everywhere.
    fn sure(&self, sure: Sureness, from: &Done, doubtful: bool) -> Sureness {
        if doubtful || self.now - from.at > OLD { Sureness::Low } else { sure }
    }
}

/// The heaviest of these, and of equal ones the last.
fn heaviest<'a>(sets: impl Iterator<Item = &'a Done>) -> Option<&'a Done> {
    sets.max_by_key(|done| (done.set.weight.map(Weight::mass), done.at))
}

/// The highest estimated one-rep max, and the set it is of.
fn best_max(sets: &[Done], formula: OneRepMaxFormula) -> Option<(Weight, &Done)> {
    let maxes = sets.iter().filter_map(|done| Some((e1rm(&done.set, formula)?, done)));
    maxes.max_by_key(|(max, done)| (max.mass(), done.at))
}

fn for_reps(max: Weight, reps: u32, formula: OneRepMaxFormula) -> Result<Weight, NoSuggestion> {
    if reps > MAX_REPS {
        return Err(NoSuggestion::TooManyReps);
    }
    weight_for_reps(formula, max.value(), reps)
        .and_then(|weight| Weight::new(weight, max.unit()))
        .ok_or(NoSuggestion::NothingDone)
}

/// The heaviest weight that can be made and is not above this one.
fn at_most(equipment: &Equipment, wanted: Weight) -> Option<Weight> {
    let mass = wanted.mass();
    let near = equipment.nearest(mass);
    let loaded = if near.total <= mass { near } else { equipment.load(mass, Pick::Lighter)? };
    Some(loaded.weight()).filter(|weight| !weight.is_zero())
}

fn main_lift(family: Family) -> Option<&'static Exercise> {
    built_in().iter().find(|exercise| exercise.competition && exercise.family == Some(family))
}
