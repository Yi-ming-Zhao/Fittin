//! How the weight of an exercise moves, chosen from a short list instead of written as
//! rules. A pattern is only a way to write and to read a track: the program keeps rules.

use fittin_core::{Ratio, Rpe, Weight};

use super::model::{Rule, Slot, Stage, Start, Then, Track, When};
use super::sets::{Load, Reps, Role, SetGroup, Sets};

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Pattern {
    /// The lifter chooses the weight every time.
    Choose,
    /// The weights are shares of a max. With `raise`, a session with every set done asks to
    /// raise it.
    OfMax { raise: Option<Weight> },
    /// The working weight stays until the lifter changes it.
    Stay,
    /// More weight after a session with every set done.
    AddWeight { add: Weight, back: Option<StepBack> },
    /// First more reps; more weight when every set is at the top of its range.
    RepsFirst { add: Weight },
    /// More weight when every set was done and none was harder than planned.
    ByRpe { add: Weight },
    /// More weight while every set is done; after a miss, the same weight with fewer reps.
    /// After a miss on the last step, back to the first with `less` taken off.
    Steps { add: Weight, less: Ratio },
}

/// Less weight after some sessions in a row with a missed set.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct StepBack {
    pub misses: u32,
    pub less: Ratio,
}

/// The most sessions in a row a [`StepBack`] can wait for.
pub const MAX_MISSES: u32 = 5;
/// The steps of a new ladder.
const STEPS: usize = 3;
/// For sets that get a share of a max, or an RPE, and had none.
const SHARE: f64 = 75.0;
const RPE: f64 = 8.0;

impl Pattern {
    /// The pattern of a slot on this track, or `None` when its rules are none of these.
    pub fn of(slot: &Slot, track: Option<&Track>) -> Option<Self> {
        let Some(track) = track else { return without_track(slot) };
        if slot.rules.is_empty() { Self::of_track(track, !slot.sets.is_empty()) } else { None }
    }

    /// The pattern of a track. An exercise with `own_sets` takes no step of a ladder.
    pub fn of_track(track: &Track, own_sets: bool) -> Option<Self> {
        let (first, last) = (track.stages.first()?, track.stages.last()?);
        let add = first.rules.iter().flat_map(|rule| &rule.then).find_map(|then| match then {
            Then::Add(add) => Some(*add),
            _ => None,
        });
        let less = last.rules.iter().flat_map(|rule| &rule.then).find_map(|then| match then {
            Then::Scale(share) => share.rest(),
            _ => None,
        });
        let mut patterns = vec![Self::Stay];
        if let Some(add) = add {
            let one_table = track.stages.iter().all(|stage| stage.groups == first.groups);
            patterns.extend([
                Self::AddWeight { add, back: None },
                Self::RepsFirst { add },
                Self::ByRpe { add },
            ]);
            if let Some(less) = less.filter(|_| one_table) {
                let back = StepBack { misses: track.stages.len() as u32, less };
                patterns.push(Self::AddWeight { add, back: Some(back) });
            }
            if let Some(less) = less.filter(|_| !own_sets) {
                patterns.push(Self::Steps { add, less });
            }
        }
        let ids: Vec<&str> = track.stages.iter().map(|stage| stage.id.as_str()).collect();
        let rules: Vec<&Vec<Rule>> = track.stages.iter().map(|stage| &stage.rules).collect();
        patterns.into_iter().find(|pattern| {
            let own = pattern.rules(&ids);
            own.iter().collect::<Vec<_>>() == rules
        })
    }

    /// The slot and its track with this pattern. The sets stay, and are written so that
    /// their weights fit it. A slot without a track gets one with the id `new_track`.
    pub fn apply(
        &self,
        slot: &Slot,
        track: Option<&Track>,
        new_track: &str,
    ) -> (Slot, Option<Track>) {
        let first = track.and_then(|track| track.stages.first());
        let of_stage = slot.sets.is_empty() && first.is_some_and(|stage| !stage.groups.is_empty());
        let sets = if of_stage { first.map_or(&[][..], |stage| &stage.groups) } else { &slot.sets };
        let slot = Slot { rules: Vec::new(), ..slot.clone() };
        if let Self::Choose | Self::OfMax { .. } = self {
            return (self.without(slot, track, sets), None);
        }
        let (start, mut sets) = match track {
            Some(track) => (track.start.clone(), sets.to_vec()),
            None => on_track(sets, slot.lift.as_deref()),
        };
        for group in sets.iter_mut().filter(|group| group.role == Role::Work) {
            match self {
                Self::RepsFirst { .. } => group.reps = range(group.reps),
                Self::ByRpe { .. } => group.rpe = group.rpe.or(Rpe::new(RPE)),
                _ => {}
            }
        }
        let ladder = matches!(self, Self::Steps { .. });
        let in_stage = if of_stage || ladder { sets.clone() } else { Vec::new() };
        let mut stages = match (self, track) {
            (Self::Steps { .. }, Some(track)) if is_ladder(track) => track.stages.clone(),
            (Self::Steps { .. }, _) => ladder_of(in_stage),
            _ => {
                let id = first.map_or("sets", |stage| stage.id.as_str());
                let name = first.map(|stage| (stage.name.clone(), stage.translations.clone()));
                tries(id, name.unwrap_or_default(), &in_stage, self.tries())
            }
        };
        let ids: Vec<String> = stages.iter().map(|stage| stage.id.clone()).collect();
        let ids: Vec<&str> = ids.iter().map(String::as_str).collect();
        for (stage, rules) in stages.iter_mut().zip(self.rules(&ids)) {
            stage.rules = rules;
        }
        let id = track.map_or(new_track, |track| track.id.as_str()).to_string();
        let sets = if of_stage || ladder { Vec::new() } else { sets };
        (Slot { track: Some(id.clone()), sets, ..slot }, Some(Track { id, start, stages }))
    }

    /// How many stages with the same sets it takes to count the misses.
    fn tries(&self) -> usize {
        match self {
            Self::AddWeight { back: Some(back), .. } => back.misses.clamp(1, MAX_MISSES) as usize,
            _ => 1,
        }
    }

    /// The rules of each stage.
    fn rules(&self, stages: &[&str]) -> Vec<Vec<Rule>> {
        let first = stages.first().copied().unwrap_or_default();
        let go = |stage: &str| Then::GoToStage(stage.to_string());
        let ladder = |at: usize, add: Weight, less: Ratio, restart: bool| {
            let mut done = vec![Then::Add(add)];
            if restart && at > 0 {
                done.push(go(first));
            }
            let missed = match stages.get(at + 1) {
                Some(next) => vec![go(next)],
                None => {
                    let mut back = vec![Then::Scale(less.rest().unwrap_or(Ratio::ONE))];
                    if at > 0 {
                        back.push(go(first));
                    }
                    back
                }
            };
            vec![
                Rule { when: When::AllSetsDone, then: done },
                Rule { when: When::AnySetMissed, then: missed },
            ]
        };
        let only = |when: When, add: Weight| vec![Rule { when, then: vec![Then::Add(add)] }];
        let of = |at: usize| match self {
            Self::Choose | Self::OfMax { .. } | Self::Stay => Vec::new(),
            Self::AddWeight { add, back: None } => only(When::AllSetsDone, *add),
            Self::AddWeight { add, back: Some(back) } => ladder(at, *add, back.less, true),
            Self::RepsFirst { add } => only(When::TopOfRange, *add),
            Self::ByRpe { add } => {
                only(When::All(vec![When::AllSetsDone, When::RpeAsPlanned]), *add)
            }
            Self::Steps { add, less } => ladder(at, *add, *less, false),
        };
        (0..stages.len()).map(of).collect()
    }

    /// The slot without a working weight.
    fn without(&self, slot: Slot, track: Option<&Track>, sets: &[SetGroup]) -> Slot {
        let start = track.map(|track| &track.start);
        let (of, lift) = match start {
            Some(Start::OfMax { lift, share }) => (Some(*share), Some(lift.clone())),
            _ => (None, None),
        };
        let lift = slot.lift.clone().or(lift);
        let work = |group: &&SetGroup| group.role == Role::Work;
        let top = sets.iter().find(work).map(|group| group.load);
        let mut sets = sets.to_vec();
        let rules = match self {
            Self::OfMax { raise } => {
                let share = of.or(Ratio::percent(SHARE)).unwrap_or(Ratio::ONE);
                let any = sets.iter().any(|group| matches!(group.load, Load::OfMax(_)));
                for group in &mut sets {
                    group.load = match group.load {
                        Load::OfWorking(part) => Load::OfMax(times(share, part)),
                        Load::Open | Load::Fixed(_) if !any && group.role == Role::Work => {
                            Load::OfMax(share)
                        }
                        load => load,
                    };
                }
                let raise = raise.zip(lift.clone());
                let raise = raise.map(|(by, lift)| Rule {
                    when: When::AllSetsDone,
                    then: vec![Then::RaiseMax { lift, by }],
                });
                raise.into_iter().collect()
            }
            _ => {
                let mut first = true;
                for group in &mut sets {
                    let lighter = top.and_then(|top| part(group.load, top));
                    group.load = match (group.load, lighter) {
                        (Load::OfTopSet(share), _) => Load::OfTopSet(share),
                        (_, Some(share)) if group.role == Role::Work && !first => {
                            if share < Ratio::ONE { Load::OfTopSet(share) } else { Load::Open }
                        }
                        _ => Load::Open,
                    };
                    first &= group.role != Role::Work;
                }
                Vec::new()
            }
        };
        Slot { lift, track: None, sets, rules, ..slot }
    }
}

fn without_track(slot: &Slot) -> Option<Pattern> {
    let of_max =
        |group: &SetGroup| group.role == Role::Work && matches!(group.load, Load::OfMax(_));
    let of_max = slot.sets.iter().any(of_max);
    match slot.rules.as_slice() {
        [] if of_max => Some(Pattern::OfMax { raise: None }),
        [] => Some(Pattern::Choose),
        [Rule { when: When::AllSetsDone, then }] => match then.as_slice() {
            [Then::RaiseMax { lift, by }] if of_max && Some(lift) == slot.lift.as_ref() => {
                Some(Pattern::OfMax { raise: Some(*by) })
            }
            _ => None,
        },
        _ => None,
    }
}

/// The first weight of a new track, and the sets as shares of its working weight.
fn on_track(sets: &[SetGroup], lift: Option<&str>) -> (Start, Vec<SetGroup>) {
    let top = sets.iter().find(|group| group.role == Role::Work).map(|group| group.load);
    let start = match (top, lift) {
        (Some(Load::OfMax(share)), Some(lift)) => Start::OfMax { lift: lift.to_string(), share },
        (Some(Load::Fixed(weight)), _) => Start::Weight(weight),
        _ => Start::Ask,
    };
    let sets = sets.iter().map(|group| {
        let load = match group.load {
            Load::Open if group.role == Role::Work => Load::OfWorking(Ratio::ONE),
            load => match top.and_then(|top| part(load, top)) {
                Some(share) => Load::OfWorking(share),
                None => load,
            },
        };
        SetGroup { load, ..group.clone() }
    });
    (start, sets.collect())
}

/// `load` as a share of `top`, to the half percent, when both are of the same kind.
fn part(load: Load, top: Load) -> Option<Ratio> {
    let share = |part: f64, whole: f64| {
        (whole > 0.0).then(|| Ratio::percent((part / whole * 200.0).round() / 2.0)).flatten()
    };
    match (load, top) {
        (Load::OfMax(part), Load::OfMax(whole))
        | (Load::OfWorking(part), Load::OfWorking(whole)) => {
            share(part.as_percent(), whole.as_percent())
        }
        (Load::Fixed(part), Load::Fixed(whole)) => {
            share(part.mass().nanograms() as f64, whole.mass().nanograms() as f64)
        }
        _ => None,
    }
}

fn times(a: Ratio, b: Ratio) -> Ratio {
    let half = (a.as_percent() * b.as_percent() / 100.0 * 2.0).round() / 2.0;
    Ratio::percent(half).unwrap_or(a)
}

/// Room for more reps: from 8 on four more, below that two.
fn range(reps: Reps) -> Reps {
    match reps {
        Reps::Fixed(min) | Reps::Amrap { min, .. } => {
            Reps::Range { min, max: min + if min >= 8 { 4 } else { 2 } }
        }
        Reps::Range { .. } | Reps::Seconds(_) => reps,
    }
}

type Name = (String, std::collections::BTreeMap<String, String>);

/// The same sets once for each miss that is counted.
fn tries(id: &str, (name, translations): Name, groups: &[SetGroup], count: usize) -> Vec<Stage> {
    let stage = |at: usize| {
        let (id, name, translations) = match at {
            0 => (id.to_string(), name.clone(), translations.clone()),
            _ => {
                let zh = ("zh".to_string(), format!("第 {} 次", at + 1));
                (format!("{id}-try-{}", at + 1), format!("Try {}", at + 1), [zh].into())
            }
        };
        Stage { id, name, translations, groups: groups.to_vec(), rules: Vec::new() }
    };
    (0..count).map(stage).collect()
}

/// Whether the stages are steps: more than one, with different sets.
fn is_ladder(track: &Track) -> bool {
    track.stages.windows(2).any(|pair| pair[0].groups != pair[1].groups)
}

/// Steps with fewer reps each: 3 x 5, 4 x 3, 5 x 2, or 3 x 10, 3 x 8, 3 x 6.
fn ladder_of(groups: Vec<SetGroup>) -> Vec<Stage> {
    let mut steps = vec![groups];
    while steps.len() < STEPS {
        let last = &steps[steps.len() - 1];
        let next: Vec<SetGroup> = last.iter().map(fewer).collect();
        if next == *last {
            break;
        }
        steps.push(next);
    }
    let stage = |(at, groups)| Stage {
        id: format!("step-{at}"),
        name: String::new(),
        translations: Default::default(),
        groups,
        rules: Vec::new(),
    };
    (1..).zip(steps).map(stage).collect()
}

fn fewer(group: &SetGroup) -> SetGroup {
    let less = |reps: u32| if reps >= 5 { reps - 2 } else { reps.saturating_sub(1).max(1) };
    let reps = match group.reps {
        Reps::Fixed(reps) => Reps::Fixed(less(reps)),
        Reps::Amrap { min, .. } => Reps::Amrap { min: less(min), cap: None },
        Reps::Range { min, max } if less(min) < less(max) => {
            Reps::Range { min: less(min), max: less(max) }
        }
        reps => reps,
    };
    if group.role != Role::Work || reps == group.reps {
        return group.clone();
    }
    let heavy =
        matches!(group.reps, Reps::Fixed(reps) | Reps::Amrap { min: reps, .. } if reps <= 6);
    let alone = matches!(group.sets, Sets::Count(1));
    let sets = match group.sets {
        Sets::Count(sets) if heavy && !alone => Sets::Count(sets + 1),
        sets => sets,
    };
    SetGroup { reps, sets, ..group.clone() }
}
