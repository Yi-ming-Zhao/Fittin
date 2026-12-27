//! What the model can read, as short JSON.
//!
//! The answers are the app's own: the same requests the screens send, or the same numbers.
//! Every list has an end: a result takes at most a part of what the model can read, and
//! says how to get the rest.

use std::collections::BTreeMap;

use fittin_agent::tools::{
    ExercisesArgs, HistoryArgs, MOST_WEEKS, ProgramArgs, ProgressArgs, WorkoutArgs,
};
use fittin_core::Weight as CoreWeight;
use fittin_engine::run::{Performed, working_weight};
use fittin_library::Filter;
use fittin_plan::program::{Role as PlanRole, SetGroup, sets};
use fittin_session::Entry;
use serde_json::{Map, Value, json};

use super::show::Shown;
use super::{No, dates, no};
use crate::convert::{self, done as shown_set, ms, weight};
use crate::numbers::{offset_ms, set_e1rm, timed, totals};
use crate::program::groups_of;
use crate::wire::{
    Action, ChartPoint, ChatChart, Condition, EquipmentKind, ExerciseName, Failure, MaxKind,
    Muscle, PlannedSet, ProposalView, Reps, Role, RuleView, SetView, Status, Target, TrackStart,
    WeekKind, Weight, WeightRow, WeightUnit,
};
use crate::{Core, Shown as Names};

pub(super) type Read = Result<(Value, Shown), No>;

/// How far a chart and a trend go back when the model does not say.
const USUAL_WEEKS: u32 = 12;
const NOTATION: &str = "sets x reps. After it the load: 85% of the lift's max, w the working \
    weight, 60%w a share of it, -10% lighter than today's top set, -10%/-12% \
    the same but 12% after a top set of RPE 9 or more (with an r in front: only once it is \
    rated), or a weight. @8 is an RPE, \
    5+ as many reps as possible with at least 5, wu a warm-up.";

impl Core {
    /// `room`: how many bytes the answer may have.
    pub(super) fn read_for_agent(
        &self,
        ask: &fittin_agent::tools::Ask,
        offset_minutes: i32,
        room: usize,
    ) -> Read {
        use fittin_agent::tools::Ask;
        match ask {
            Ask::Programs => self.read_programs(),
            Ask::Program(args) => self.read_program(args, room),
            Ask::Training => self.read_training(),
            Ask::History(args) => self.read_history(args, offset_minutes, room),
            Ask::Workout(args) => self.read_workout(args, offset_minutes),
            Ask::Progress(args) => self.read_progress(args, offset_minutes),
            Ask::Exercises(args) => self.read_exercises(args, offset_minutes, room),
            Ask::Settings => self.read_settings(),
            Ask::Volume(args) => self.read_volume(args, offset_minutes),
            Ask::Body(args) => self.read_body(args, offset_minutes),
            Ask::Chart(args) => self.read_chart(args, offset_minutes),
            // What proposes is handled before this.
            _ => no("this tool does not read"),
        }
    }

    fn read_settings(&self) -> Read {
        let settings = self.settings()?;
        let own = self.store.palettes().map_err(Failure::from)?;
        let gym = self.gyms()?.into_iter().find(|gym| gym.active).map(|gym| {
            let form = gym.form;
            let bars = form.bars.iter().map(|bar| format!("{}: {}", bar.name, text(bar.weight)));
            let plates =
                form.plates.iter().map(|it| format!("{} pairs of {}", it.pairs, text(it.plate)));
            let row = |row: &WeightRow| {
                format!("{} to {} by {}", text(row.first), text(row.last), text(row.step))
            };
            json!({
                "name": form.name,
                "bars": bars.collect::<Vec<_>>(),
                "plates": plates.collect::<Vec<_>>(),
                "dumbbells": form.dumbbells.iter().map(row).collect::<Vec<_>>(),
            })
        });
        let read = json!({
            "unit": unit(settings.unit),
            "language": settings.language,
            "one_rep_max_formula": format!("{:?}", settings.formula),
            "gym": gym,
            "palette": settings.palette.as_deref().unwrap_or(fittin_look::DEFAULT),
            "own_palettes": own.iter().map(super::own::palette).collect::<Vec<_>>(),
        });
        Ok((read, Shown::default()))
    }

    fn read_programs(&self) -> Read {
        let programs = self.programs()?;
        let count = programs.len();
        let list: Vec<Value> = programs
            .into_iter()
            .map(|program| {
                json!({
                    "id": program.id,
                    "name": program.name,
                    "built_in": program.builtin,
                    "running": program.active,
                    "weeks": program.weeks,
                    "days_a_week": program.days_a_week,
                    "days": program.day_names,
                    "about": cut(&program.description, 160),
                })
            })
            .collect();
        Ok((json!({ "programs": list }), Shown::of("", Some(count))))
    }

    fn read_program(&self, args: &ProgramArgs, room: usize) -> Read {
        let running = self.current()?;
        let current = running.as_ref().map(|running| running.run.program_id.clone());
        let Some(id) = args.program.clone().or_else(|| current.clone()) else {
            return no("no program is being run; give the id of one from list_programs");
        };
        // The one that is run is read as it is run, not as it may have been changed since.
        let is_run = current.as_deref() == Some(id.as_str());
        let program = match running.as_ref().filter(|_| is_run) {
            Some(running) => running.program.clone(),
            None => match self.startable_one(&id)? {
                Some((program, _)) => program,
                None => return no(format!("there is no program {id}; see list_programs")),
            },
        };
        let names = self.shown()?;
        let language = names.language.as_str();
        let weeks: Vec<_> = program
            .blocks
            .iter()
            .flat_map(|block| block.weeks.iter().map(move |week| (block, week)))
            .collect();
        let now = running.as_ref().filter(|_| is_run).map(|running| {
            let at = running.state().week;
            let before = program.blocks.iter().take(at.block as usize);
            before.map(|block| block.weeks.len()).sum::<usize>() + at.week as usize
        });
        let wanted = args.week.map_or(now.unwrap_or(0), |week| (week as usize).saturating_sub(1));
        let Some((block, week)) = weeks.get(wanted) else {
            return no(format!("the program has {} weeks", weeks.len()));
        };
        let mut used: Vec<&str> = Vec::new();
        let days = week.days.iter().zip(1..).map(|(day, number)| {
            let slots = day.slots.iter().map(|slot| {
                if let Some(track) = slot.track.as_deref()
                    && !used.contains(&track)
                {
                    used.push(track);
                }
                let groups: &[SetGroup] = groups_of(&program, slot).0;
                let mut read = json!({
                    "exercise": names.title(&slot.exercise),
                    "sets": sets::print(groups),
                });
                put(&mut read, "track", slot.track.as_deref());
                put(&mut read, "rest_seconds", slot.rest_seconds);
                let note = slot.note.in_language(language);
                put(&mut read, "note", Some(cut(note, 200)).filter(|note| !note.is_empty()));
                read
            });
            json!({
                "day": number,
                "name": day.name.in_language(language),
                "exercises": slots.collect::<Vec<_>>(),
            })
        });
        let days: Vec<Value> = days.collect();
        let view = self.program_view(&id)?;
        let tracks = view.tracks.iter().filter(|track| used.contains(&track.id.as_str()));
        let tracks = tracks.map(|track| {
            let stages = track.stages.iter().map(|stage| {
                json!({
                    "stage": stage.name,
                    "rules": stage.rules.iter().map(rule).collect::<Vec<_>>(),
                })
            });
            json!({
                "track": track.id,
                "exercise": track.name,
                "starts_at": start(&track.start),
                "stages": stages.collect::<Vec<_>>(),
            })
        });
        let mut read = json!({
            "id": id,
            "name": program.name.in_language(language),
            "about": cut(program.description.in_language(language), 400),
            "weeks": weeks.len(),
            "week": wanted + 1,
            "current_week": now.map(|now| now + 1),
            "block": block.name.in_language(language),
            "week_name": week.name.in_language(language),
            "week_kind": week_kind(week.kind.into()),
            "days": days,
            "how_weights_move": tracks.collect::<Vec<_>>(),
            "notation": NOTATION,
        });
        if read.to_string().len() > room {
            read["how_weights_move"] = json!("left out: too long to read here");
        }
        let subject = program.name.in_language(language);
        Ok((read, Shown::of(subject, Some(wanted + 1))))
    }

    fn read_training(&self) -> Read {
        let Some(running) = self.current()? else {
            let read = json!({
                "program": null,
                "note": "No program is being run. list_programs shows what can be started; the \
                         lifter starts one under Plans.",
            });
            return Ok((read, Shown::default()));
        };
        let home = self.home()?;
        let Some(run) = home.run else { return no("no program is being run") };
        let program = &running.program;
        let names = self.shown()?;
        let before: usize =
            program.blocks.iter().take(run.block as usize).map(|block| block.weeks.len()).sum();
        let weeks: usize = program.blocks.iter().map(|block| block.weeks.len()).sum();
        let slots = running.week().map_or(&[][..], |week| week.days.as_slice());
        let mut days = Vec::new();
        for (day, written) in run.days.iter().zip(slots) {
            let mut read = json!({ "day": day.day + 1, "name": day.name, "done": day.done });
            if run.next_day == Some(day.day) {
                read["next"] = json!(true);
            }
            if day.done {
                read["exercises"] = json!(day.exercises);
            } else {
                read["about_minutes"] = json!(day.minutes);
                let planned = self.day(day.day)?;
                let slots = planned.slots.iter().zip(&written.slots).map(|(slot, written)| {
                    let mut one = json!({
                        "exercise": slot.exercise.name,
                        "sets": planned_sets(&slot.sets),
                    });
                    put(&mut one, "track", written.track.as_deref());
                    one
                });
                read["exercises"] = slots.collect::<Vec<_>>().into();
            }
            days.push(read);
        }
        let tracks = program.tracks.iter().filter_map(|track| {
            let weight = working_weight(program, running.state(), &track.id)?;
            let stage = running.state().tracks.get(&track.id).map(|at| at.stage.as_str());
            let stage = stage.filter(|_| track.stages.len() > 1).map(|stage| {
                crate::workout::stage_name(program, &track.id, stage, &names.language)
            });
            let mut read = json!({
                "track": track.id,
                "exercise": crate::workout::track_name(program, &track.id, &names),
                "weight": amount(weight),
            });
            put(&mut read, "stage", stage);
            Some(read)
        });
        let maxes = run.maxes.iter().map(|max| {
            json!({
                "lift": max.lift,
                "name": max.name,
                "kind": max_kind(max.kind),
                "weight": max.max.map(text),
            })
        });
        let open = home.open.iter().map(|workout| {
            json!({ "workout": workout.id, "name": workout.title, "sets_done": workout.totals.sets_done })
        });
        let read = json!({
            "program": run.program,
            "program_id": run.program_id,
            "week": before + run.week as usize + 1,
            "of_weeks": weeks,
            "week_kind": week_kind(run.week_kind),
            "times_done_before": run.round,
            "finished": run.finished,
            "days": days,
            "working_weights": tracks.collect::<Vec<_>>(),
            "maxes": maxes.collect::<Vec<_>>(),
            "questions_to_the_lifter": run.proposals.iter().map(question).collect::<Vec<_>>(),
            "open_workouts": open.collect::<Vec<_>>(),
        });
        Ok((read, Shown::of(run.program, None)))
    }

    fn read_history(&self, args: &HistoryArgs, offset_minutes: i32, room: usize) -> Read {
        let offset = offset_ms(offset_minutes)?;
        let names = self.shown()?;
        let exercise =
            args.exercise.as_deref().map(|text| self.meant_exercise(text, &names)).transpose()?;
        let today = dates::day(self.now_ms(), offset);
        let from = args.days.map(|days| today - i64::from(days) + 1);
        let before = match args.before.as_deref().map(str::parse::<i64>) {
            Some(Err(_)) => return no("`before` is the `next` of another page"),
            Some(Ok(before)) => Some(before),
            None => None,
        };
        let limit = args.limit.unwrap_or(10).clamp(1, 30) as usize;
        let (mut list, mut size, mut next) = (Vec::new(), 0, None);
        for row in self.store.finished_workouts()?.iter().rev() {
            let day = dates::day(row.started_at_ms, offset);
            if from.is_some_and(|from| day < from) {
                break;
            }
            if before.is_some_and(|before| row.started_at_ms >= before) {
                continue;
            }
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            let is_it = |entry: &&Entry| {
                let known = || names.known_id(&entry.exercise);
                exercise.as_ref().is_none_or(|exercise| exercise.id == known())
            };
            let entries = workout.entries.iter().filter(is_it).filter_map(|entry| {
                let timed = timed(entry);
                let work = entry.sets.iter().filter(|set| set.role == PlanRole::Work);
                let done: Vec<Performed> = work.clone().filter_map(|set| set.done).collect();
                if done.is_empty() {
                    return None;
                }
                let best = work.filter_map(|set| set_e1rm(timed, set, names.formula));
                let best = best.max_by_key(|weight| weight.mass()).map(estimate);
                let mut read = json!({
                    "exercise": names.title(&entry.exercise),
                    "sets": done_sets(&done, timed),
                });
                put(&mut read, "best_estimated_1rm", best.map(text));
                put(&mut read, "note", Some(cut(&entry.note, 200)).filter(|it| !it.is_empty()));
                Some(read)
            });
            let entries: Vec<Value> = entries.collect();
            if entries.is_empty() {
                continue;
            }
            let totals = totals(&workout, &names);
            let mut read = json!({
                "id": row.id,
                "date": dates::named(day),
                "exercises": entries,
            });
            if exercise.is_none() {
                read["volume"] = json!(text(totals.volume));
                let name = self.workout_card(&row.id, &names)?.map(|card| card.title);
                put(&mut read, "name", name.filter(|name| !name.is_empty()));
                put(&mut read, "minutes", totals.duration.map(|ms| (ms / 60_000.0).round()));
                put(&mut read, "note", Some(cut(&workout.note, 300)).filter(|it| !it.is_empty()));
            }
            let bytes = read.to_string().len();
            if list.len() == limit || !list.is_empty() && size + bytes > room {
                next = list.last().map(|(at, _)| i64::to_string(at));
                break;
            }
            size += bytes;
            list.push((row.started_at_ms, read));
        }
        let count = list.len();
        let mut read = json!({
            "workouts": list.into_iter().map(|(_, read)| read).collect::<Vec<_>>(),
        });
        put(&mut read, "next", next);
        Ok((read, Shown::of(exercise.map_or(String::new(), |it| it.name), Some(count))))
    }

    fn read_workout(&self, args: &WorkoutArgs, offset_minutes: i32) -> Read {
        let offset = offset_ms(offset_minutes)?;
        if self.store.workout(&args.workout)?.is_none() {
            return no(format!("there is no workout {}; see get_history", args.workout));
        }
        let view = self.workout_view(&args.workout, None)?;
        let entries = view.entries.iter().map(|entry| {
            let sets = entry.sets.iter().map(|set| {
                let mut read = json!({ "set": set.id });
                if set.role == Role::Warmup {
                    read["warm_up"] = json!(true);
                }
                put(&mut read, "planned", set.planned.as_ref().map(planned_set));
                match set.done {
                    Some(done) => {
                        put(&mut read, "weight", done.weight.map(text));
                        read[if is_timed(set) { "seconds" } else { "reps" }] = json!(done.reps);
                        put(&mut read, "rpe", done.rpe);
                    }
                    None => read["not_done"] = json!(true),
                }
                put(&mut read, "note", Some(set.note.as_str()).filter(|note| !note.is_empty()));
                read
            });
            let mut read = json!({
                "exercise": entry.exercise.name,
                "sets": sets.collect::<Vec<_>>(),
            });
            put(&mut read, "left_out", entry.skipped.then_some(true));
            put(&mut read, "note", Some(cut(&entry.note, 300)).filter(|note| !note.is_empty()));
            read
        });
        let at = view.started_at as i64;
        let day = dates::day(at, offset);
        let mut read = json!({
            "id": view.id,
            "date": dates::named(day),
            "time": dates::clock(at, offset),
            "status": match view.status {
                Status::Open => "open",
                Status::Finished => "finished",
                Status::Discarded => "deleted",
            },
            "exercises": entries.collect::<Vec<_>>(),
        });
        put(&mut read, "name", Some(view.title.as_str()).filter(|title| !title.is_empty()));
        put(&mut read, "note", Some(view.note.as_str()).filter(|note| !note.is_empty()));
        let subject = if view.title.is_empty() { dates::iso(day) } else { view.title };
        Ok((read, Shown::of(subject, None)))
    }

    /// The best estimate of each workout with an exercise in the last weeks, the oldest
    /// first, with the set it comes from.
    fn estimates(
        &self,
        exercise: &ExerciseName,
        weeks: u32,
        offset: i64,
        names: &Names,
    ) -> Result<Vec<(i64, CoreWeight, Performed)>, No> {
        let today = dates::day(self.now_ms(), offset);
        let from = today - i64::from(weeks) * 7 + 1;
        let mut found = Vec::new();
        for row in self.store.finished_workouts()? {
            if dates::day(row.started_at_ms, offset) < from {
                continue;
            }
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            let entries = workout.entries.iter();
            let entries = entries.filter(|it| names.known_id(&it.exercise) == exercise.id);
            let sets = entries.flat_map(|entry| {
                let timed = timed(entry);
                entry
                    .sets
                    .iter()
                    .filter_map(move |set| Some((set_e1rm(timed, set, names.formula)?, set.done?)))
            });
            if let Some((best, set)) = sets.max_by_key(|(best, _)| best.mass()) {
                found.push((row.started_at_ms, best, set));
            }
        }
        Ok(found)
    }

    fn read_progress(&self, args: &ProgressArgs, offset_minutes: i32) -> Read {
        let offset = offset_ms(offset_minutes)?;
        let names = self.shown()?;
        let exercise = self.meant_exercise(&args.exercise, &names)?;
        let weeks = args.weeks.unwrap_or(USUAL_WEEKS).clamp(2, MOST_WEEKS);
        let found = self.estimates(&exercise, weeks, offset, &names)?;
        // The best of each week.
        let mut by_week: BTreeMap<i64, (CoreWeight, Performed, u32)> = BTreeMap::new();
        for (at, best, set) in &found {
            let week =
                by_week.entry(dates::monday(dates::day(*at, offset))).or_insert((*best, *set, 0));
            week.2 += 1;
            if best.mass() > week.0.mass() {
                (week.0, week.1) = (*best, *set);
            }
        }
        let mut heaviest: BTreeMap<u32, (CoreWeight, i64)> = BTreeMap::new();
        for row in self.store.finished_workouts()? {
            let Some(workout) = self.store.workout_now(&row.id)? else { continue };
            for entry in &workout.entries {
                if names.known_id(&entry.exercise) != exercise.id || timed(entry) {
                    continue;
                }
                let work = entry.sets.iter().filter(|set| set.role == PlanRole::Work);
                for (weight, reps) in
                    work.filter_map(|set| Some((set.done?.weight?, set.done?.reps)))
                {
                    let best = heaviest.entry(reps).or_insert((weight, row.started_at_ms));
                    if weight.mass() > best.0.mass() {
                        *best = (weight, row.started_at_ms);
                    }
                }
            }
        }
        if heaviest.is_empty() {
            return no(format!("{} was never done with a weight", exercise.name));
        }
        let list = by_week.iter().map(|(monday, (best, set, workouts))| {
            json!({
                "week_of": dates::iso(*monday),
                "best_estimated_1rm": text(estimate(*best)),
                "from": done_set(set, false),
                "workouts": workouts,
            })
        });
        let bests = heaviest.iter().filter(|(reps, _)| (1..=12).contains(*reps));
        let bests = bests.map(|(reps, (weight, at))| {
            json!({ "reps": reps, "weight": amount(*weight), "on": dates::iso(dates::day(*at, offset)) })
        });
        let mut read = json!({
            "exercise": exercise.name,
            "weeks_asked_for": weeks,
            "by_week": list.collect::<Vec<_>>(),
            "heaviest_ever_for_reps": bests.collect::<Vec<_>>(),
        });
        if let (Some(first), Some(last)) = (by_week.values().next(), by_week.values().next_back())
            && by_week.len() > 1
        {
            read["change_first_to_last_week"] = json!(text(less(last.0, first.0, names.unit)));
        }
        Ok((read, Shown::of(exercise.name, Some(weeks as usize))))
    }

    fn read_chart(&self, args: &ProgressArgs, offset_minutes: i32) -> Read {
        let offset = offset_ms(offset_minutes)?;
        let names = self.shown()?;
        let exercise = self.meant_exercise(&args.exercise, &names)?;
        let weeks = args.weeks.unwrap_or(USUAL_WEEKS).clamp(2, MOST_WEEKS);
        let found = self.estimates(&exercise, weeks, offset, &names)?;
        let (Some(first), Some(last)) = (found.first(), found.last()) else {
            return no(format!(
                "{} has no estimate in the last {weeks} weeks; there is nothing to draw",
                exercise.name
            ));
        };
        if found.len() == 1 {
            return no("there is only one workout with an estimate; that is no line yet");
        }
        let in_unit = |weight: CoreWeight| estimate(weight.mass().to_weight(names.unit));
        let points: Vec<ChartPoint> = found
            .iter()
            .map(|(at, best, set)| ChartPoint {
                at: ms(*at),
                value: in_unit(*best).value,
                done: shown_set(*set),
            })
            .collect();
        let values = || points.iter().map(|point| point.value);
        let (low, high) =
            (values().fold(f64::INFINITY, f64::min), values().fold(f64::NEG_INFINITY, f64::max));
        let change = less(last.1, first.1, names.unit);
        let read = json!({
            "status": "The chart is on the lifter's screen now.",
            "exercise": exercise.name,
            "weeks": weeks,
            "workouts": points.len(),
            "first": { "on": dates::iso(dates::day(first.0, offset)), "estimated_1rm": text(in_unit(first.1)) },
            "newest": { "on": dates::iso(dates::day(last.0, offset)), "estimated_1rm": text(in_unit(last.1)) },
            "highest": text(Weight { value: high, unit: convert::wire_unit(names.unit) }),
            "change": text(change),
        });
        let chart = ChatChart {
            id: String::new(),
            exercise: exercise.clone(),
            weeks,
            unit: convert::wire_unit(names.unit),
            lines: lines(low, high),
            points,
            now: in_unit(last.1),
            change,
        };
        let chart = serde_json::to_value(chart).unwrap_or_default();
        Ok((read, Shown { chart, ..Shown::of(exercise.name, None) }))
    }

    fn read_exercises(&self, args: &ExercisesArgs, offset_minutes: i32, room: usize) -> Read {
        let offset = offset_ms(offset_minutes)?;
        // The words of the schema are those of the library, written small.
        let word = |given: &Option<String>| given.as_ref().map(|word| json!(camel(word)));
        let equipment: Option<EquipmentKind> = match word(&args.equipment) {
            Some(word) => Some(serde_json::from_value(word).map_err(|e| No::Said(e.to_string()))?),
            None => None,
        };
        let muscle: Option<Muscle> = match word(&args.muscle) {
            Some(word) => Some(serde_json::from_value(word).map_err(|e| No::Said(e.to_string()))?),
            None => None,
        };
        let query = args.query.as_deref().unwrap_or_default();
        let found = self.exercises(&Filter {
            query,
            equipment: equipment.map(Into::into),
            muscle: muscle.map(Into::into),
        })?;
        let all = found.len();
        let limit = args.limit.unwrap_or(15).clamp(1, 40) as usize;
        let mut size = 0;
        let list = found.into_iter().take(limit).map(|card| {
            let mut read = json!({ "id": card.id, "name": card.full_name });
            put(&mut read, "equipment", card.equipment.map(|kind| snake(&format!("{kind:?}"))));
            let muscles = card.muscles.iter().map(|muscle| snake(&format!("{muscle:?}")));
            put(&mut read, "trains", Some(muscles.collect::<Vec<_>>()).filter(|it| !it.is_empty()));
            put(&mut read, "own", card.own.then_some(true));
            let last = card.last_at.map(|at| dates::iso(dates::day(at as i64, offset)));
            put(&mut read, "last_done", last);
            read
        });
        let list: Vec<Value> = list
            .take_while(|read| {
                size += read.to_string().len();
                size <= room
            })
            .collect();
        let count = list.len();
        let read = json!({ "exercises": list, "found": all });
        Ok((read, Shown::of(query, Some(count))))
    }

    /// The exercise the model means by an id or a name.
    pub(super) fn meant_exercise(&self, text: &str, names: &Names) -> Result<ExerciseName, No> {
        if let Some(known) = crate::programs::called(text, names) {
            return Ok(names.exercise_name(&known));
        }
        let cards = self.exercises(&Filter { query: text, equipment: None, muscle: None })?;
        let named = |id: &str, name: &str| ExerciseName { id: id.into(), name: name.into() };
        if text.trim().is_empty() {
            return no("an exercise needs an id or a name");
        }
        // The words are those of a search: only when one exercise fits is it meant.
        let by_id = cards.iter().find(|card| card.id == text);
        match (by_id, cards.as_slice()) {
            (Some(card), _) | (None, [card]) => Ok(named(&card.id, &card.name)),
            (None, []) => no(format!("there is no exercise {text:?}; try find_exercises")),
            (None, several) => {
                let some: Vec<&str> =
                    several.iter().take(6).map(|card| card.full_name.as_str()).collect();
                no(format!("{text:?} can be: {}", some.join(", ")))
            }
        }
    }
}

/// Adds a field, when there is something to say.
pub(super) fn put(object: &mut Value, key: &str, value: Option<impl Into<Value>>) {
    let object: Option<&mut Map<String, Value>> = object.as_object_mut();
    if let (Some(object), Some(value)) = (object, value) {
        object.insert(key.to_string(), value.into());
    }
}

/// The start of a long text.
fn cut(text: &str, most: usize) -> String {
    match text.char_indices().nth(most) {
        Some((at, _)) => format!("{}…", text[..at].trim_end()),
        None => text.to_string(),
    }
}

/// `AnteriorDeltoids` for `anterior_deltoids`.
pub(super) fn camel(word: &str) -> String {
    let parts = word.split('_').map(|part| {
        let mut letters = part.chars();
        letters.next().map_or(String::new(), |first| first.to_uppercase().chain(letters).collect())
    });
    parts.collect()
}

pub(super) fn snake(word: &str) -> String {
    let mut snake = String::new();
    for letter in word.chars() {
        if letter.is_uppercase() && !snake.is_empty() {
            snake.push('_');
        }
        snake.extend(letter.to_lowercase());
    }
    snake
}

pub(super) fn unit(unit: WeightUnit) -> &'static str {
    match unit {
        WeightUnit::Kg => "kg",
        WeightUnit::Lbs => "lb",
    }
}

pub(super) fn text(weight: Weight) -> String {
    // To the thousandth at most, without zeros at the end.
    let value = (weight.value * 1000.0).round() / 1000.0;
    format!("{value} {}", unit(weight.unit))
}

fn amount(of: CoreWeight) -> String {
    text(weight(of))
}

/// An estimate as the app shows it: it is not better than half a kilogram or a pound.
pub(super) fn estimate(weight: CoreWeight) -> Weight {
    let weight = convert::weight(weight);
    let steps = match weight.unit {
        WeightUnit::Kg => 2.0,
        WeightUnit::Lbs => 1.0,
    };
    Weight { value: (weight.value * steps).round() / steps, ..weight }
}

/// How much more `now` is than `then`, both as they are shown.
fn less(now: CoreWeight, then: CoreWeight, unit: fittin_core::WeightUnit) -> Weight {
    let shown = |weight: CoreWeight| estimate(weight.mass().to_weight(unit));
    Weight { value: shown(now).value - shown(then).value, ..shown(now) }
}

/// Lines for a chart from `low` to `high`: three to five of them at round numbers. A flat
/// line stays flat: less than 5 does not fill the chart.
fn lines(low: f64, high: f64) -> Vec<f64> {
    const LEAST: f64 = 5.0;
    let more = ((LEAST - (high - low)) / 2.0).max(0.0);
    let (low, high) = (low - more, high + more);
    let lines = |step: f64| {
        let (first, last) = ((low / step).floor() as i64, (high / step).ceil() as i64);
        (first..=last).map(|line| line as f64 * step).collect::<Vec<_>>()
    };
    let steps = [1.0, 2.5, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 250.0, 500.0, 1000.0];
    let mut fits = steps.into_iter().map(lines).filter(|lines| lines.len() <= 5);
    fits.next().unwrap_or_else(|| vec![low, high])
}

fn max_kind(kind: MaxKind) -> &'static str {
    match kind {
        MaxKind::TrainingMax => "training max",
        MaxKind::OneRepMax => "one-rep max",
        MaxKind::FiveRepMax => "five-rep max",
    }
}

fn week_kind(kind: WeekKind) -> &'static str {
    match kind {
        WeekKind::Normal => "normal",
        WeekKind::Deload => "deload",
        WeekKind::Taper => "taper",
        WeekKind::Test => "test",
    }
}

fn question(asked: &ProposalView) -> String {
    let to = asked.to.map_or(String::new(), |to| format!(" to {}", text(to)));
    format!("Change the {} {} by {}{to}?", asked.lift, max_kind(asked.kind), text(asked.add))
}

fn is_timed(set: &SetView) -> bool {
    matches!(set.planned.as_ref().map(|planned| planned.reps), Some(Reps::Seconds { .. }))
}

fn planned_set(set: &PlannedSet) -> String {
    let mut words = match set.reps {
        Reps::Fixed { reps } => reps.to_string(),
        Reps::Range { min, max } => format!("{min}-{max}"),
        Reps::Amrap { min, .. } => format!("{min}+"),
        Reps::Seconds { seconds } => format!("{seconds}s"),
    };
    words += &match &set.target {
        Target::Load(load) => format!(" at {}", text(load.weight)),
        Target::Open => " at a weight the lifter chooses".to_string(),
        Target::Missing { .. } => " at a weight that needs a max or an earlier set".to_string(),
    };
    if let Some(rpe) = set.rpe {
        words += &format!(" @{rpe}");
    }
    words
}

/// `wu 5 at 60 kg; 3 x 5 at 100 kg`: equal sets in a row are written once.
fn planned_sets(sets: &[PlannedSet]) -> String {
    let mut groups: Vec<(String, u32)> = Vec::new();
    for set in sets {
        let warm_up = if set.role == Role::Warmup { "wu " } else { "" };
        let words = format!("{warm_up}{}", planned_set(set));
        match groups.last_mut().filter(|(last, _)| *last == words) {
            Some((_, count)) => *count += 1,
            None => groups.push((words, 1)),
        }
    }
    let groups = groups.iter().map(|(words, count)| {
        if *count == 1 { words.clone() } else { format!("{count} sets of {words}") }
    });
    groups.collect::<Vec<_>>().join("; ")
}

/// `102.5 kg x 5 @8`.
fn done_set(done: &Performed, timed: bool) -> String {
    let weight = done.weight.map_or("bodyweight".to_string(), amount);
    let count = if timed { format!("{}s", done.reps) } else { done.reps.to_string() };
    let rpe = done.rpe.map_or(String::new(), |rpe| format!(" @{}", rpe.value()));
    format!("{weight} x {count}{rpe}")
}

fn done_sets(sets: &[Performed], timed: bool) -> String {
    sets.iter().map(|set| done_set(set, timed)).collect::<Vec<_>>().join(", ")
}

fn start(start: &TrackStart) -> String {
    let share = |share: f64| (share * 1000.0).round() / 10.0;
    match start {
        TrackStart::Ask => "the lifter chooses".to_string(),
        TrackStart::Weight { weight } => text(*weight),
        TrackStart::OfMax { share: of, lift, kind } => {
            format!("{}% of the {lift} {}", share(*of), max_kind(*kind))
        }
        TrackStart::OfTrack { share: of, track } => {
            format!("{}% of the working weight of {track}", share(*of))
        }
    }
}

/// "all sets done: add 2.5 kg".
fn rule(rule: &RuleView) -> String {
    let when = rule.when.iter().map(|condition| match condition {
        Condition::AllSetsDone => "all sets done".to_string(),
        Condition::AnySetMissed => "a set missed".to_string(),
        Condition::TopOfRange => "every set at the top of its reps".to_string(),
        Condition::LastSetReps { at_least } => format!("{at_least} reps or more in the last set"),
        Condition::RpeAtMost { rpe } => format!("RPE {rpe} or less"),
        Condition::RpeAsPlanned => "RPE not above the plan".to_string(),
        Condition::TotalRepsDone => "all reps done, over all sets".to_string(),
        Condition::Always => "always".to_string(),
    });
    let percent = |share: f64| (share * 1000.0).round() / 10.0;
    let then = rule.then.iter().map(|action| match action {
        Action::Add { weight } => format!("add {}", text(*weight)),
        Action::Subtract { weight } => format!("take off {}", text(*weight)),
        Action::Scale { share } => format!("go to {}% of the weight", percent(*share)),
        Action::TakeLifted { share } => format!("take {}% of the heaviest set", percent(*share)),
        Action::GoToStage { stage } => format!("go to stage {stage}"),
        Action::RaiseMax { lift, by, .. } => {
            format!("ask to raise the {lift} max by {}", text(*by))
        }
    });
    let then: Vec<String> = then.collect();
    let then = if then.is_empty() { "nothing changes".to_string() } else { then.join(", ") };
    format!("{}: {then}", when.collect::<Vec<_>>().join(" and "))
}

#[cfg(test)]
mod tests {
    use std::cell::Cell;

    use super::*;
    use crate::wire::{Change, DoneSet, Load, Request, Response, Why};

    #[test]
    fn a_chart_has_a_few_round_lines_around_all_points() {
        assert_eq!(lines(164.0, 174.0), [160.0, 165.0, 170.0, 175.0]);
        assert_eq!(lines(162.5, 172.5), [162.5, 165.0, 167.5, 170.0, 172.5]);
        assert_eq!(lines(100.0, 100.0), [97.5, 100.0, 102.5]);
        for low in 0..60 {
            for span in 0..200 {
                let (low, high) =
                    (f64::from(low) * 7.5, f64::from(low) * 7.5 + f64::from(span) * 2.5);
                let lines = lines(low, high);
                assert!((3..=5).contains(&lines.len()), "{low} {high} {lines:?}");
                assert!(
                    lines[0] <= low && lines[lines.len() - 1] >= high,
                    "{low} {high} {lines:?}"
                );
            }
        }
    }

    #[test]
    fn a_long_text_is_cut_and_a_short_one_is_not() {
        assert_eq!(
            (cut("五组五次", 4), cut("five by five", 5)),
            ("五组五次".into(), "five…".into())
        );
    }

    #[test]
    fn words_of_the_library_are_written_small_for_the_model() {
        for (small, word) in [("chest", "Chest"), ("anterior_deltoids", "AnteriorDeltoids")] {
            assert_eq!((camel(small), snake(word)), (word.to_string(), small.to_string()));
        }
    }

    fn set(role: Role, reps: Reps, weight: f64) -> PlannedSet {
        let weight = Weight { value: weight, unit: WeightUnit::Kg };
        let load = Load { weight, exact: weight, why: Why::Fixed, plates: None };
        let target = Target::Load(load);
        PlannedSet { role, reps, rpe: None, optional: false, target, drops: Vec::new() }
    }

    #[test]
    fn equal_sets_in_a_row_are_written_once() {
        let five = Reps::Fixed { reps: 5 };
        let warm_up = set(Role::Warmup, five, 60.0);
        let work = set(Role::Work, five, 100.0);
        let last = set(Role::Work, Reps::Amrap { min: 5, cap: None }, 100.0);
        assert_eq!(
            planned_sets(&[warm_up, work.clone(), work.clone(), work, last]),
            "wu 5 at 60 kg; 3 sets of 5 at 100 kg; 5+ at 100 kg"
        );
    }

    #[test]
    fn a_rule_says_its_shares_in_percent() {
        let read = |then| rule(&RuleView { when: vec![Condition::AnySetMissed], then });
        let less = vec![Action::Scale { share: 0.925 }, Action::GoToStage { stage: "b".into() }];
        assert_eq!(read(less), "a set missed: go to 92.5% of the weight, go to stage b");
        assert_eq!(
            read(vec![Action::TakeLifted { share: 0.85 }]),
            "a set missed: take 85% of the heaviest set"
        );
    }

    #[test]
    fn a_question_about_a_max_names_it() {
        let kg = |value| Weight { value, unit: WeightUnit::Kg };
        let mut asked = ProposalView {
            key: "k".into(),
            lift: "Bench Press".into(),
            kind: MaxKind::TrainingMax,
            add: kg(2.5),
            from: Some(kg(100.0)),
            to: Some(kg(102.5)),
        };
        let words = "Change the Bench Press training max by 2.5 kg";
        assert_eq!(question(&asked), format!("{words} to 102.5 kg?"));
        asked.to = None;
        assert_eq!(question(&asked), format!("{words}?"));
    }

    #[test]
    fn each_kind_of_week_has_its_word() {
        let kinds = [WeekKind::Normal, WeekKind::Deload, WeekKind::Taper, WeekKind::Test];
        assert_eq!(kinds.map(week_kind), ["normal", "deload", "taper", "test"]);
    }

    /// A core with three workouts, a day after the other.
    fn trained() -> Core {
        thread_local!(static NOW: Cell<f64> = const { Cell::new(1_766_000_000_000.0) });
        let mut core = Core::in_memory(|| NOW.with(Cell::get)).unwrap();
        let program = "gzclp-4day-12week".to_string();
        let run = Request::StartRun { id: "r".into(), program, maxes: vec![], weights: vec![] };
        assert!(matches!(core.answer(run), Response::Home(_)));
        for day in 0..3 {
            NOW.with(|now| now.set(now.get() + 86_400_000.0));
            let id = format!("w{day}");
            let start = Request::StartWorkout { id: id.clone(), day: Some(day) };
            let Response::Workout(view) = core.answer(start) else { panic!() };
            let weight = Some(Weight { value: 60.0, unit: WeightUnit::Kg });
            let done = DoneSet { weight, reps: 5, rpe: None };
            let set = view.entries[0].sets[3].id.clone();
            let changes = vec![Change::Record { set, done }, Change::Finish];
            core.answer(Request::Command { workout: id, id: "c".into(), changes });
        }
        core
    }

    #[test]
    fn a_long_program_is_read_without_how_its_weights_move() {
        let core = trained();
        let moves = |room| {
            let (read, _) = core.read_program(&ProgramArgs::default(), room).ok().unwrap();
            (read["how_weights_move"].is_array(), read.to_string().len())
        };
        let (all, size) = moves(usize::MAX);
        assert!(all);
        assert_eq!((moves(size), moves(size - 1).0), ((true, size), false));
    }

    #[test]
    fn as_many_workouts_are_read_as_there_is_room_for() {
        let core = trained();
        let read = |room| {
            let (read, _) = core.read_history(&HistoryArgs::default(), 0, room).ok().unwrap();
            (read["workouts"].as_array().unwrap().clone(), read.get("next").is_some())
        };
        let (all, more) = read(usize::MAX);
        assert_eq!((all.len(), more), (3, false));
        let two = all[0].to_string().len() + all[1].to_string().len();
        assert_eq!(read(two), (all[..2].to_vec(), true));
        assert_eq!(read(two - 1), (all[..1].to_vec(), true));
        assert_eq!(read(0), (all[..1].to_vec(), true), "one is always read");
    }

    #[test]
    fn as_many_exercises_are_read_as_there_is_room_for() {
        let core = trained();
        let read = |room| {
            let args = ExercisesArgs { query: Some("press".into()), ..ExercisesArgs::default() };
            let (read, _) = core.read_exercises(&args, 0, room).ok().unwrap();
            read["exercises"].as_array().unwrap().clone()
        };
        let all = read(usize::MAX);
        let two = all[0].to_string().len() + all[1].to_string().len();
        assert_eq!((read(two), read(two - 1)), (all[..2].to_vec(), all[..1].to_vec()));
    }
}
