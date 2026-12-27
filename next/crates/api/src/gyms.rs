//! The gyms of the lifter: what each has, which one the weights are rounded for, and what
//! it makes of a weight.

use std::cmp::Reverse;
use std::collections::BTreeMap;
use std::sync::Arc;

use fittin_core::{
    Equipment, Gym, GymDoc, GymError, How, Item, Kind, Listed, ListedError, Loads, Mass,
    PlateStock, Rack, RackError, Row, Sides, WeightUnit, gym,
};
use fittin_session::{Change, Command};
use fittin_store::gyms::StoredGym;

use crate::convert::{
    bad, core_unit, core_weight, core_weight_or_none, mass, pick, plates, weight,
};
use crate::wire::{
    self, BarForm, Converted, ExerciseName, Failure, GymForm, GymProblem, GymSample, GymView,
    PlatePairs, Response, WeightRow,
};
use crate::{Core, Shown};

/// The setting with the id of the gym that weights are rounded for.
const ACTIVE: &str = "gym";
/// What the ids of gyms start with.
const GYM: &str = "gym:";
const DUMBBELLS: &str = "dumbbells";
const KETTLEBELLS: &str = "kettlebells";
/// More bars than any lifter chooses between; each is worked out with all plates.
const MAX_BARS: usize = 20;

/// The id of the usual gym of a unit. A lifter who changes it saves it under this id.
fn usual_id(unit: WeightUnit) -> &'static str {
    match unit {
        WeightUnit::Kg => "gym:kg",
        WeightUnit::Lbs => "gym:lb",
    }
}

/// The dumbbells of a well-equipped gym: 1 to 10 kg by 1 and on to 100 kg by 2.5, or 2.5 to
/// 25 lb by 2.5 and on to 200 lb by 5.
fn dumbbells(unit: WeightUnit) -> Option<Listed> {
    let rows = match unit {
        WeightUnit::Kg => [(1.0, 10.0, 1.0), (12.5, 100.0, 2.5)],
        WeightUnit::Lbs => [(2.5, 25.0, 2.5), (30.0, 200.0, 5.0)],
    };
    let weight = |value| fittin_core::Weight::new(value, unit);
    let rows = rows.map(|(first, last, step)| {
        Some(Row { first: weight(first)?, last: weight(last)?, step: weight(step)? })
    });
    Listed::of_rows(&rows.into_iter().collect::<Option<Vec<_>>>()?).ok()
}

/// A gym nobody described: one bar with the usual plates, and a full row of dumbbells.
pub(crate) fn usual(name: &str, unit: WeightUnit) -> Result<Gym, Failure> {
    let bug = |detail: String| Failure::Bug { detail };
    let mut doc: GymDoc = Gym::standard(name, unit).map_err(|error| bug(error.to_string()))?.into();
    let row = dumbbells(unit).ok_or_else(|| bug("no dumbbells".to_string()))?;
    add_listed(&mut doc, DUMBBELLS, Kind::Dumbbell, row);
    Gym::new(doc).map_err(|error| bug(error.to_string()))
}

fn add_listed(doc: &mut GymDoc, id: &str, kind: Kind, weights: Listed) {
    let item = Item { name: id.to_string(), how: How::Listed { weights } };
    doc.items.insert(id.to_string(), item);
    doc.kinds.insert(kind, id.to_string());
}

/// The part of a gym that the form shows: its bars, dumbbells and kettlebells. What else a
/// gym has stays as it is when the form is saved.
fn in_form(id: &str, item: &Item) -> bool {
    id == DUMBBELLS
        || id == KETTLEBELLS
        || matches!(item.how, How::Plates { sides: Sides::Both, .. })
}

fn rows(doc: &GymDoc, id: &str) -> Vec<WeightRow> {
    let Some(Item { how: How::Listed { weights }, .. }) = doc.items.get(id) else {
        return Vec::new();
    };
    let row = |row: Row| WeightRow {
        first: weight(row.first),
        last: weight(row.last),
        step: weight(row.step),
    };
    weights.rows().into_iter().map(row).collect()
}

fn name_of(exercise: &str, shown: &Shown) -> ExerciseName {
    let known = shown.library.find(exercise, std::iter::empty());
    let name = known.map_or(exercise, |known| known.short_name(&shown.language));
    ExerciseName { id: exercise.to_string(), name: name.to_string() }
}

fn form(doc: &GymDoc, shown: &Shown) -> GymForm {
    let main_bar = doc.kinds.get(&Kind::Barbell).cloned();
    let bar = |(id, item): (&String, &Item)| {
        let How::Plates { base, collar_each, sides: Sides::Both } = item.how else { return None };
        let taken_for = doc.exercises.iter().filter(|(_, item)| item.as_ref() == Some(id));
        Some(BarForm {
            id: id.clone(),
            name: item.name.clone(),
            weight: weight(base),
            collar_each: collar_each.map(weight),
            exercises: taken_for.map(|(exercise, _)| name_of(exercise, shown)).collect(),
        })
    };
    let mut bars: Vec<BarForm> = doc.items.iter().filter_map(bar).collect();
    bars.sort_by_key(|bar| Some(&bar.id) != main_bar.as_ref());
    GymForm {
        name: doc.name.clone(),
        collar_each: weight(doc.collar_each),
        bars,
        main_bar,
        plates: doc
            .plates
            .iter()
            .map(|stock| PlatePairs { plate: weight(stock.plate), pairs: stock.pairs })
            .collect(),
        dumbbells: rows(doc, DUMBBELLS),
        kettlebells: rows(doc, KETTLEBELLS),
    }
}

/// A gym, or why the lifter cannot have it so.
type Made = Result<Gym, Vec<GymProblem>>;

/// The gym of a form. `before`: what was saved under its id, for what the form does not show.
fn made(form: &GymForm, before: Option<&GymDoc>) -> Result<Made, Failure> {
    let mut problems = Vec::new();
    let mut doc = GymDoc {
        name: form.name.trim().to_string(),
        plates: Vec::new(),
        collar_each: core_weight(form.collar_each)?,
        items: BTreeMap::new(),
        kinds: BTreeMap::new(),
        exercises: BTreeMap::new(),
        setups: before.map(|before| before.setups.clone()).unwrap_or_default(),
    };
    if let Some(before) = before {
        let kept = before.items.iter().filter(|(id, item)| !in_form(id, item));
        doc.items = kept.map(|(id, item)| (id.clone(), item.clone())).collect();
        let kinds = before.kinds.iter().filter(|(_, id)| doc.items.contains_key(*id));
        doc.kinds = kinds.map(|(kind, id)| (*kind, id.clone())).collect();
        // Also the exercises the lifter wants not rounded here.
        let exercises = before.exercises.iter();
        let exercises =
            exercises.filter(|(_, id)| id.as_ref().is_none_or(|id| doc.items.contains_key(id)));
        doc.exercises = exercises.map(|(exercise, id)| (exercise.clone(), id.clone())).collect();
    }
    for &PlatePairs { plate, pairs } in form.plates.iter().filter(|stock| stock.pairs > 0) {
        doc.plates.push(PlateStock { plate: core_weight(plate)?, pairs });
    }
    doc.plates.sort_by_key(|stock| Reverse(stock.plate.mass()));
    for bar in &form.bars {
        let how = How::Plates {
            base: core_weight(bar.weight)?,
            collar_each: core_weight_or_none(bar.collar_each)?,
            sides: Sides::Both,
        };
        let item = Item { name: bar.name.trim().to_string(), how };
        if bar.id == DUMBBELLS || doc.items.insert(bar.id.clone(), item).is_some() {
            return Err(bad(format!("the id {} is taken", bar.id)));
        }
        for exercise in &bar.exercises {
            doc.exercises.entry(exercise.id.clone()).or_insert_with(|| Some(bar.id.clone()));
        }
    }
    if form.bars.len() > MAX_BARS {
        problems.push(GymProblem::TooMany);
    }
    if let Some(main) = &form.main_bar {
        doc.kinds.insert(Kind::Barbell, main.clone());
    }
    let listed = [
        (DUMBBELLS, Kind::Dumbbell, &form.dumbbells, GymProblem::Dumbbells),
        (KETTLEBELLS, Kind::Kettlebell, &form.kettlebells, GymProblem::Kettlebells),
    ];
    for (id, kind, rows, problem) in listed {
        if rows.is_empty() {
            continue;
        }
        let row = |row: &WeightRow| -> Result<Row, Failure> {
            Ok(Row {
                first: core_weight(row.first)?,
                last: core_weight(row.last)?,
                step: core_weight(row.step)?,
            })
        };
        match Listed::of_rows(&rows.iter().map(row).collect::<Result<Vec<_>, _>>()?) {
            Ok(weights) => add_listed(&mut doc, id, kind, weights),
            Err(ListedError::TooMany) => problems.push(GymProblem::TooMany),
            Err(_) => problems.push(problem),
        }
    }
    // A gym names only one thing that is wrong with it. The rest is found when that is right.
    let gym = match Gym::new(doc) {
        Ok(gym) if problems.is_empty() => return Ok(Ok(gym)),
        Ok(_) => return Ok(Err(problems)),
        Err(error) => error,
    };
    problems.insert(
        0,
        match gym {
            GymError::Name => GymProblem::Name,
            GymError::ItemName(_) => GymProblem::BarName,
            GymError::TooMany | GymError::Rack { error: RackError::TooManyPlates, .. } => {
                GymProblem::TooMany
            }
            GymError::Rack { .. } => GymProblem::Plates,
            wrong @ (GymError::Id(_) | GymError::Setup(_) | GymError::NoSuchItem(_)) => {
                return Err(bad(wrong.to_string()));
            }
        },
    );
    problems.dedup();
    Ok(Err(problems))
}

/// The heaviest weight there is, as far as weights go.
fn heaviest(equipment: &Equipment) -> fittin_core::Weight {
    equipment.nearest(Mass::from_nanograms(i64::MAX / 4)).weight()
}

/// To a tenth of its unit.
fn tenth(mass: Mass, unit: WeightUnit) -> Result<fittin_core::Weight, Failure> {
    let value = (mass.in_unit(unit) * 10.0).round() / 10.0;
    core_weight(wire::Weight { value, unit: crate::convert::wire_unit(unit) })
}

pub(crate) fn convert(from: wire::Weight, to: wire::WeightUnit) -> Result<Converted, Failure> {
    let (mass, to) = (mass(from)?, core_unit(to));
    let rack = match to {
        WeightUnit::Kg => Rack::standard_kg(),
        WeightUnit::Lbs => Rack::standard_lb(),
    };
    let equipment = Equipment::Plates(rack);
    let loaded = equipment.nearest(mass);
    let plates = plates(Some(&equipment), &loaded)
        .ok_or_else(|| Failure::Bug { detail: "a rack without plates".to_string() })?;
    Ok(Converted {
        weight: weight(tenth(mass, to)?),
        loaded: weight(loaded.weight()),
        plates,
        back: weight(tenth(loaded.total, core_unit(from.unit))?),
    })
}

impl Core {
    /// The gyms the lifter saved and did not delete.
    fn saved_gyms(&self) -> Result<Vec<StoredGym>, Failure> {
        Ok(self.store.gyms()?.iter().filter(|gym| !gym.deleted).cloned().collect())
    }

    /// The usual gym of the lifter's unit, with a name that no saved gym has.
    fn usual_gym(&self) -> Result<StoredGym, Failure> {
        let settings = self.settings()?;
        let unit = core_unit(settings.unit);
        let mut name = if settings.language == "zh" { "我的健身房" } else { "My gym" }.to_string();
        if self.saved_gyms()?.iter().any(|saved| saved.gym.name() == name) {
            name.push_str(match unit {
                WeightUnit::Kg => " (kg)",
                WeightUnit::Lbs => " (lb)",
            });
        }
        let gym = Arc::new(usual(&name, unit)?);
        Ok(StoredGym { id: usual_id(unit).to_string(), gym, deleted: false })
    }

    /// Where the lifter trains now: the gym that was chosen, or else the usual one of the
    /// lifter's unit.
    pub(crate) fn active_gym(&self) -> Result<StoredGym, Failure> {
        let chosen = self.store.setting(ACTIVE)?.unwrap_or_default();
        match self.saved_gyms()?.into_iter().find(|gym| gym.id == chosen) {
            Some(gym) => Ok(gym),
            None => self.usual_gym(),
        }
    }

    /// The gym a workout was started in, also when it was deleted since. A workout from
    /// before gyms were saved is taken as of today's.
    pub(crate) fn gym_of(&self, started_in: Option<&str>) -> Result<Arc<Gym>, Failure> {
        let gyms = self.store.gyms()?;
        if let Some(gym) = started_in.and_then(|id| gyms.iter().find(|gym| gym.id == id)) {
            return Ok(Arc::clone(&gym.gym));
        }
        let usual_one = [WeightUnit::Kg, WeightUnit::Lbs]
            .into_iter()
            .find(|&it| started_in == Some(usual_id(it)));
        match usual_one {
            Some(unit) => Ok(Arc::new(usual("Gym", unit)?)),
            None => Ok(self.active_gym()?.gym),
        }
    }

    pub(crate) fn gyms(&self) -> Result<Vec<GymView>, Failure> {
        let shown = self.shown()?;
        let active = self.active_gym()?;
        let view = |gym: &StoredGym, saved| GymView {
            id: gym.id.clone(),
            active: gym.id == active.id,
            saved,
            form: form(gym.gym.doc(), &shown),
        };
        let saved = self.saved_gyms()?;
        let mut views: Vec<GymView> = saved.iter().map(|gym| view(gym, true)).collect();
        if !views.iter().any(|gym| gym.active) {
            views.push(view(&active, false));
        }
        views.sort_by_cached_key(|gym| (!gym.active, gym.form.name.to_lowercase(), gym.id.clone()));
        Ok(views)
    }

    pub(crate) fn save_gym(&mut self, id: &str, form: &GymForm) -> Result<Response, Failure> {
        let own = id.strip_prefix(GYM).is_some_and(|rest| !rest.trim().is_empty());
        if !own || id.len() > gym::MAX_ID {
            return Err(bad(format!("{id:?} is not the id of a gym")));
        }
        let gyms = self.store.gyms()?;
        let before = gyms.iter().find(|gym| gym.id == id);
        let gym = match made(form, before.map(|before| before.gym.doc()))? {
            Ok(gym) => gym,
            Err(problems) => return Ok(Response::GymProblems(problems)),
        };
        // The gym the lifter trains in stays it when it is saved for the first time.
        let active = self.active_gym()?.id == id;
        let now = self.now_ms();
        self.store.save_gym(id, &gym, now)?;
        if active {
            self.store.set_setting(ACTIVE, id, now)?;
        }
        Ok(Response::Gyms(self.gyms()?))
    }

    /// How the lifter sets up for an exercise where they train now. The usual gym is saved
    /// with it, like any other change to it.
    pub(crate) fn note_setup(&mut self, exercise: &str, text: &str) -> Result<(), Failure> {
        let StoredGym { id, gym, .. } = self.active_gym()?;
        let mut doc = gym.doc().clone();
        if text.is_empty() {
            doc.setups.remove(exercise);
        } else {
            doc.setups.insert(exercise.to_string(), text.to_string());
        }
        if doc == *gym.doc() {
            return Ok(());
        }
        let gym = Gym::new(doc).map_err(|error| bad(error.to_string()))?;
        let now = self.now_ms();
        self.store.save_gym(&id, &gym, now)?;
        self.store.set_setting(ACTIVE, &id, now)?;
        Ok(())
    }

    pub(crate) fn use_gym(&mut self, id: &str) -> Result<Vec<GymView>, Failure> {
        if !self.gyms()?.iter().any(|gym| gym.id == id) {
            return Err(bad(format!("there is no gym {id}")));
        }
        let now = self.now_ms();
        self.store.set_setting(ACTIVE, id, now)?;
        self.move_open_workouts()?;
        self.gyms()
    }

    /// The lifter goes on in another gym: every set of an open workout that is not done yet
    /// gets the nearest weight that can be loaded here. One undo takes it back.
    fn move_open_workouts(&mut self) -> Result<(), Failure> {
        let place = self.place()?;
        let now = self.now_ms();
        for row in self.store.open_workouts()? {
            let Some(record) = self.store.workout(&row.id)? else { continue };
            let workout = record.workout();
            let mut changes = Vec::new();
            for entry in &workout.entries {
                let Some(equipment) = place.equipment_for(&entry.exercise) else { continue };
                for set in entry.sets.iter().filter(|set| set.done.is_none()) {
                    let Some(aim) = set.aim.weight else { continue };
                    let here = equipment.nearest(aim.mass()).weight();
                    if here != aim {
                        let (set, reps) = (set.id.clone(), set.aim.reps);
                        changes.push(Change::Aim { set, weight: Some(here), reps });
                    }
                }
            }
            if !changes.is_empty() {
                let id = format!("gym-{}", record.commands.len());
                let command = Command { id, at: now, changes };
                self.store.push_command(&row.id, &command)?;
            }
        }
        Ok(())
    }

    pub(crate) fn delete_gym(&mut self, id: &str) -> Result<Vec<GymView>, Failure> {
        let now = self.now_ms();
        if !self.store.delete_gym(id, now)? {
            return Err(bad(format!("the lifter has no gym {id}")));
        }
        self.gyms()
    }

    /// A lifter who changed to the other unit is in a gym of that unit from then on: one
    /// they saved, or else the usual one. A gym of the other unit can still be chosen.
    pub(crate) fn gym_follows_unit(&mut self, unit: wire::WeightUnit) -> Result<(), Failure> {
        let unit = core_unit(unit);
        let of_unit = |gym: &StoredGym| gym.gym.unit() == unit;
        let saved = self.saved_gyms()?;
        let chosen = self.store.setting(ACTIVE)?.unwrap_or_default();
        if saved.iter().any(|gym| gym.id == chosen && of_unit(gym)) {
            return Ok(());
        }
        let id = saved.iter().find(|gym| of_unit(gym)).map(|gym| gym.id.as_str());
        let now = self.now_ms();
        self.store.set_setting(ACTIVE, id.unwrap_or_default(), now)?;
        Ok(())
    }

    pub(crate) fn gym_sample(
        &self,
        form: &GymForm,
        bar: Option<&str>,
        wanted: wire::Weight,
        direction: wire::Pick,
    ) -> Result<Response, Failure> {
        let wanted = mass(wanted)?;
        let gym = match made(form, None)? {
            Ok(gym) => gym,
            Err(problems) => return Ok(Response::GymProblems(problems)),
        };
        let equipment = match bar.or_else(|| gym.item_for("", Some(Kind::Barbell))) {
            None => None,
            Some(bar) => {
                Some(gym.item(bar).ok_or_else(|| bad(format!("the gym has no bar {bar}")))?)
            }
        };
        let Some(equipment) = equipment else {
            // Without a bar nothing is rounded.
            let asked = weight(wanted.to_weight(gym.unit()));
            let sample = GymSample { weight: asked, plates: None, step: None, heaviest: asked };
            return Ok(Response::GymSample(sample));
        };
        // At either end it stays there.
        let loaded =
            equipment.load(wanted, pick(direction)).unwrap_or_else(|| equipment.nearest(wanted));
        let next = equipment.load(loaded.total, fittin_core::Pick::Heavier);
        let step = next.map(|next| (next.total - loaded.total).to_weight(loaded.unit));
        Ok(Response::GymSample(GymSample {
            weight: weight(loaded.weight()),
            plates: plates(Some(equipment), &loaded),
            step: step.map(weight),
            heaviest: weight(heaviest(equipment)),
        }))
    }
}
