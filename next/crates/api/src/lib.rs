//! `fittin-api`: the only door into the core.
//!
//! The app sends one [`Request`] and gets one [`Response`], both as bytes, through
//! [`Core::handle`]. The shells around this crate only move those bytes: `fittin-ffi` on
//! phones and desktops, `fittin-web` in a browser worker. Nothing else is exported to the app.

mod account_routes;
mod agent;
mod all_data;
mod backups;
mod body;
mod cardio;
mod check_ins;
mod choices;
mod clips;
mod convert;
#[cfg(any(test, feature = "demo"))]
mod demo;
mod editor;
mod exercise_use;
mod exercises;
mod first_weights;
mod form;
mod free;
mod gyms;
mod history_tables;
mod home;
mod imports;
mod last_time;
mod me;
mod numbers;
mod place;
mod plan_files;
mod program;
mod programs;
mod progress;
mod qr;
mod recording;
mod review;
mod start;
mod sync;
mod taken;
mod training;
mod warm_ups;
pub mod wire;
mod workout;
mod year;

use std::sync::Arc;

use fittin_core::{Loads, Mass, OneRepMaxFormula, Rack};
use fittin_library::{Filter, Library};
use fittin_plan::builtin;
use fittin_store::{Store, StoreError};

pub use wire::{
    About, BarLoad, Failure, PlanName, PlateCount, Request, Response, Settings, Weight, WeightUnit,
};

use convert::{bad, core_weight, plates, weight};
use numbers::offset_ms;
use wire::Loaded;

/// Milliseconds since 1970. Passed in because a browser has no system clock for Rust.
pub type Clock = fn() -> f64;

/// What numbers and names are shown with: the settings, and the library that knows what an
/// exercise is called.
#[derive(Clone)]
pub(crate) struct Shown {
    pub(crate) library: Arc<Library>,
    pub(crate) language: String,
    pub(crate) unit: fittin_core::WeightUnit,
    pub(crate) formula: OneRepMaxFormula,
}

const UNIT: &str = "unit";
const LANGUAGE: &str = "language";
const FORMULA: &str = "formula";
const DISPLAY_NAME: &str = "display_name";
/// The most characters of a display name.
const MAX_DISPLAY_NAME: usize = 40;
/// Which app version last wrote the built-in plans into the database.
const BUILT_IN_PLANS: &str = "built_in_plans";
const VERSION: &str = env!("CARGO_PKG_VERSION");

#[derive(Debug)]
pub struct Core {
    store: Store,
    replayed: home::Replayed,
    now: Clock,
    /// The cardio activity that is being recorded.
    live: Option<recording::Live>,
    /// The file that is being imported.
    upload: Option<imports::Upload>,
    assistant: agent::Assistant,
    /// Where the database is, when it is in a file.
    #[cfg(not(target_family = "wasm"))]
    files: Option<backups::Files>,
}

impl Core {
    /// A private database that is gone when the core is dropped.
    pub fn in_memory(now: Clock) -> Result<Self, Failure> {
        Self::start(Store::open_in_memory()?, now)
    }

    fn start(store: Store, now: Clock) -> Result<Self, Failure> {
        let mut core = Self {
            store,
            replayed: home::Replayed::default(),
            now,
            live: None,
            upload: None,
            assistant: agent::Assistant::default(),
            #[cfg(not(target_family = "wasm"))]
            files: None,
        };
        if core.store.setting(BUILT_IN_PLANS)?.as_deref() != Some(VERSION) {
            core.add_built_in_plans()?;
        }
        // Where the lifter was on an activity they deleted, now that it cannot be undone.
        core.store.forget_routes()?;
        Ok(core)
    }

    fn add_built_in_plans(&mut self) -> Result<(), Failure> {
        let plans = builtin::all().map_err(|error| Failure::Bug { detail: error.to_string() })?;
        for plan in &plans {
            self.store.save_template(plan, true, self.now_ms())?;
        }
        // Written last, so a stop in the middle repeats the work next time.
        self.store.set_setting(BUILT_IN_PLANS, VERSION, self.now_ms())?;
        Ok(())
    }

    /// Answers encoded bytes with encoded bytes. Bytes that are not a request get
    /// [`Failure::BadRequest`].
    pub fn handle(&mut self, request: &[u8]) -> Vec<u8> {
        let response = match wire::decode::<Request>(request) {
            Ok(request) => self.answer(request),
            Err(detail) => Response::Failed(Failure::BadRequest { detail }),
        };
        wire::encode(&response)
    }

    pub fn answer(&mut self, request: Request) -> Response {
        self.try_answer(request).unwrap_or_else(Response::Failed)
    }

    fn try_answer(&mut self, request: Request) -> Result<Response, Failure> {
        Ok(match request {
            Request::About => Response::About(About {
                version: VERSION.to_string(),
                schema: self.store.schema_version()? as u32,
                plans: self
                    .store
                    .template_names()?
                    .into_iter()
                    .map(|(id, name)| PlanName { id, name })
                    .collect(),
            }),
            Request::Settings => Response::Settings(self.settings()?),
            Request::SetUnit { unit } => {
                let changed = self.settings()?.unit != unit;
                let now = self.now_ms();
                self.store.set_setting(UNIT, unit_text(unit), now)?;
                if changed {
                    self.gym_follows_unit(unit)?;
                }
                Response::Settings(self.settings()?)
            }
            Request::LoadBar { wanted } => Response::BarLoad(load_bar(wanted)?),
            Request::SetLanguage { language } => {
                if !["en", "zh"].contains(&language.as_str()) {
                    return Err(bad(format!("{language:?} is not a language of the app")));
                }
                let now = self.now_ms();
                self.store.set_setting(LANGUAGE, &language, now)?;
                Response::Settings(self.settings()?)
            }
            Request::Home => Response::Home(self.home()?),
            Request::Programs => Response::Programs(self.programs()?),
            Request::Setup { program } => Response::Setup(self.setup(&program)?),
            Request::StartRun { id, program, maxes, weights } => {
                self.start_run(&id, &program, &maxes, &weights)?;
                Response::Home(self.home()?)
            }
            Request::EndRun { run } => {
                self.end_run(&run)?;
                Response::Home(self.home()?)
            }
            Request::Day { day } => Response::Day(self.day(day)?),
            Request::StartWorkout { id, day } => {
                self.start_workout(&id, day)?;
                Response::Workout(self.workout_view(&id, None)?)
            }
            Request::Workout { id } => Response::Workout(self.workout_view(&id, None)?),
            Request::Command { workout, id, changes } => {
                Response::Workout(self.command(&workout, &id, &changes)?)
            }
            Request::Preview { workout, changes } => {
                Response::Preview(self.preview(&workout, &changes)?)
            }
            Request::CommandKeeping { workout, id, changes } => {
                Response::Workout(self.command_keeping(&workout, &id, &changes)?)
            }
            Request::History { before, limit } => Response::History(self.history(before, limit)?),
            Request::Discarded => Response::History(self.discarded()?),
            Request::Decide { id, proposal, accept } => {
                self.decide(&id, &proposal, accept)?;
                Response::Home(self.home()?)
            }
            Request::SetMax { id, lift, max } => {
                let max = core_weight(max)?;
                self.set_max(&id, &lift, max)?;
                Response::Home(self.home()?)
            }
            Request::Load { exercise, wanted, pick } => {
                let place = self.place()?;
                // Checked also when nothing is rounded: a number that is not a weight is
                // never sent back as one.
                let mass = convert::mass(wanted)?;
                let equipment = place.equipment_for(&self.written(&exercise)?);
                let loaded = match equipment {
                    Some(equipment) => equipment.load(mass, convert::pick(pick)),
                    None => None,
                };
                Response::Loaded(match (equipment, loaded) {
                    (Some(_), None) => Loaded { weight: None, plates: None },
                    (None, _) => Loaded { weight: Some(wanted), plates: None },
                    (Some(_), Some(loaded)) => Loaded {
                        weight: Some(convert::weight(loaded.weight())),
                        plates: plates(equipment, &loaded),
                    },
                })
            }
            Request::Exercises { query, equipment, muscle } => {
                Response::Exercises(self.exercises(&Filter {
                    query: &query,
                    equipment: equipment.map(Into::into),
                    muscle: muscle.map(Into::into),
                })?)
            }
            Request::Exercise { id } => Response::Exercise(self.exercise(&id)?),
            Request::SaveExercise { id, form, copied_from } => {
                self.save_exercise(&id, form, copied_from.as_deref())?
            }
            Request::DeleteExercise { id } => Response::Exercise(self.delete_exercise(&id)?),
            Request::Milestones => Response::Milestones(self.milestones()?),
            Request::SetMilestones { exercises } => {
                self.set_milestones(&exercises)?;
                Response::Milestones(self.milestones()?)
            }
            Request::Choices { instead_of } => {
                Response::Choices(self.choices(instead_of.as_deref())?)
            }
            Request::SetRest { exercise, seconds } => {
                self.set_rest(&exercise, seconds)?;
                Response::Settings(self.settings()?)
            }
            Request::Backups => Response::Backups(self.backups()?),
            Request::MakeBackup => {
                self.make_backup()?;
                Response::Backups(self.backups()?)
            }
            Request::RestoreBackup { name } => {
                self.restore_backup(&name)?;
                self.assistant = agent::Assistant::default();
                Response::Home(self.home()?)
            }
            Request::Program { id } => Response::Program(self.program_view(&id)?),
            Request::Months { offset_minutes } => Response::Months(self.months(offset_minutes)?),
            Request::StartPreview { program, maxes, weights } => {
                Response::StartPreview(self.start_preview(&program, &maxes, &weights)?)
            }
            Request::Progress { offset_minutes } => {
                Response::Progress(self.progress(offset_ms(offset_minutes)?)?)
            }
            Request::ExerciseProgress { exercise, offset_minutes } => Response::ExerciseProgress(
                self.exercise_progress(&exercise, offset_ms(offset_minutes)?)?,
            ),
            Request::MilestoneFeed { offset_minutes } => {
                Response::MilestoneFeed(self.milestone_feed(offset_ms(offset_minutes)?)?)
            }
            Request::MilestonesSeen { offset_minutes } => {
                let offset = offset_ms(offset_minutes)?;
                self.milestones_seen()?;
                Response::MilestoneFeed(self.milestone_feed(offset)?)
            }
            Request::Volume { by, offset_minutes } => {
                Response::Volume(self.volume(by, offset_ms(offset_minutes)?)?)
            }
            Request::MuscleLoad { days, offset_minutes } => {
                Response::MuscleLoad(self.muscle_load(days, offset_ms(offset_minutes)?)?)
            }
            Request::WorkSets { exercise, workouts } => {
                Response::WorkSets(self.work_sets(&exercise, &workouts)?)
            }
            Request::TrainingDays { offset_minutes } => {
                Response::TrainingDays(self.training_days(offset_minutes)?)
            }
            Request::WorkoutsBetween { first, last, offset_minutes } => {
                let offset = offset_ms(offset_minutes)?;
                Response::History(self.workouts_between(first, last, offset)?)
            }
            Request::Demo { now, offset_minutes } => {
                Response::Home(self.demo(now, offset_minutes)?)
            }
            Request::SetFormula { formula } => {
                let now = self.now_ms();
                self.store.set_setting(FORMULA, convert::core_formula(formula).key(), now)?;
                Response::Settings(self.settings()?)
            }
            Request::SetDisplayName { name } => {
                let name = name.trim();
                if name.chars().count() > MAX_DISPLAY_NAME {
                    return Err(bad(format!("a name has at most {MAX_DISPLAY_NAME} characters")));
                }
                let now = self.now_ms();
                self.store.set_setting(DISPLAY_NAME, name, now)?;
                Response::Settings(self.settings()?)
            }
            Request::ProgramForm { id } => Response::ProgramForm(self.program_form(id.as_deref())?),
            Request::CheckProgram { form } => {
                Response::ProgramProblems(form::read_form(&form, &self.shown()?).1)
            }
            Request::SaveProgram { form, new_id, as_copy } => {
                self.save_form(&form, &new_id, as_copy)?
            }
            Request::CopyProgram { id, new_id } => {
                Response::SavedProgram(self.copy_program(&id, &new_id)?)
            }
            Request::RenameProgram { id, name } => {
                Response::SavedProgram(self.rename_program(&id, &name)?)
            }
            Request::DeleteProgram { id } => {
                self.delete_program(&id)?;
                Response::Programs(self.programs()?)
            }
            Request::SetsText { groups } => self.sets_text(&groups)?,
            Request::ReadSets { text } => programs::read_sets(&text),
            Request::DayText { day } => self.day_text(&day)?,
            Request::ReadDay { text, day } => self.read_day(&text, day)?,
            Request::ShareProgram { id } => self.share_program(&id)?,
            Request::ShareForm { form } => self.share_form(&form)?,
            Request::ReadCode { code } => self.read_code(&code)?,
            Request::ImportCode { code, new_id } => self.import_code(&code, &new_id)?,
            Request::StartReview { program, maxes, weights } => {
                Response::StartReview(self.start_review(&program, &maxes, &weights)?)
            }
            Request::FiveRepMax { one_rep_max } => {
                Response::Weight(self.five_rep_max(one_rep_max)?)
            }
            Request::ResumeRun { run } => {
                self.resume_run(&run)?;
                Response::Home(self.home()?)
            }
            Request::SkipDay { id, day } => {
                self.skip_day(&id, day)?;
                Response::Home(self.home()?)
            }
            Request::SetWorking { id, track, weight } => {
                self.set_working(&id, &track, core_weight(weight)?)?;
                Response::Home(self.home()?)
            }
            Request::ReleaseWorkout { workout, id } => {
                Response::Workout(self.release_workout(&workout, &id)?)
            }
            Request::PreviewRelease { workout } => {
                Response::Preview(self.preview_release(&workout)?)
            }
            Request::StartReleased { id, at } => {
                self.start_released(&id, at)?;
                Response::Workout(self.workout_view(&id, None)?)
            }
            Request::SkipReleased { id, at } => {
                self.skip_released(&id, at)?;
                Response::Home(self.home()?)
            }

            // Me: settings, palettes, gyms, all data.
            Request::SetLogging { mode } => Response::Settings(self.set_logging(mode)?),
            Request::SetRestSignal { sound, vibration } => {
                Response::Settings(self.set_rest_signal(sound, vibration)?)
            }
            Request::SetPalette { id } => Response::Settings(self.set_palette(&id)?),
            Request::SetGlass { opacity } => Response::Settings(self.set_glass(opacity)?),
            Request::CheckPalette { palette } => {
                Response::PaletteChecks(me::check_palette(&palette)?)
            }
            Request::SavePalette { palette } => self.save_palette(&palette)?,
            Request::DeletePalette { id } => Response::Settings(self.delete_palette(&id)?),
            Request::Gyms => Response::Gyms(self.gyms()?),
            Request::SaveGym { id, form } => self.save_gym(&id, &form)?,
            Request::UseGym { id } => Response::Gyms(self.use_gym(&id)?),
            Request::DeleteGym { id } => Response::Gyms(self.delete_gym(&id)?),
            Request::GymSample { form, bar, wanted, pick } => {
                self.gym_sample(&form, bar.as_deref(), wanted, pick)?
            }
            Request::Convert { weight, to } => Response::Converted(gyms::convert(weight, to)?),
            Request::ExerciseUse { id } => Response::ExerciseUse(self.exercise_use(&id)?),
            Request::Data => Response::Data(self.data()?),
            Request::BackupContents { name } => {
                Response::BackupContents(self.backup_contents(&name)?)
            }
            Request::Export { format, offset_minutes } => {
                Response::Export(self.export(format, offset_minutes)?)
            }
            Request::DeleteEverything => {
                self.delete_everything()?;
                self.assistant = agent::Assistant::default();
                Response::Home(self.home()?)
            }
            Request::SetWarmUps { exercise, on } => {
                Response::Exercise(self.set_warm_ups(&exercise, on)?)
            }
            Request::PreviewHistory { tables, offset_minutes } => {
                Response::HistoryPreview(self.preview_history(&tables, offset_minutes)?)
            }
            Request::ImportHistory { tables, offset_minutes } => {
                Response::HistoryPreview(self.import_history(&tables, offset_minutes)?)
            }
            Request::YearPlan { offset_minutes } => {
                Response::YearPlan(self.year_plan(offset_minutes)?)
            }
            Request::PreviewYear { change, offset_minutes } => {
                self.preview_year(&change, offset_minutes)?
            }
            Request::ChangeYear { change, offset_minutes } => {
                self.change_year(&change, offset_minutes)?
            }
            Request::ReviewPeriod { first, last, only, offset_minutes } => Response::PeriodReview(
                self.review_period(first, last, only.as_ref(), offset_minutes)?,
            ),
            Request::RelativeIntensity { first, last, only, max, at_least, offset_minutes } => {
                Response::IntensityReview(self.relative_intensity(
                    (first, last),
                    &only,
                    max,
                    at_least,
                    offset_minutes,
                )?)
            }
            Request::ReviewQueue { show } => Response::ReviewQueue(self.review_queue(show)?),
            Request::MarkReviewed { keys, show } => {
                Response::ReviewQueue(self.mark_reviewed(keys.as_deref(), show)?)
            }
            Request::ReadPlanTable { table } => Response::PlanTable(self.read_plan_table(&table)?),
            Request::ProgramPage { id } => Response::Text(self.program_page(&id)?),
            Request::DayEvent { id, at, date } => Response::Text(self.day_event(&id, at, date)?),
            // Me: a file with everything, read back in.
            Request::FileContents { text } => self.file_contents(&text)?,
            Request::TakeFile { text, how } => self.take_file(&text, how)?,

            // ---- Body and cardio ----
            Request::Body { offset_minutes, days } => {
                Response::Body(self.body(offset_minutes, days)?)
            }
            Request::SetBodyUnit { unit } => {
                self.set_body_unit(unit)?;
                Response::Settings(self.settings()?)
            }
            Request::SaveMeasurement { id, form } => self.save_measurement(&id, form)?,
            Request::DeleteMeasurement { id, deleted } => {
                Response::Measurement(self.delete_measurement(&id, deleted)?)
            }
            Request::Photos => Response::Photos(self.photos()?),
            Request::SavePhoto { photo } => {
                self.save_photo(photo)?;
                Response::Photos(self.photos()?)
            }
            Request::DeletePhoto { id } => {
                self.delete_photo(&id)?;
                Response::Photos(self.photos()?)
            }
            Request::Cardio { offset_minutes } => Response::Cardio(self.cardio(offset_minutes)?),
            Request::CardioActivities => Response::CardioActivities(self.cardio_activities()?),
            Request::SaveCardioActivity { id, form } => self.save_cardio_activity(&id, form)?,
            Request::DeleteCardioActivity { id, deleted } => {
                Response::CardioActivity(self.delete_cardio_activity(&id, deleted)?)
            }
            Request::CardioWeeks { offset_minutes } => {
                Response::CardioWeeks(self.cardio_weeks(offset_minutes)?)
            }
            Request::CardioRecords { before, limit } => {
                Response::CardioRecords(self.cardio_records(before, limit)?)
            }
            Request::CardioRecord { id } => Response::CardioRecord(self.cardio_record(&id)?),
            Request::SaveCardioRecord { id, form } => self.save_cardio_record(&id, form)?,
            Request::DeleteCardioRecord { id, deleted } => {
                Response::CardioRecord(self.delete_cardio_record(&id, deleted)?)
            }
            Request::StartRecording { id, activity, at, ticks, auto_pause } => Response::Recording(
                self.start_recording(&id, &activity, (at, ticks), auto_pause)?,
            ),
            Request::Record { id, at, ticks, events, save } => {
                Response::Recording(self.record_events(&id, (at, ticks), events, save)?)
            }
            Request::Recording { id } => Response::Recording(self.recording(&id)?),
            Request::DiscardRecording { id } => Response::Recording(self.discard_recording(&id)?),
            Request::SaveRecording { id, form } => self.save_recording(&id, form)?,
            Request::Route { id } => Response::Route(self.route(&id)?),
            Request::RouteMap { id, zoom } => Response::RouteMap(self.route_map(&id, zoom)?),
            Request::ExportRoute { id } => Response::RouteFile(self.export_route(&id)?),
            Request::DeleteRoute { id } => Response::CardioRecord(self.delete_route(&id)?),
            Request::Routes => Response::Routes(self.routes()?),
            Request::ImportFile { id, name, part, parts, data, offset_minutes } => {
                self.import_file((id, name), (part, parts), &data, offset_minutes)?
            }
            Request::ImportColumns { file, columns } => self.import_columns(&file, columns)?,
            Request::ImportRecords { file, records } => {
                Response::Imported { records: self.import_records(&file, &records)? }
            }
            Request::FormView { form } => Response::FormView(self.form_view(&form)?),
            Request::KeepDraft { form } => Response::Draft(self.keep_draft(&form)?),
            Request::Draft { id } => Response::Draft(self.draft(id.as_deref())?),
            Request::Drafts => Response::Drafts(self.drafts()?),
            Request::DropDraft { id } => {
                self.drop_draft(id.as_deref().unwrap_or_default())?;
                Response::Drafts(self.drafts()?)
            }
            Request::Pattern { slot, track } => {
                Response::Pattern(self.pattern(&slot, track.as_ref())?)
            }
            Request::ApplyPattern { slot, track, pattern, new_track } => Response::Patterned(
                self.apply_pattern(&slot, track.as_ref(), &pattern, &new_track)?,
            ),
            Request::QrCode { text } => Response::QrCode(qr::qr_code(&text)?),
            Request::FreeSuggestions { exercises } => {
                Response::FreeSuggestions(self.free_suggestions(&exercises)?)
            }
            Request::StartFree { id, exercises } => {
                self.start_free(&id, &exercises)?;
                Response::Workout(self.workout_view(&id, None)?)
            }
            Request::Agent => Response::Agent(self.agent()?),
            Request::SaveAgentSetup { base_url, model, context_tokens } => {
                self.save_agent_setup(&base_url, &model, context_tokens)?
            }
            Request::ClearAgentSetup => Response::Agent(self.clear_agent_setup()?),
            Request::TestAgent => Response::AgentTest(self.test_agent()?),
            Request::AgentPiece { call, text } => self.agent_piece(&call, &text)?,
            Request::AgentEnded { call, end } => self.agent_ended(&call, end)?,
            Request::Chats { before, limit } => Response::Chats(self.chats(before, limit)?),
            Request::Chat { id, before } => Response::Chat(self.chat(&id, before)?),
            Request::DeleteChat { id } => Response::Agent(self.delete_chat(&id)?),
            Request::AskAgent { chat, id, text, offset_minutes } => {
                Response::ChatTurn(self.ask_agent(&chat, &id, &text, offset_minutes)?)
            }
            Request::StopAgent { chat } => Response::ChatTurn(self.stop_agent(&chat)?),
            Request::ResumeAgent { chat, offset_minutes } => {
                Response::ChatTurn(self.resume_agent(&chat, offset_minutes)?)
            }
            Request::DecideProposal { id, confirm, offset_minutes } => {
                Response::ChatTurn(self.decide_proposal(&id, confirm, offset_minutes)?)
            }
            Request::UndoProposal { id } => Response::AgentProposal(self.undo_proposal(&id)?),
            Request::AgentChanges => Response::AgentChanges(self.agent_changes()?),
            Request::SetAgentRemembers { on } => Response::Agent(self.set_agent_remembers(on)?),
            Request::SaveAgentPreference { id, text } => {
                Response::Agent(self.save_agent_preference(&id, &text)?)
            }
            Request::DeleteAgentPreference { id } => {
                Response::Agent(self.delete_agent_preference(id.as_deref())?)
            }
            Request::AgentDiagnostics => Response::Text(self.agent_diagnostics()?),

            // Account and sync.
            Request::Account => Response::Account(self.account()?),
            Request::OpenAccount { account, device, device_name } => {
                self.open_account(&account, &device, &device_name)?
            }
            Request::SwitchAccount { account, device, device_name } => {
                self.switch_account(&account, &device, &device_name)?
            }
            Request::LeaveAccount => Response::Account(self.leave_account()?),
            Request::SyncCall => Response::ServerCall(self.sync_call()?),
            Request::SyncAnswer { status, body } => {
                Response::Synced(self.sync_answer(status, &body)?)
            }
            Request::Conflicts => Response::Conflicts(self.conflicts()?),
            Request::Settle { conflict, keep, both, new_id } => {
                self.settle(&conflict, &keep, both, &new_id)?;
                Response::Conflicts(self.conflicts()?)
            }
            Request::CheckWeight { workout, set, typed } => {
                Response::WeightCheck(self.check_weight(&workout, &set, typed)?)
            }

            Request::SaveSetup { workout, entry, text } => {
                self.save_setup(&workout, &entry, &text)?;
                Response::Workout(self.workout_view(&workout, None)?)
            }

            // The private check-in.
            Request::CheckIn { day, offset_minutes } => {
                Response::CheckIn(self.check_in(day, offset_minutes)?)
            }
            Request::SaveCheckIn { day, form, offset_minutes } => {
                self.save_check_in(day, &form, offset_minutes)?
            }
            Request::PrivateEntry { day, kind } => Response::Text(self.private_entry(day, kind)?),
            Request::SavePrivateEntry { day, kind, text, adult, offset_minutes } => {
                self.save_private_entry(day, kind, &text, adult, offset_minutes)?
            }
            Request::ClearCheckIn { day, offset_minutes } => {
                Response::CheckIn(self.clear_check_in(day, offset_minutes)?)
            }

            Request::SetClips { workout } => Response::SetClips(self.set_clips(&workout)?),
            Request::SaveSetClip { clip } => Response::SetClips(self.save_set_clip(clip)?),
            Request::DeleteSetClip { id } => Response::SetClips(self.delete_set_clip(&id)?),
            Request::LooseClips => Response::LooseClips(self.loose_clips()?),
            Request::ClipAngle { aspect, points } => {
                Response::ClipAngle(clips::angle_of(aspect, &points))
            }
            Request::ClipHeads { id } => Response::ClipHeads(self.clip_heads(id.as_deref())?),
            Request::FindClips { heads, into, id } => {
                Response::FoundClips(self.find_clips(&heads, into.as_ref(), &id)?)
            }

            // Routes in the account.
            Request::RoutesHere => Response::RoutesHere(self.routes_here()?),
            Request::RouteToSend { record } => Response::RouteToSend(self.route_to_send(&record)?),
            Request::TakeRoute { id, manifest, parts } => {
                Response::RouteTaken(self.take_route(&id, &manifest, &parts)?)
            }
        })
    }

    fn settings(&self) -> Result<Settings, Failure> {
        let unit = match self.store.setting(UNIT)?.as_deref() {
            None | Some("kg") => WeightUnit::Kg,
            Some("lbs") => WeightUnit::Lbs,
            Some(other) => {
                return Err(Failure::Storage { detail: format!("unknown unit setting {other:?}") });
            }
        };
        let formula = OneRepMaxFormula::from_key(self.store.setting(FORMULA)?.as_deref());
        let display_name = self.store.setting(DISPLAY_NAME)?.filter(|name| !name.is_empty());
        self.with_me(Settings {
            unit,
            language: self.language()?,
            formula: convert::formula(formula),
            display_name,
            logging: None,
            rest_sound: true,
            rest_vibration: true,
            palette: None,
            glass: None,
            palettes: Vec::new(),
        })
    }

    /// What every number and name is shown with.
    fn shown(&self) -> Result<Shown, Failure> {
        let settings = self.settings()?;
        Ok(Shown {
            unit: convert::core_unit(settings.unit),
            formula: convert::core_formula(settings.formula),
            language: settings.language,
            library: self.store.library()?,
        })
    }

    /// The language of the names the core sends.
    fn language(&self) -> Result<String, Failure> {
        Ok(self.store.setting(LANGUAGE)?.unwrap_or_else(|| "en".to_string()))
    }

    #[cfg(not(any(test, feature = "demo")))]
    fn demo(&mut self, _now: f64, _offset_minutes: i32) -> Result<wire::Home, Failure> {
        Err(bad("this build has no demo data"))
    }

    fn now_ms(&self) -> i64 {
        #[cfg(any(test, feature = "demo"))]
        if let Some(now) = demo::now() {
            return now;
        }
        (self.now)() as i64
    }
}

fn unit_text(unit: WeightUnit) -> &'static str {
    match unit {
        WeightUnit::Kg => "kg",
        WeightUnit::Lbs => "lbs",
    }
}

fn load_bar(wanted: Weight) -> Result<BarLoad, Failure> {
    let unit = convert::core_unit(wanted.unit);
    let mass = Mass::from_f64(wanted.value, unit).ok_or_else(|| Failure::BadRequest {
        detail: format!("{} is not a weight", wanted.value),
    })?;
    let rack = match wanted.unit {
        WeightUnit::Kg => Rack::standard_kg(),
        WeightUnit::Lbs => Rack::standard_lb(),
    };
    let loaded = rack.nearest(mass);
    Ok(BarLoad {
        wanted: weight(mass.to_weight(unit)),
        total: weight(loaded.total.to_weight(unit)),
        bar: weight(rack.bar()),
        per_side: loaded
            .per_side
            .iter()
            .map(|&(plate, count)| PlateCount { plate: weight(plate), count })
            .collect(),
    })
}

impl From<StoreError> for Failure {
    fn from(error: StoreError) -> Self {
        Self::Storage { detail: error.to_string() }
    }
}
