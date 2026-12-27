## Context

Read `docs/audit-1.6.0.md` first; `A3`, `B1` and so on refer to it. The crate map is in `rust-core-rewrite/design.md`.

## D1. The workout is its own record (A3, A4, B5, C3)

- `fittin-session` holds a `Workout` with exercises and sets, each with its own ID. Every set has an optional `planned` copy of what was suggested and an `actual` part that only the lifter fills in.
- It changes only through commands: start, complete, undo, edit, add, remove, move, swap, group as superset, skip, note, finish, discard. Each command has an ID, so a repeated tap does nothing.
- Each command is saved in one transaction before the screen changes.
- A plan change during a workout never touches the workout. Finishing compares nothing with the schedule.
- Only an explicit discard removes a workout, and it stays recoverable for 30 days.
- Changing a weight affects that set. "Also change the remaining sets like this one" is an offer, and covers only sets with the same plan.

How `fittin-session` and the store do it (2026-12-19):

- **A workout is its start plus its commands.** The start is the day as it was suggested (every set with a copy of its suggestion), or nothing for a free workout. A command is a batch of changes that belong together ("complete the top set and move the back-offs") with an id and a time. The workout on screen is the commands folded over the start, the same idea as D2.
- **Saving a command is one inserted row** (`workout_commands`). Nothing is updated in place, so a kill leaves either the workout before the command or after it. The columns for lists (run, start, finish, discard) are copies written in the same transaction.
- **Undo is a command** that takes a whole earlier command back; undoing the undo brings it back. Nothing is ever removed from the record.
- **Nothing fails.** A change that names a set that is no longer there does nothing and is reported.
- **Each set has three things:** `planned` (the suggestion, never changed, what the rules judge by), `aim` (what the lifter means to do, starts as the suggestion) and `done` (only what the lifter entered).
- **Swap:** the sets that are done stay with their exercise; the others go on with the new exercise and lose their weights. Neither is the planned slot any more, so the engine has no result for that lift today, like for a skipped exercise.
- **Discard** only marks the workout. It is listed as discarded and is removed for good by a purge of workouts discarded more than 30 days ago.
- **A run** is stored as its program version, its checkpoint and the lifter's changes (rows that are only added). A program is saved as a new version on every edit, so a run keeps the program it was started with.
- **Order of a run's events:** a workout stands where it was started, a change where it was made; at the same millisecond the ids decide. These are times the lifter sees and can correct, so every device with the same records replays the same order. (D6 "clocks are never compared" is about which copy of a record is newer, not about when training happened.) A workout entered later for a past day lands on that day.
- Not yet: sets as rows for history and analysis queries (step 6), gyms (the bar and plates of each exercise; 3.2b).

## D2. Program state is calculated (A7, A9, A15, B6, B7)

```text
state = checkpoint  +  completed workouts (in order)  +  manual changes
```

- A `ProgramRun` stores the program version, the checkpoint and manual changes. Week, stage, working loads and training maxes are a pure function of these and the workouts. The result is cached and can always be rebuilt.
- Logs no longer contain copies of progress.
- Editing an old workout recalculates forward. The lifter sees which future loads would change, then applies or keeps the current ones.
- A 1.x plan in progress imports its current state as the checkpoint. Old workouts become history and are not replayed, so no load changes on upgrade day.
- Two devices that trained offline merge by combining workouts; there is no progress record to fight over.

How `fittin_engine::run` does it (2026-12-19):

- The state is a fold: `start(checkpoint)`, then `apply(event)` for each event in order. An event is a completed workout or a manual change (set a max, a working weight or a stage; go to a week; skip a day; accept or decline a proposed max). `replay` keeps what every event did, so each load can be traced to the session or decision behind it.
- Nothing in it can fail. An event that names a day, lift, track, stage or proposal that does not exist does nothing and says why. A random test runs unchecked programs with random events and reads every state back from JSON.
- **Position.** The state holds the current week and which of its days are done. The days can be trained in any order; the week ends with its last day. A day trained twice, or a workout of another week, is judged by the rules and moves no position. After the last week the program is finished, or starts a new round if it says so; it never repeats by itself.
- **Rules** compare each performed set with the copy of what was suggested for it, which the workout carries. So a session is judged by what the lifter was asked to do that day, also when it is replayed later. A set the lifter added is not judged. A slot without a performed work set is no result.
- **Working weights** move relative to the track, not to the bar: 100 kg done with 105 kg gives 100 + step. A track has no weight of its own until its first session; until then it follows its start (a share of a max follows a corrected max). A track that asks takes the heaviest work set of its first session.
- **Max changes are proposals.** A rule or the review at the end of a block proposes; the max changes when the lifter accepts. A proposal is named by what caused it (workout and track, or round and block), so a replay gives it the same name and an answer finds it again.
- **Correcting an old workout:** replay with the correction, then `differences(before, after)` lists every max, working weight and stage that is not the same. To keep the old values the app adds the changes from `keep(...)` after the events; the state is then still nothing but the events replayed.
- **A day's sets** come from `plan_day(state, day, gym)`: every set with its weight, the way to load it, and the reason (`Why`). The rack rounds once. A back-off is planned from the top set as it is loaded and is calculated again from the top set that was lifted. When a max or working weight is not known, the set says what is missing; nothing is guessed.

## D3. Program model (B1, B4, B8, B16)

`Program → Block → Week → Day → Slot → SetGroup`

| Part | Choices |
|---|---|
| Load | fixed weight; % of training max; % of e1RM; % of a parent lift; RPE; % of today's top set; last time + step; open |
| Reps | fixed; range; AMRAP with minimum and cap; seconds |
| Group | straight; top set then back-offs; repeat until RPE; drop; cluster; superset link between slots |
| Progression of a slot | `ByWeek` (each week has its own groups) or `Ladder` (stages with rules, as in GZCLP) |
| Rules | typed conditions on reps, load and RPE of the performed sets; actions change the working load, stage or training max |
| End of block | go on, repeat, or finish with a review that proposes new training maxes |

- 1.x `periodized_tm` becomes `ByWeek`; `linear_tm` becomes `Ladder`.
- A rule sees the weight lifted. A skipped exercise is "no result", never a failure.
- Text form and grid are two views of the same model: `1x1 @8, 4x3 -10%`.

## D4. Loads (B2, B3, B9, B10, B14)

- A load is a value with a unit. Mixing kg and lb is a compile error.
- A working load and a max are different types, so RPE cannot be applied twice.
- Full precision until the end, then rounded **once** to the nearest load the selected gym can build: bar, collars, plate stock.
- Every suggested load keeps its explanation, for example `92.5% of 200 kg training max = 185 kg`.
- RPE outside the table is calculated or refused, never silently clamped.

### The kind of a max (2026-12-20)

A lift's own max is a training max, a one-rep max or a five-rep max, and the app asks for it by that name. GZCLP starts each main lift at 85 % of a five-rep max; converted from 1.x it used to ask for a "training max", and a lifter who entered a one-rep number got every set about 15 % too heavy. A share of a five-rep max is a plain share of it, like a share of a training max. Open: its explanation still reads "of your training max" when a set is a share of the max itself (no built-in program does that; GZCLP's sets are shares of the working weight).

### How gyms do it (2026-12-20)

- **One stock of plates, many bars.** A gym lists its plates once. Every item that is loaded with plates uses that stock with its own base weight and collars: a power bar, a deadlift bar, a safety bar, a leg press.
- **One-sided loading.** A dip belt, a landmine or a loading pin has one place for plates, so both plates of a pair can go on it. What carries the plates may weigh nothing: many lifters count only the plates on a machine. (The old rule "a bar must weigh something" is gone for this reason.)
- **Ready-made weights** are a list of the weights that exist (dumbbells, kettlebells, the plates of a stack), each in its own unit. A machine nobody described can be given plain steps.
- **The weight of a set is the number the lifter reads**: one dumbbell of a pair, the plate the pin is in.
- **Lookup:** the lifter's choice for the exercise in this gym, else the gym's item for that kind of exercise, else nothing. With nothing, the weight is not rounded: the app does not make up what a machine can do.
- **The engine only asks "what makes weights for this exercise here"** (`Gym::equipment`), so a test gym, a single rack and a stored gym are the same to it.
- **Until gyms can be edited in the app** (alpha), the api uses one standard bar for barbell lifts, a full row of dumbbells for dumbbell lifts (1 to 10 kg by 1 and to 100 by 2.5; 2.5 to 25 lb by 2.5 and to 200 by 5) and steps of 1 kg / 2.5 lb for everything else, and guesses the kind of an exercise from its id as 1.x did. The exercise catalog replaces the guess.

### How backups do it (2026-12-20)

- A backup is a whole copy of the database (`VACUUM INTO`), written under another name, checked (`quick_check`), and only then given its name. A file with the name of a backup is always a whole one.
- Copies are made once a day, before every schema update, and before every restore, so a restore can itself be taken back.
- Kept: the newest of each of the last 7 days, then of each week for 8 weeks, then of each 30 days for a year; copies from before an update or a restore for 90 days; the newest of all always.
- A restore refuses a damaged file and a file from a newer app before it touches anything.
- A restore happens inside the open database, in one transaction (SQLite's online backup, from a copy of the backup that was first brought to today's schema). No file is swapped and the store is never closed. So a restore that fails or is cut off leaves the old data whole, and another connection on the file sees the old data or the new, never a mix. The backup file itself is never changed.
- Periods of the keeping rule are counted from 1970 (UTC), not from now: counted from now, a daily prune would push every older copy out of its week and leave nothing older than 8 days.
- `synchronous = FULL` everywhere: a command that was answered is on the disk. One sync for each tap is the price of "never lose a set".
- The portable export (one readable file, merge on import) comes with sync, where the same merge is needed.

### How the app talks to the core for the logger (2026-12-20)

- The app sends one request and draws what comes back. It keeps no second copy of a workout: every change is one command, and the answer is the whole workout.
- The app makes the ids (run, workout, command, new set). The same id twice is done once, so a retry is always safe.
- A top set moves the aim of its back-offs inside the same command, in the api, so the log holds the new aims and a replay needs no gym.
- A suggestion travels with its reason in parts (`Why`), and the app builds the sentence in the lifter's language.
- The reasons of a workout's planned sets are calculated again from the run as it was before that workout. When the result no longer matches what the workout kept, the workout shows the weight it kept, without a reason.

### Open points of the correction preview (from its tests, 2026-12-20)

1. `Timeline::with_workout` takes the id apart from the workout; take it from the workout.
2. Two events of one kind with the same id are both replayed; keep one.
3. A hand-made `Place` with every day done and not finished leaves the run with no next day; it should move on.
4. After a correction that takes away the end of a block, `keep` brings back the place and the max, not the review question.
5. `keep` pins a working weight that the restored max already explains; it should restore the max and the place first and then keep only what is still different.

## D5. Honest numbers (C1, C4-C10)

- RPE is `recorded`, `imported-uncertain` (1.x value equal to the target) or absent. Only `recorded` is used for estimates.
- A single is an actual max. An estimate never replaces an actual.
- A PR is the best set of a session for that variation, compared with all earlier history. A first session sets the baseline and is not a PR.
- Hard sets per muscle: 1 for main muscles, 0.5 for assisting ones, always for the period shown.

### Numbers for the screens (2026-12-21)

What the redesigned screens (`next/app/DESIGN.md` §4) get from the core, all in `fittin-api` (`numbers.rs`, `program.rs`). A number that cannot be known is left out, never made up.

- **New requests.** `Program { id }` answers `ProgramView`; `Months { offset_minutes }` answers the months of the history; `SetFormula { formula }` and `SetDisplayName { name }` answer `Settings`, which now carries `formula` and `display_name`. `Home` gains `recent` and `trends`; `ProgramCard` gains `builtin`, `active`, `day_names` (the days of the first week) and `exercises` (distinct exercises in the whole program). Every older request answers as before, with the new fields filled.
- **A program's page.** A program that can be started, else the newest saved version of one the lifter made; an unknown id is a bad request. Slots on a track show the first stage, as at the start of a run; the run's own screens show the stage it is in. Maxes have values only when the current run is of this program. The page sends parts, not sentences: loads (`Open`, `Fixed`, `OfMax` with the lift's name and the kind of max the share rests on in the end, `OfTopSet`, `OfWorking`), track starts, conditions ("all of these" taken apart into a list) and actions, with stage and lift names instead of ids. The end of the program is the card's `ends`.
- **How long a day takes** (`DayCard`, `PlannedDay`, the page's days): what the program says about the day (`Day::minutes`, the 1.x `estimatedDurationMinutes`). Without that, 40 seconds for each set and the slot's rest after it (2 minutes when the slot names none, and after a warm-up never more than 1), no rest after the last set, rounded up to 5 minutes. Sets "until an RPE" count at their most.
- **Estimated one-rep max** of a done work set (`SetView`, and on `CardLine` the one of its best set): none without a weight above zero, outside 1 to 12 reps, for a warm-up or for a timed exercise. A single is its own max. With an RPE the lifter entered, the RPE chart, and nothing where the chart has no value; otherwise the formula of the settings (Epley unless chosen). In the unit of the set.
- **Workout totals** (`WorkoutView`, `WorkoutCard`): work sets of exercises that were not skipped. Volume is weight × reps of the done sets that have a weight and are not timed, added up exactly and shown in the unit of the settings (to 0.001). Duration is finish minus start, none while open or when the clock went back. The best set is the first with the highest estimate.
- **Months**: finished workouts that are not discarded, by the month of their start at `offset_minutes` from UTC (the app sends today's offset; the core knows no time zones, so after a change of summer time a workout within an hour of midnight can land in the next or last month). Offsets beyond 18 hours are refused. Newest month first; months without workouts are left out.
- **Recent and trends on the first screen.** `recent` is the last three finished workouts, as in the history. A trend is shown for each milestone lift with an estimate in the last 30 days: its best estimate there, the change from the best of the 30 days before (none without one), the number of workouts with an estimate in the last 30 days and the start of the newest. Milestone lifts are the main exercises of the current program's lifts with a max of their own (only squat, bench, deadlift and overhead press when the program has any of them, so converted accessories with a max stay out), a main exercise being the first slot on the lift or on a track that starts at a share of its max; without a run or such lifts, squat, bench press and deadlift as in 1.6.
- **Display name**: trimmed, at most 40 characters, empty means none.
- **One skipped set** (`SkipSet`): not done and no longer open. The program counts it as missed, the same as a set still open at the finish. Doing it, or an undo, takes the skip back.
- **"Next time" on the summary** (`Effect::Working`, 2026-12-24): the weights the lifter reads, not the one the program keeps. `to` is the heaviest work set of the next day that uses the track, planned and rounded as StartWorkout does it, in the state right after this workout; `from` is the heaviest one planned today, or lifted where the program left it open. Nothing is said when the next time has no weight (a test, a ladder that starts over). The kept weight stays visible as `Load::exact`. The preview of a correction (`Difference::Working`) follows the same rule and leaves out a weight that stays the same in this gym.
- **"Last time" compares like with like** (2026-12-25). The sets shown are those of the last time the same work was done: the same track of the same program (also in an earlier run of it), or without a track the same exercise on the same day of the week. Only when there is none, the last time the exercise was done at all, with `last_time_other_day`. An exercise the lifter added or swapped in is compared with the last time of all.
- **Speed** (2026-12-25). Nearly all the time of a request went into reading and parsing the JSON of every workout and of the program; replaying a run of 33 workouts takes 0.2 ms. The store now keeps the workouts as they stand and the programs it has read in memory (`store/src/known.rs`). A workout is forgotten before it is written to, and everything after a restore or a write by another connection, so it is never the truth. With 300 workouts, release build on the server: Home 39 to 7.5 ms, StartWorkout 107 to 15 ms, a command 45 to 10 ms; the demo data 1,570 to 320 ms. Home is below 10 ms, so its trends are left as they are.
- **Before a start** (`StartPreview { program, maxes }`): the days of the first week exactly as a run with these maxes would suggest them. Nothing is saved.
- **Demo data** (`Demo { now, offset_minutes }`, cargo feature `demo`, off in every build of the app): fills an empty database with a made-up lifter nine weeks into GZCLP, for the design page and previews. Only what the lifter enters is made up; it goes through the ordinary requests with a pretended clock, so every number shown is the core's own. The dice are seeded. A build without the feature refuses the request, so the wire is the same for both.

### Progress (P, 2026-12-27)

`fittin-analytics` (no IO, no clock) does the counting over plain sessions; `fittin-api` (`progress.rs`, `training.rs`) reads the finished workouts, asks it, and names what the numbers come from. Every number on the wire has its sets or workouts beside it (`SetRef`, `workouts`), and `WorkSets { exercise, workouts }` answers the sets behind a sum.

- **The estimate now** is the best of the last 30 days, compared with the best of the 30 days before. Without one in the last 30 days it is the best of the 30 days up to the last workout that has one, said so (`recent: false`) and without a change. A change is the difference of the two numbers as they are shown (0.5 kg or 1 lb), also in `LiftTrend`, so a screen always adds up.
- **Estimated and lifted stay apart.** Lifted one-rep maxes are singles only. The total is squat, bench press and deadlift (else high-bar squat, sumo deadlift), and there is none when one is missing.
- **Milestones** are kept for the milestone lifts. A new best estimate counts from 0.5 kg over the last one that counted; a weight record is a weight heavier than every earlier set with as many reps or more, at most the heaviest one per exercise and workout. The first workout with an exercise is where the lifter starts. The summary's `records` use the same function. They are not stored: they are found again from the workouts, so a corrected set corrects them. Only when the lifter last looked is stored (`milestones_seen`); before the first look, those of the last 14 days are new.
- **Stuck** is an exercise with at least 4 workouts since its best estimate, over at least 21 days, none better by 0.5 kg. **Away** is one not done for 42 days (as in 1.6). Both carry their reason.
- **Rep records** are the heaviest weight for exactly 1 to 10 reps. One is `covered` when as much was lifted for more reps.
- **Volume** is weight × reps of the work sets; a hard set is one at RPE 6 or more, or without an RPE. Weeks go from Monday where the lifter is; weeks of the program have the workouts of that week however long it took. An exercise belongs to squat, bench or deadlift by its movement (squat, horizontal press, hinge).
- **Muscles** get 1 for a hard set of an exercise that trains them first and ½ for one that trains them too, from the library; sets of an exercise without muscles are counted apart and said.
- **A finished workout that is moved** (`StartedAt`) keeps its length: its finish moves with its start.

### Exercises (T1, 2026-12-25)

- **The library** (`crates/library`, no IO) has the exercises of `assets/exercises/exercise_library.v1.json` (216, and 6 choices such as "Vertical Pull (Choose One)") and the lifter's own ones, which the store keeps in its table `exercises`. The file is checked by tests, not when the app starts.
- **Which exercise is it.** Programs of 1.x have several ids and names for one exercise (`bicep_curls`, `biceps_curl`). An exercise is found by its id, then by an older id, then by one of its names; the lifter's own ones by their id only. Last times, trends, milestones and "recently used" count by the library's id, so these are one exercise. The records themselves are not changed.
- **Names.** Programs and workouts keep the names they were saved with. Shown is the library's short name in the language of the app ("Overhead Press"; at most 22 Latin or 8 Chinese characters, no two alike; `short_names.rs`), and in search results and on the exercise's page also the name in full ("Standing Barbell Overhead Press"). This holds as long as the saved name is one the library has for the exercise. A name that says something else stays ("Barbell Curl (21s)", "Close-Grip Bench (week 9 single)"): replacing it would lose what the author wrote.
- **What an exercise is loaded with** comes from the program (its 1.x `equipmentType`), then the library. Barbell: the rack. Dumbbells: the pairs, per hand. Special bars (trap, EZ, safety, landmine): steps without plates, because nobody told us what the bar weighs. Machines, cables and mixed equipment: the library's step. Bands and pure bodyweight are not rounded. A built-in step below 2.5 kg becomes 0.5 kg or 2.5 lb, so that 12.5 kg stays 12.5 kg; other steps are the same number in kg and twice it in lb. The step of the lifter's own exercise stays exactly as entered. An exercise nobody knows moves in steps of 0.5 kg or 2.5 lb.
- **The lifter's own exercises** need a name in one language, a muscle and a step from 0 to 25. Their ids start with `user-exercise:`, as in 1.x. A renamed one keeps its old name as an alias; a deleted one is gone from the search and still names its workouts; saving it again brings it back.
- **Search**: names that start with the words, names that contain them, then everything else the library says (muscles, equipment, movement, execution, tags); each in the order "done last first, then by name". It also has the exercises only the current program or a finished workout knows.
- **Milestone lifts** are those the lifter chose; without a choice the main lifts of the program, else the big three.

### Programs the lifter owns (T2, 2026-12-27)

- **A form, not the program.** The editor gets `ProgramForm`: the program in one language, percentages as typed (85, not 0.85), positions counted from 0. Saving turns it back. What the lifter did not touch stays as it was: a text that is unchanged keeps its translations, one that was changed has none left, because a translation of an old text would be wrong. A form that was not changed gives exactly the same program (test).
- **Where it is saved.** The lifter's own program: a new version in its place; runs keep the version they started with. A built-in program and the program of the current run: a copy. When the name is taken, the copy is "GZCLP (2)". A form that was read before somebody else saved the program is not written over it: the core answers with the newer version.
- **Deleting** takes a program out of the list. Its runs and workouts stay, and so do its versions in the database.
- **Share codes.** Built-in programs are shared as codes of 1.6, so 1.6 can read them; the lifter's own ones use the same envelope with the program of 2.0 inside, which 1.6 cannot read. No built-in program fits in a QR picture (3,300 to 7,300 characters, a QR code holds 2,953), so the picture of a built-in one only names it: `fittin-plan:@<id>`. The lifter's own exercises that a program uses are part of its code, with their names.
- **What cannot be kept is said.** An imported code answers with the notes of what 1.x had and 2.0 has not.

### The run, and editing the past (T3 and T4, 2026-12-27)

- **One run goes on.** Starting or resuming a run ends the other one; it can be resumed later, where it was. `ProgramView.stopped` is the last run of a program that got as far as a workout and did not reach the end.
- **First weights.** Every track is listed once with its first weight and where it comes from: the program, a max, the lifter's own sets, or nothing. A suggestion rests on one set, which it names. It is 5 % lighter than what the set says when the set had at least the reps that are wanted (three more than the program asks for, or as many as its RPE leaves) or was a single; 10 % lighter when it goes by a one-rep max estimated from two to five reps; 15 % when it goes by one from more reps, by the main lift of the family, by a machine, or by a set older than 90 days. More than 15 reps give no weight from a one-rep max. A suggestion becomes a weight only when the lifter confirms it.
- **Leaving out a day** makes no record and moves no weight.
- **Giving a day back.** Deleting a workout and giving its day back keeps the week the run is in. A day of this week is open again; the last workout of the last week takes the run back to that week when nothing was trained since; an older day waits in `RunView.released`, to be trained or left out on its own, and the run does not move.
- **Records of a workout** compare with every earlier workout, not with the ones after it.

### Warm-ups (T6, 2026-12-27)

- **Who gets them**: a lift with a bar whose work sets have a weight, when the program has no warm-up of its own for it. Only the first lift of a movement: after squats nobody needs an empty bar for front squats. The lifter can turn them off for an exercise.
- **The steps**: the empty bar x10, then 40 % x5, 60 % x3, 80 % x2 of the first work set, and 90 % x1 when it has three reps or fewer. A lift from the floor has no empty bar. A step less than 9 kg over the one before it, or less than 4.5 kg under the work set, is left out. Every step is a weight the plates can make.
- **They belong to the plan of the day**, optional and with their own explanation ("60 % of 80 kg"). They do not count as sets of the program, take no part in its rules, and stay with the workout as they were when it started.

### Drops, and what the lifter saw (1.7.1, 2026-12-27)

- **A drop belongs to its set.** A program writes `3x8 w > 8 -25% > 12 15kg`: after each set, without a rest, 8 more with a quarter less and 12 with 15 kg. A share is of the weight just before it, rounded to what can be loaded. A set with drops is one work set, for the rules of the program and for the count of sets; the volume adds what was lifted in the drops. At most 20, as in 1.7.1, and none may be heavier than the one before.
- **What was done** is `Change::Drops`, only for a set that is done. Taking back the set takes back its drops.
- **What the lifter saw** (`Change::Observe`): reps left, missed, failed, assisted, partial, the standard met or not, and the machine. A set that failed, had help, was partial or did not meet the standard says nothing about strength: no estimated max, no record. For the program a set with any of these, or missed, is not a success. Its reps stay in the history as they were.
- **Drop sets of 1.x** are now imported with the program. They were left out with a note before.

### Old workouts from tables (1.7.1, 2026-12-27)

- **`crates/tables`** (no IO) reads the cells of CSV, tab-separated text or a sheet. The app takes an XLSX file apart and sends the raw text of each cell, so there is one reader of dates and units, with tests.
- **Nothing is guessed that could be wrong without anyone seeing it.** 03/04/2025 and a weight without a unit are issues until the lifter says what is meant. While a table has one issue nothing is imported, and every issue names its row.
- **Once.** The id of an imported workout comes from the table (its own id, or date, time and name), so the same table adds nothing the second time. A workout that is there with other sets, one that was deleted, and one that began in the same minute as another are left as they are and listed.
- **A set of seconds** has the seconds as its plan, because only a plan says that a set counts time. The table this app exports can be read again.
- **Difference from 1.7.1**: a workout from a table has no duration, because nobody knows it.

### Plans from tables, and plans to print (1.7.1, 2026-12-27)

- **A plan from a table** uses the same reader, columns and issues as old workouts. It becomes days of a form and is not saved: the lifter goes on with it in the editor. Rows of an exercise that follow each other are one slot, unless a rest or a note would be lost.
- An empty weight means that the lifter chooses it. A table without a column for the weight is refused, because the column is more likely there under an unknown name.
- **The page to print** loads nothing and runs nothing. A slot without sets of its own shows those of the first stage of its track.
- **The calendar file** has one event for a whole day. The same day on the same date keeps its id, so a calendar does not hold it twice.

### The plan of the year (1.7.1, 2026-12-27)

- **Dates and nothing else** (`fittin-engine::year`). Phases follow one another, each with the days of a program on dates or without sessions. It never says that something was trained and moves no weight, so it is stored as one setting and not as events.
- **What moves takes everything after it along.** A new start moves the phase; a new end moves its sessions from today on; days to recover cut the phase that is under way in two. What is past stays, and two phases never share a day: such a change is refused with its reason, and `PreviewYear` shows every day that would move.
- **Days are days of the calendar**, counted, not times: a change of summer time moves nothing.
- **A plan that cannot be read is kept.** One from a newer version, or a damaged one, is shown as such, and nothing is written over it.
- **Difference from 1.7.1**: a phase has weeks of a program instead of "cycles". They are the same for a program of one week; for a longer one, a cycle of 12 weeks could not be shortened. Plans of 1.7.1 are not imported yet.

### The lifter's own review (1.7.1, 2026-12-27)

- **It judges nothing.** `ReviewPeriod` counts the work sets of some days next to as many days before them, and every number carries its sets. A set without RPE and without reps left is not rated: it is counted apart, never taken for easy.
- **Hard** here is what 1.7.1 says: 2 reps left or fewer, or RPE 8 and more. The volume of the progress pages counts from RPE 6, and sets nobody rated: two questions, two rules, and the page names its rule.
- **Relative intensity** needs a max the lifter measured. It is used for one answer and stored nowhere. INOL adds up reps / (100 - percent); sets that failed, had help, had drops, had no weight or were as heavy as the max are listed with the reason and left out.
- **The queue** has work sets of the last 90 days that were not done as planned, or have a note. A set is marked by what it says now, so it comes back when it is changed.

### Gyms, palettes and the lifter's choices (2026-12-27)

- **Gyms** (`store/src/gyms.rs`, `api/src/gyms.rs`). Until one is saved there is the usual gym of the unit, made on the fly (`gym:kg`, `gym:lb`); the first change saves it under that id. One gym is in use. A gym has the unit of its collars; changing the unit of the app moves to a gym of that unit. A workout keeps the gym it was started in, so a finished one is always explained with the plates it was done with, also when the gym is deleted. Going to another gym in the middle of a workout aims the sets that are not done again, as one command that one undo takes back.
- **Of two ways to load a weight** the one with fewer plates is used, then the one with the heavier plates: 25 + 25 + 10, not 20 + 20 + 20.
- **Palettes** (`crates/look`, no IO). The contrast rules of 1.6 live only here: 4.5 for text on the background and on cards and for the text on the accent, 3 for quiet text and colours of data, no cyan or teal, strength and cardio far enough apart. A colour that fails comes back with the nearest one that passes. The app asks while a palette is edited; saving asks again.
- **Settings** (logging mode, signals of a rest, palette, glass) are in the database, so they are part of a backup. What the alpha kept on the device goes there once.
- **Export**: a table of every set that was done, in local time, and one JSON file with every table as it is stored. Tables whose name starts with `sync_` are about the device and its account: they are in no file.
- **Import** (`store/src/taken.rs`, `api/src/taken.rs`). The file becomes a database of its own in memory, at the schema it was written with, and is migrated like any other; then every workout, run, program, gym and setting is read once as the screens do. Only a file that passes is offered. *Add* passes over every id that was ever used here (also what was deleted), keeps the settings and the run that goes on here, and brings a workout only with all its commands; a program that is here in another version stays, and the version of the file is kept hidden for the runs that go by it. *Replace* takes the place of everything in one transaction. Both make a backup first where there are backups; a browser offers to save a file.
- **Delete everything** empties every table and the file itself (`VACUUM`) and deletes the backups on the device.

## D6. Sync (A1, A2, A5, A11)

- The order comes from a per-user number given by the server. Clocks are only shown, never compared.
- Each item in the upload queue succeeds, waits or asks on its own.
- Workouts merge set by set. If both devices changed the same set, the lifter sees both.
- A gym, an exercise or a cardio activity of the lifter goes to the account also when it was deleted before the first sync: workouts and records name it. Without its gym an open workout would show other loads on the new device.

## D7. Intended differences from 1.x

The comparison with the Dart engine stays. Every difference must be listed in `next/crates/engine/tests/intended_differences.rs` with its audit number, and any other difference fails CI. Expected: B1, B2, B3, B6, B7, B8, B9, B10, B11.

Planned mapping of the five built-in plans (2026-12-19, task 2.4; read from the plan files and the 1.x engine):

| 1.x | 2.0 |
|---|---|
| Periodized plan: one "phase" of 4 workouts, each exercise has one stage per week | One block with one week per stage; each slot writes that week's sets |
| After the last stage, the last week repeats forever (B1) | The program finishes; the lifter starts it again with new maxes |
| `trainingMaxLift` with a multiplier other than 1 | A lift that takes that share of the parent lift's max |
| Target = round(round(max x multiplier x week percent) x intensity) (B9) | One percentage of the max, rounded once at the rack |
| Intensity 0 or 1 with a target RPE: base x RPE table (table stops at RPE 6.5 and 12 reps, B10) | The slot's lift has a one-rep max; the set is `NxR @rpe` and the chart gives the weight, or the lifter chooses when the chart has no row |
| Exercise without a training max whose sets use the RPE table: the base weight acts as an estimated max | A lift of its own with a one-rep max; the imported base weight is that max, so the loads on upgrade day are the same |
| Rule `on_success: ADD_WEIGHT` on such an exercise | A rule of that week's slot that proposes to raise the estimated max |
| Exercise without a training max, plain multiples of the base weight, with rules (GZCLP T2, T3) | A track; sets are shares of its working weight |
| The same without rules (five-day split) | A track whose only rule takes the heaviest set of the session as the next working weight: "last time" instead of the start weight forever |
| GZCLP stages with "total reps" and "last set reps" success | Rules `TotalRepsDone` and `LastSetReps` |
| The new base is the last completed set (B11) | The working weight moves relative to itself |
| `MULTIPLY_WEIGHT 0` then a stage where the lifter enters the load (retest, restart) | That stage's sets are open; its rule takes a share of what was lifted as the new working weight |
| Retest week after every 12 GZCLP weeks | A second block of one week, and the program repeats |
| `cable_stack` and `bodyweight` units | Open until the gym model has machines (bodyweight: no weight) |

The model needs four additions for this: rules on a slot (for one week), the conditions `TotalRepsDone`, `Always` and `RpeAsPlanned`, and the action "take a share of what was lifted".

What the converter (`fittin_plan::program::from_v1`) decides beyond the table (2026-12-19). Each converted plan is stored as a readable outline in `next/crates/plan/tests/snapshots/from_v1/`, and what cannot be carried over is returned as a list of notes, never dropped silently.

- **A variation with its own rule gets its own max.** 1.x tied a variation (Romanian deadlift, close-grip bench, ...) to the main lift's training max and then ignored the variation's own "add weight" rule (B8). Raising the deadlift max because Romanian deadlifts went well would be wrong, so the variation gets a max of its own, the importer starts it at the share 1.x used, and its rule raises that. The main lift itself keeps the shared max, and its rule proposes to raise it. The same holds for a lift at a share other than 100% with such a rule.
- **A failure rule applies only after a failure.** The first rule whose condition holds is applied, and "on failure" is written as "in any other case". When a stage has only a failure rule, the success gets a rule without actions.
- **Tier** (2026-12-24): a slot has an optional short label, `Slot::tier`: "T1", "T2", "T3" from 1.x, or free text such as "Main" (at most 20 characters). It is only shown: on the program page, the planned day, the workout and the history card. It stays when an exercise is swapped. A plan whose exercises all have the same tier gets none, since 1.x gives every exercise T2 unless told otherwise.
- **The restart stage of GZCLP** has the name of its first stage in 1.x ("3x10"). Here it is "3x10 (restart)", in Chinese "3x10（重新开始）": a stage that asks for a weight and repeats the name of an earlier one says so. `Stage` has optional `translations` for this.
- **Exercise names in both languages.** 1.x wrote a few names of the built-in plans in one language only (four in GZCLP, all of Shen's split). `exercise_names.rs` has the other one, from the exercise catalog and the plan's own English description. It is looked up by the whole name, so names the lifter wrote stay, unless they are the same words.
- **The minutes of a day** are kept when they are from 1 to 1,440. The days of a retest week that only test have none.
- **Slots with the same id share their state**, as in 1.x: one track, or one lift when it is the same for both.
- **Numbers that cannot be kept** are moved to the nearest valid one (reps to 1-999, a target RPE to a half step from 1 to 10) or left open (shares above 10, weights above 10,000), each with a note.
- **Exact lookups.** `Exercise::stage_by_id` falls back to the first stage as 1.x does; the converter never uses it, so a rule that names a missing stage is reported, not redirected.

The comparison is step by step, so differences cannot pile up: for a 1.x state `s` and a session, converting `s` and planning with 2.0 must give the 1.x loads, and applying the session in 2.0 must give the converted result of 1.x, each except for the listed differences.

### Intended differences from 1.x (the list for build step 2)

`next/crates/engine/tests/import_parity.rs` trains each built-in plan in both engines at once: the 1.x port, and 2.0 started from `run::import` of the 1.x state. Three lifters do it: one as written, one with six extra reps on every AMRAP set, one who misses a rep in every third workout. Before each workout every set's weight is compared, and any difference that is not in this list fails the test. The counts are stored in `next/crates/engine/tests/snapshots/import_parity/`.

Differences in the weights (lifter "as written", 2026-12-19):

| Plan | Workouts | Sets compared | Same | Different |
|---|---|---|---|---|
| GZCLP (two retest weeks) | 110 | 2,558 | 2,499 | 59: rounding |
| Jacked & Tan | 24, then finished | 556 | 518 | 38: rounding |
| Powerbuilding | 48, then finished | 621 | 529 | 3 rounding, 30 lighter chart row, 59 left to the lifter |
| Five-day split | 110 | 1,848 | 1,848 | 0 |
| TSA | 32, then finished | 561 | 553 | 8 left to the lifter |

| | 1.x | 2.0 |
|---|---|---|
| B9 | Rounds the base weight, then each set; rounds the working weight after every rule | Keeps exact weights and rounds once, at the rack. At most one step apart |
| Halfway | Exactly between two loads: the heavier | The lighter |
| B10 | Reps above 12 and RPE below 6.5 are read from the nearest table row (15 reps as if 12) | The chart goes on to 15.5 reps to failure, so 6 reps at RPE 6 are lighter than at 6.5. Past its end (15 reps at RPE 9) the lifter chooses the weight |
| B1 | After the last week the plan repeats that week forever | The program is finished |
| B8 | A rule on a lift tied to a training max does nothing | The main lift: a proposal to raise its max. A variation: a max of its own, and a proposal to raise that. Declined in the comparison, so the loads stay comparable |
| Raising a max | The base weight of an accessory goes up by itself | The same amount, as a proposal the lifter accepts. Accepted in the comparison |

Differences the comparison cannot show, because its lifters do what the app says. Each has its own tests in `next/crates/engine/tests/run_rules.rs`:

| | 1.x | 2.0 |
|---|---|---|
| B6 | A success rule ignores the weight that was lifted | Sets count only at the planned weight or more |
| B7 | A skipped exercise counts as failed | A slot without a performed work set moves nothing |
| B11 | GZCLP takes the last completed set as the new base, so one heavy set moves the plan | The working weight moves by the rule, from where it was |
| No rules | The weight of an exercise without rules never changes | Its track follows what was lifted last time |
| No maxes | Without a training-max profile, the start weight of the exercise is used as if it were the max | The max is missing, and the app asks for it |
| Order | Workouts are done in the plan's order, or one reordered round | Any day of the week that is not done yet |
| Empty workout | A workout without exercises is a day | It is left out |

## D8. Bridge between Flutter and the core

`rust-core-rewrite/design.md` planned `flutter_rust_bridge`. It does not fit what the web storage
test found (checked 2026-12-18, version 2.13):

- On web it needs nightly Rust, shared memory and cross-origin isolation headers.
- It starts the core in the page and its own worker pool. The database must live in one worker
  that we start ourselves; its issue #2923 asks for exactly this and was closed as not planned.

So the bridge is ours and small:

- `fittin-api` has one entry point, `handle(request bytes) -> response bytes`, and a queue of
  events. A request is a command or a query; every command carries its own ID (D1).
- **Native:** Dart calls it through `dart:ffi`. The core runs on its own thread and wakes Dart
  with `NativeCallable.listener`.
- **Web:** the same bytes go by `postMessage` to the worker from `next/spikes/web-store`.
- Widget tests use a fake that answers the same requests, with no Rust.
- Dart types are generated from the Rust types with `serde-generate` (bincode). Its `i64` code
  fails in browsers, so API types use only `bool`, `i32`, `u32`, `f64`, text, lists, options,
  maps, structs and enums. A test over the type list enforces this. Times are `f64` milliseconds.

What the demo showed (2026-12-18, `next/app`, CI `next-app.yml`):

- One Flutter build hook (`hook/build.dart`, `native_toolchain_rust`) builds the core for the
  platform being built. No per-platform build scripts. `flutter test` on a desktop runs the
  same hook, so the bridge is tested against the real core.
- Android: the release APK carries the core for three ABIs, aligned to 16 KB on the 64-bit
  ones (`tool/check_apk.py`), and the integration test passes on an emulator. The hook adds
  the 16 KB flag only when `RUSTFLAGS` is unset.
- iOS: the release build passes. The core is a dynamic library there.
- Web: the same screen passes in Chromium, Firefox and WebKit, with the database kept
  across reload and browser restart. A second tab gets a clear "not available" answer.
- Answers are lent to Dart and counted (`fittin_lent`), so a test fails when one is not
  given back. `NativeCallable` is closed one timer tick after the core stops, because
  answers already sent are still on their way.
- `fittin-ffi` is the only crate that may contain `unsafe`; `tools/check_boundaries.py`
  enforces it.

## Risks

- **SQLite on web** works in Chromium: no data lost when the disk stops at any write, about 1 ms per action (`next/spikes/web-store/README.md`). Only one tab can hold the database, so a second tab must offer to take over. The app also runs in Firefox and in WebKit under Playwright (`next/app/tool/web_test.py`); the disk cut-off test has run in Chromium only, and Safari itself on a Mac or iPhone has not been tried.
- **Timers on the lock screen** differ per platform and need a real phone.
- **Everything in 2.0.0** makes a long road. From step 4 an alpha with its own app ID runs next to 1.x, with working export, so training data is never trapped in it.
