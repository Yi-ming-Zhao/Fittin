# Fittin 2.0 parity checklist

This file lists every feature of Fittin 1.6.0, the extras of 1.7.1 that a serious lifter
wants, and the places where 2.0 must do better than 1.6. Fittin 2.0 is ready for you to
check (plan step V) when every row is ticked.

**The rule: a row is ticked only when its Test column names a passing test.**

How to read a row:

- **ID**: a stable name for the row. Do not renumber. New rows go at the end of their section.
- **Feature (1.6)**: one behaviour you can check.
  - `2.0+` marks something new in 2.0 that makes it better than 1.6.
  - `Fix:` marks a 1.6 bug that 2.0 must not repeat.
  - `(core)` marks a rule of the Rust core. Its test is in the core.
- **1.6 source**: the file at tag `v1.6.0`. Paths are under `lib/src/presentation/`, unless they start with `lib/` or `ios/`. `@1.7.1` means the file at tag `v1.7.1`. `2.0+` means there is no 1.6 source.
- **2.0 screen**: the folder in `next/app/lib/features/` and the part of the screen.
  - `app/` is `next/app/lib/app/`.
  - `design/` is `next/app/lib/design/` (tokens, palettes, typography and components).
  - `—` means there is no screen.
- **Core support**: what the core gives the screen.
  - `Request::…`, `Response::…` and the other wire types are in `next/crates/api/src/wire.rs`.
  - `Change::X` means `Request::Command` with that change.
  - `core::`, `plan::`, `engine::`, `session::` and `store::` are crates in `next/crates/`.
  - `planned: <crate> <what>` is still to be built. The planned crates are library, analytics, body, media, cardio, agent, sync-protocol, sync and server.
  - `—` means only the app is involved.
- **Step**: the plan step that delivers the row. D = design check (design system and the five key screens), T = training complete, P = progress, B = body, C = cardio, M = me, A = AI agent, S = account and sync, X = 1.7.1 extras. Step V checks every row.
- **Test**: `path::test name`, with paths from `next/`. It stays empty until a test really covers the row. Tests of the alpha screens in `app/test/` count as long as they still pass after those screens move into `features/`.
- **✓**: ticked when the named test passes in CI.

Not in this file:
- Coach and meet features. They were dropped.
- Upgrading 1.6 and 1.7 user data. This is step 9 of the old plan, after V.
- 1.6 widgets that nothing used: `set_input_row`, `floating_timer_widget` (the rest-timer stub), `strength_level_ring`, `fittin_ring`, `weekly_progress_bar_chart`, `charts/step_chart`, `charts/heatmap_painter`, `NestedProgressRings`.

## 1. Shell and startup

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SH-01 | Splash: animated barbell (the plates slide on), "FITTIN" wordmark, status "preparing" or "load failed" | screens/startup_splash_screen.dart | app/startup | — | M | `app/test/settings_test.dart::"the bar and the name, words only when it takes long"`; `app/test/screens_test.dart::"a core that cannot be reached is said once, over everything (web: $web)"` | ✓ |
| SH-02 | A startup error offers Retry and "Continue locally" | screens/app_startup_gate.dart | app/startup | `Response::Failed` (`Failure::Storage`) | M | `crates/ffi/tests/ffi.rs::a_database_that_cannot_be_opened_is_reported_on_every_request_until_it_can`; `app/test/screens_test.dart::"a core that cannot be reached is said once, over everything (web: $web)"`; `app/test/settings_test.dart::"data that cannot be opened: Try again opens it when it can be"` (the start needs neither an account nor the network, so it is always local) | ✓ |
| SH-03 | Startup loads the preferences, the language and the logging mode before the first screen | lib/main.dart | app/startup | `Request::Settings` | M | `app/test/settings_test.dart::"the logging mode and the signals of a rest are kept in the core"`; `app/test/settings_test.dart::"what the alpha kept on the device goes to the core once"` | ✓ |
| SH-04 | An account switch shows a loading screen, or "account unavailable" with Retry | screens/app_startup_gate.dart | app/startup | planned: sync account switch | S | | |
| SH-05 | Built-in plans are written on the first run and again when the bundled plans change | lib/src/data/seeds/built_in_seed_coordinator.dart | — | store seeding, `Request::Programs` | D | `crates/api/tests/core.rs::a_new_database_has_the_built_in_plans_and_the_newest_schema`; `crates/api/tests/core.rs::built_in_plans_are_written_once_per_app_version_at_the_clock_time` | |
| SH-06 | Floating glass pill tab bar with six tabs (Today, Plans, AI, PR, Body, Me) and the 1.6 icons; the active tab is an accent capsule | widgets/glass_bottom_nav.dart | design/tab_bar | — | D | | |
| SH-07 | Inactive tab labels hide on narrow screens (1.6: 390 px or less; 2.0: below 400 px) | widgets/glass_bottom_nav.dart | design/tab_bar | — | D | | |
| SH-08 | 2.0+: The tab bar is 64 px tall, 12 px above the safe area (52 px in 1.6 was too small for gym hands) | 2.0+ | design/tab_bar | — | D | | |
| SH-09 | All six tabs stay alive between switches; their state and scroll position are kept | screens/app_shell_screen.dart | app/shell | — | D | | |
| SH-10 | Motion follows the system "reduce motion" setting (1.6: the splash only; 2.0: every animation) | screens/startup_splash_screen.dart | design/motion | — | D | | |
| SH-11 | 2.0+: Phone first: one column of at most 430 px; from 840 px wide, two columns instead of stretched cards | 2.0+ | design/page_scaffold | — | D | | |
| SH-12 | 2.0+: Nothing overflows at 320 px and 390 px wide, at 1.3× text, in English and Chinese | 2.0+ | every screen | — | D | | |
| SH-13 | 2.0+: Touch targets are at least 48 px (56 px in the session), checked by a test | 2.0+ | every screen | — | D | | |
| SH-14 | 2.0+: Every screen has a designed empty, loading and error state; an unknown value shows "—" or an invitation, never 0 | 2.0+ | every screen | — | D | | |
| SH-15 | 2.0+: One type scale (six text sizes and three number sizes from the palette fonts), tabular figures, weights without a trailing ".0" | 2.0+ | design/typography | — | D | | |
| SH-16 | 2.0+: A core that cannot be reached is said once, over everything; a refused request says what failed, with Try again | 2.0+ | app | `Response::Failed` | D | `app/test/screens_test.dart::"a core that cannot be reached is said once, over everything (web: $web)"`; `app/test/screens_test.dart::"a refusal of the core is said, and Try again asks again"` | |

## 2. Today

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| TD-01 | Date eyebrow in English ("Sunday, Dec 21") and in Chinese (month, day and weekday) | screens/home_dashboard_screen.dart | today/header | — | D | | |
| TD-02 | 2.0+: Greeting with the display name ("Good evening, Yiming"); 1.6 computed it but never showed it | 2.0+ | today/header | planned: settings display name | D | | |
| TD-03 | Trophy button only when there are unread milestones; a tap marks them as seen and opens "Training milestones" (slides in from the top right) with up to 5 tiles (exercise, actual or estimated value, date) and "View PR dashboard" | screens/home_dashboard_screen.dart | today/milestones | `Request::MilestoneFeed`, `Request::MilestonesSeen` | P | `app/test/progress_test.dart::"Today has a trophy while a milestone is new"`; `crates/api/tests/progress.rs::milestones_are_new_until_the_lifter_has_looked` | ✓ |
| TD-04 | A milestone tile opens the exercise deep dive, or the PR dashboard when there is no summary | screens/home_dashboard_screen.dart | today/milestones | `Milestone.exercise` | P | `app/test/progress_test.dart::"Today has a trophy while a milestone is new"` | ✓ |
| TD-05 | Hero card: "Next session", workout name, "plan · Week W · Day D", cycle strip, exercise count, estimated minutes | widgets/today_workout_hero_card.dart | today/hero | `Request::Home` (`RunView`); planned: api day minutes | D | | |
| TD-06 | 2.0+: The hero lists the day's exercises as sets × reps × weight (AMRAP "1 × 5+", range "3 × 8–12", unknown "Enter weight"), 5 rows then "+ N more" (1.6 showed only the first exercise) | 2.0+ | today/hero | `Request::Day` (`PlannedSlot`) | D | | |
| TD-07 | 2.0+: Tapping a weight in the hero opens "Why this weight" | 2.0+ | today/hero | `Load.why` | D | | |
| TD-08 | "In progress" dot and Resume when a workout is open (2.0: "Resume · 7 of 18 sets") | widgets/today_workout_hero_card.dart | today/hero | `Home.open` | D | | |
| TD-09 | Tapping the hero starts or resumes the session with the slide/fade route; a failure is shown | widgets/today_workout_hero_card.dart | today/hero | `Request::StartWorkout`, `Request::Workout` | D | | |
| TD-10 | 2.0+: Starting twice (a double tap) opens one workout | 2.0+ | today/hero | `Request::StartWorkout` (id made by the app) | D | `crates/api/tests/workouts.rs::a_workout_is_started_once_with_the_sets_of_its_day` | |
| TD-11 | "Choose today's workout": the remaining days of the week, #1 "Currently scheduled", the others "Move to today"; two changes at once are prevented | widgets/today_workout_hero_card.dart | today/choose_sheet | `RunView.days`, `Request::StartWorkout` (`day`), `RunView.released`, `Request::StartReleased` | T | `crates/api/tests/released.rs::an_older_day_waits_on_its_own_and_the_run_stays_where_it_is`; `app/test/today_test.dart::"another day of the week can be chosen and started"`; `app/test/plan_control_test.dart::"a day is skipped, and a day that was given back is trained later"` | ✓ |
| TD-12 | "Skip this training day": a confirm, then the day is skipped with no record and no progression | widgets/today_workout_hero_card.dart | today/choose_sheet | `Request::SkipDay`, `Request::SkipReleased` | T | `crates/api/tests/run_control.rs::a_day_is_left_out_without_a_record_and_without_a_change_of_weights`; `app/test/plan_control_test.dart::"a day is skipped, and a day that was given back is trained later"` | ✓ |
| TD-13 | The share button opens Share for the active plan | widgets/today_workout_hero_card.dart | today/header | `Request::ShareProgram` | T | `crates/api/tests/own_programs.rs::a_built_in_program_is_shared_whole_and_by_its_name`; `app/test/plan_control_test.dart::"the plan is shared from Today"` | ✓ |
| TD-14 | No active plan: "Choose a training plan" with Browse plans (opens the Plans tab), Free training and Record cardio | widgets/today_workout_hero_card.dart | today/hero | `Home.run` is none | D | | |
| TD-15 | Loading skeletons; an error card with Retry; "no active plan" hides the section instead of showing an error | screens/home_dashboard_screen.dart | today | — | D | | |
| TD-16 | Cycle card (only with training history): "CYCLE", %, bar, "week X of Y · day N of M"; a tap opens Advanced analytics | screens/home_dashboard_screen.dart | today/stat_cards | `RunView`; the tap opens the training calendar by week of the program | P | `app/test/progress_test.dart::"the cards of Today open the weeks of the program and the page of the lift"` | ✓ |
| TD-17 | e1RM card: one page per lift (Squat, Bench, Deadlift) with e1RM, ± change, "N sessions logged · date", tappable dots; a tap opens the PR dashboard; hidden when no lift has data (never zeros) | screens/home_dashboard_screen.dart | today/stat_cards | `Home.trends`; the tap opens the page of the lift | P | `app/test/progress_test.dart::"the cards of Today open the weeks of the program and the page of the lift"` | ✓ |
| TD-18 | Activity card "Big three history · N e1RM entries · latest date" opens the PR dashboard | screens/home_dashboard_screen.dart | today/activity_card | in the e1RM card (TD-17) and on the PR tab: `Request::Progress` | P | `app/test/progress_test.dart::"the tab shows the three lifts, their total and the line of the chosen one"` | ✓ |
| TD-19 | 2.0+: Recent sessions: the last 3 finished workouts open their record; "History ›" | 2.0+ | today/recent | `Request::History` | D | | |
| TD-20 | Quick actions: Free training and Record cardio | screens/home_dashboard_screen.dart | today/quick_actions | — | D | | |
| TD-21 | The hero and its Start button fit on a 390 × 844 phone without scrolling; the layout condenses below 720 px of height | screens/home_dashboard_screen.dart | today | — | D | | |

## 3. Session

### Header and exercises

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-01 | Back leaves the session and keeps the workout open to resume | screens/active_session_screen.dart | session/top_bar | `Home.open` | D | `app/test/session_test.dart::"the rest counts up from the last set, also outside the session"` | ✓ |
| SS-02 | Header: "workout · W#/D#", exercise name, "tier · Set x of y"; 2.0+: elapsed time in the top bar | screens/active_session_screen.dart | session/exercise_header | `WorkoutView`, `EntryView` | D | `app/test/session_card_test.dart::"which set it is, how to swipe, the plan and why, and a tap on the rail"` | ✓ |
| SS-03 | Exercise switcher: every exercise with a done/total badge and its tier; a tap jumps to it | screens/active_session_screen.dart | session/session_sheets | `EntryView.sets` | D | `app/test/session_test.dart::"the menu of an exercise: add a set, note, skip, bring back, move, swap"` | ✓ |
| SS-04 | Replace the exercise with another one | screens/active_session_screen.dart | session/session_sheets | `Change::Swap` | T | `app/test/session_test.dart::"the menu of an exercise: add a set, note, skip, bring back, move, swap"` | ✓ |
| SS-05 | Replace after some sets: the done sets stay with the old exercise and the rest move (1.6 locked Replace once a set was resolved) | lib/src/application/active_session_provider.dart | session/session_sheets | `Change::Swap` | T | `crates/session/tests/changes.rs::a_swap_after_some_sets_keeps_them_with_their_exercise_and_moves_the_rest` | ✓ |
| SS-06 | A bodyweight replacement drops the weights; the planned lift keeps its progress | lib/src/application/active_session_provider.dart | session/session_sheets | `Change::Swap` | T | `crates/session/tests/program.rs::swap_to_a_bodyweight_exercise_finishes_normally_and_the_lift_keeps_its_progress` | ✓ |
| SS-07 | Exercise catalog sheet: search, equipment and muscle chips, rows with the equipment icon, "equipment · muscles" and a "custom" tag; 2.0+: without a search the ones like it come first for a swap, then those done lately | widgets/exercise_catalog_sheet.dart | session/exercise_picker, widgets/exercise_finder | `Request::Exercises` (`query`, `equipment`, `muscle`), `Request::Choices`, `ExerciseCard` | T | `app/test/exercise_picker_test.dart::"for a swap the ones like it come first, then those done lately"`; `app/test/exercise_picker_test.dart::"a name that is known is found, one that is not can be added"`; `crates/api/tests/choices.rs` | ✓ |
| SS-08 | KG/LB display toggle per exercise, only for kg or lb loads | screens/active_session_screen.dart | session/exercise_header | `Weight.unit`; planned: api display unit per entry | D | | |
| SS-09 | A banner when saving the draft fails, with Retry | screens/active_session_screen.dart | session/session_screen | `Failure::Storage` | D | `app/test/session_card_test.dart::"a set that could not be saved is said, and Try again saves it once"` | ✓ |
| SS-10 | GZCLP instructions on the exercise: T1 5RM retest and T2 3×10 restart | screens/active_session_screen.dart | session/exercise_header | `EntryView.hint` | D | | |
| SS-11 | A set without a known weight asks for one before it can be logged (1.6: a weight of 0 opened the weight dialog) | screens/active_session_screen.dart | session/set_card | `Target::Missing` | D | `app/test/session_test.dart::"an exercise of its own: typed, added with one set, recorded without a weight"` | ✓ |

### The set card

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-12 | Card logger: the current set card with up to two upcoming cards (set #, weight) behind it | screens/active_session_screen.dart | session/card_stack | `WorkoutView` | D | `app/test/session_card_test.dart::"a tap on Log set logs the set as it shows, the next card is current"` | ✓ |
| SS-13 | Card head: a "Set x/y" pill with the role (work, warm-up, top set, back-off, AMRAP); prescribed weight × reps ("+" for AMRAP) and target reps | screens/active_session_screen.dart | session/set_card | `SetView.planned`, `SetView.back_off` | D | `app/test/session_card_test.dart::"which set it is, how to swipe, the plan and why, and a tap on the rail"`; `app/test/session_card_test.dart::"a tap on Log set logs the set as it shows, the next card is current"` | ✓ |
| SS-14 | Reps −/+ within 0–99 | lib/src/application/active_session_provider.dart | design/stepper (`StepPill`) | `Change::Record` | D | `app/test/session_card_test.dart::"the weight on the pad, and by its quick values"` | ✓ |
| SS-15 | Weight −/+ by 2.5 kg or 5 lb (2.0: to the next weight the gym can load); tap the number to type it | screens/active_session_screen.dart | design/stepper, design/number_pad | `Request::Load` (`Pick`), `Change::Aim` | D | `app/test/session_card_test.dart::"the weight on the pad, and by its quick values"`; `crates/api/tests/rest.rs` | ✓ |
| SS-16 | RPE in steps of 0.5, empty by default, can be cleared (1.6: a dialog for 0–10; 2.0: a ruler from 6 to 10, and the whole scale behind its first stop) | screens/active_session_screen.dart | design/rpe_ruler | `DoneSet.rpe` | D | `app/test/session_card_test.dart::"RPE on the ruler: tapped, cleared by the same tap, dragged, and any value"` | ✓ |
| SS-17 | Log button (a check that scales and glows when pressed; 2.0: "Log set", 64 px, the one button of the dock) and Skip (2.0: a swipe down, or the first tile of the set sheet) | screens/active_session_screen.dart | design/session_dock, session/set_dock | `Change::Record` | D | `app/test/session_card_test.dart::"a tap on Log set logs the set as it shows, the next card is current"`; `app/test/session_card_test.dart::"the sheet of a set keeps every tile in its place, dimmed when it cannot be used"` | ✓ |
| SS-18 | Barbell drawing: Olympic kg colours (25 red, 20 blue, 15 yellow, 10 green, 5 white, 2.5 black), grey lb plates, sized by weight, both sides, collars, sleeve and shaft; caption "per side 20 × 1 + …" or "bar only" | screens/active_session_screen.dart, widgets/barbell_plate_preview.dart | design/plate_bar | `SetView.plates` (`Plates`) | D | | |
| SS-19 | Dumbbell drawing labelled "per dumbbell" or "combined load"; without an equipment drawing, the compass "Swipe in any direction" (2.0: the bodyweight glyph, or nothing for machines) | widgets/dumbbell_weight_preview.dart, screens/active_session_screen.dart | design/dumbbell_glyph | planned: api per-hand flag | D | | |

### Gestures and the traditional logger

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-20 | Swipe up logs the set | screens/active_session_screen.dart | session/card_stack | `Change::Record` | D | `app/test/session_card_test.dart::"swipes: up logs, down skips, left and right move, a short one does nothing"` | ✓ |
| SS-21 | Swipe down skips the set | screens/active_session_screen.dart | session/card_stack | `Change::SkipSet` | D | `app/test/session_card_test.dart::"swipes: up logs, down skips, left and right move, a short one does nothing"` | ✓ |
| SS-22 | Swipe left goes to the next set; swipe right goes to the previous one | screens/active_session_screen.dart | session/card_stack | — | D | `app/test/session_card_test.dart::"swipes: up logs, down skips, left and right move, a short one does nothing"` | ✓ |
| SS-23 | While dragging, the stamp LOG / SKIP / NEXT / PREVIOUS fades in and the border turns to the gesture colour (log = success, skip = danger, navigate = info; Porcelain Ink has its own; custom palettes use cardio) | screens/active_session_screen.dart, theme/fittin_theme.dart | session/card_stack | — | D | `app/test/session_card_test.dart::"the stamp of a swipe shows while the card is dragged"` | ✓ |
| SS-24 | Gesture thresholds: the direction locks after 18 px when one axis is 1.15× the other; commit at 56 px or 700 px/s; fly-out 140 ms | screens/active_session_screen.dart | session/card_stack | — | D | `app/test/session_card_test.dart::"swipes: up logs, down skips, left and right move, a short one does nothing"`; `app/test/session_card_test.dart::"quick flicks, all their moves in one frame, each go one card on"` | ✓ |
| SS-25 | Gesture hint "←/→ SET · ↑ LOG · ↓ SKIP" (2.0: in the first three workouts only) | screens/active_session_screen.dart | session/set_card | — | D | `app/test/session_card_test.dart::"which set it is, how to swipe, the plan and why, and a tap on the rail"` | ✓ |
| SS-26 | Traditional logger as the other mode: target summary (weight · reps · RPE), reps and weight steppers (tap to type), performed RPE, Check and Skip (2.0: the Classic list over a low card of the current set, with the same dock; the bar is only on the card) | screens/active_session_screen.dart | session/classic | `Change::Record` | D | `app/test/session_card_test.dart::"the classic list logs with the same commands"` | ✓ |

### Moving through the workout

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-27 | Set rail: completed, skipped, current (with a ring) and upcoming; tap a segment to select its set; 2.0+: a long press shows "102.5 × 5 @8" | screens/active_session_screen.dart | design/set_rail | `SetView.done` | D | `app/test/session_card_test.dart::"which set it is, how to swipe, the plan and why, and a tap on the rail"` | ✓ |
| SS-28 | Logging or skipping moves to the next unresolved set, then to the next exercise with open sets | lib/src/application/active_session_provider.dart | session | — | D | `app/test/session_card_test.dart::"a tap on Log set logs the set as it shows, the next card is current"` | ✓ |
| SS-29 | A skipped set stays "skipped" in the rail and in history, apart from the sets not done yet | lib/src/application/active_session_provider.dart | session | `Change::SkipSet` | D | `app/test/session_card_test.dart::"swipes: up logs, down skips, left and right move, a short one does nothing"`; `crates/session/tests/changes.rs::a_skipped_set_is_not_one_of_the_remaining_ones` | ✓ |
| SS-30 | A new weight goes to the later unresolved sets (2.0 asks "also change the N remaining sets?"; never when editing history) | lib/src/application/active_session_provider.dart | session | `SetView.same_after` | D | `crates/api/tests/workouts.rs::the_remaining_sets_with_the_same_plan_are_named`; `app/test/session_test.dart::"a new weight for a set offers the same for the remaining sets like it"` | ✓ |
| SS-31 | The draft is saved after every change; killing the app loses nothing | lib/src/application/active_session_provider.dart | session | `Request::Command` (one stored row per command) | D | `crates/store/tests/kill.rs::test` (own harness); `crates/session/tests/commands.rs::process_killed_after_any_command_the_next_start_shows_it_applied` | ✓ |
| SS-32 | An open workout is still there after the app restarts | lib/src/application/active_session_provider.dart | session | `Home.open` | D | `app/test/restart_test.dart::"a set recorded without a max is there after the core starts again"` | ✓ |

### Kept from the 2.0 alpha

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-33 | 2.0+: Logging a set starts the rest: it counts up, against the planned rest of the exercise (1.6 had only an unused stub) | widgets/floating_timer_widget.dart (stub) | session/rest | `WorkoutView.rest` (`RestView`) | D | `app/test/session_test.dart::"the rest counts up from the last set, also outside the session"`; `crates/session/tests/rest.rs`; `crates/api/tests/rest.rs` | ✓ |
| SS-34 | 2.0+: The rest keeps running when the session is left (a rest pill above the tab bar). The planned rest can be changed for the workout or for good, and the rest started again | 2.0+ | session/rest, session/rest_sheet | `Change::Rest`, `Request::SetRest` | D | `app/test/session_test.dart::"the rest counts up from the last set, also outside the session"`; `app/test/session_test.dart::"the rest sheet: longer, shorter, always, and a new start"` | ✓ |
| SS-35 | 2.0+: At the end of the planned rest: one colour gives way to another, one beep and haptics, also on another tab | 2.0+ | session/rest | — | D | `app/test/session_test.dart::"the end of the planned rest sounds once, also when Today is open"`; `app/test/session_test.dart::"a rest is in one colour until it is over, then in the other, with other words"`; `app/test/design_palettes_test.dart::"The two colours of a rest"` | ✓ |
| SS-36 | 2.0+: Undo takes back the last command and its rest; an undo can be undone | 2.0+ | session/set_dock | `Change::Undo` | D | `crates/session/tests/commands.rs::undo_goes_back_one_command_at_a_time_and_an_undo_can_be_undone`; `app/test/flow_test.dart::"a program from its start to what it does with the first day"` | ✓ |
| SS-37 | 2.0+: A double tap logs one set | 2.0+ | session/set_dock | `Request::Command` (id made by the app) | D | `crates/session/tests/commands.rs::double_tap_on_complete_completes_one_set_once_and_it_can_be_undone` | ✓ |
| SS-38 | 2.0+: "Last time" for the exercise on the set card: of the same track or day of the plan (T1 with T1), else the last time at all, marked as another day | 2.0+ | session/set_card | `EntryView.last_time`, `last_time_other_day` | D | `crates/api/tests/workouts.rs::last_time_shows_the_work_sets_of_the_newest_finished_workout`; `crates/api/tests/last_time.rs::the_heavy_bench_is_compared_with_the_heavy_bench`; `app/test/session_card_test.dart::"last time is the same kind of day; from another day it says so"` | ✓ |
| SS-39 | 2.0+: "Why this weight" from the set card | 2.0+ | session/why_sheet | `Load.why` | D | `app/test/session_card_test.dart::"which set it is, how to swipe, the plan and why, and a tap on the rail"` | ✓ |
| SS-40 | 2.0+: Exercise menu: add a set, note, skip, bring back, move (by its handle), swap | 2.0+ | session/session_sheets | `Change::AddSet`, `NoteEntry`, `Skip`, `Move`, `Swap` | D | `app/test/session_test.dart::"the menu of an exercise: add a set, note, skip, bring back, move, swap"` | ✓ |
| SS-41 | 2.0+: Set sheet: skip, add one after, note, not done, remove; a set of your own can be a warm-up | 2.0+ | session/set_sheet | `Change::AddSet`, `NoteSet`, `Clear`, `RemoveSet`, `Role` | D | `app/test/session_test.dart::"the menu of a set: add one after, note, not done, remove"`; `app/test/session_card_test.dart::"the sheet of a set keeps every tile in its place, dimmed when it cannot be used"`; `crates/session/tests/changes.rs::a_set_the_lifter_added_can_be_a_warm_up_and_one_of_the_program_keeps_its_role` | ✓ |
| SS-42 | 2.0+: Add an exercise of your own by name and log it without a weight | 2.0+ | session/exercise_picker | `Change::AddEntry` | D | `app/test/session_test.dart::"an exercise of its own: typed, added with one set, recorded without a weight"` | ✓ |
| SS-43 | 2.0+: Discard the workout with Undo in a toast; restore it later from Discarded | 2.0+ | session/set_sheet | `Change::Discard`, `Change::Restore` | D | `app/test/session_test.dart::"a discarded workout can be taken back at once, or later from Discarded"` | ✓ |

### Finish and summary

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-44 | Finish asks first ("Confirming will save this workout and advance the next workout plan"; 2.0: a sheet that lists the sets not done) | screens/active_session_screen.dart | session/session_sheets | `Change::Finish` | D | `app/test/session_card_test.dart::"finish says what is not done, keeps training on no, shows the summary on yes"` | ✓ |
| SS-45 | Finishing runs the progression, loads the next day and refreshes Today, history and analytics | lib/src/application/active_session_provider.dart | session | `Change::Finish`, `WorkoutView.effects` | D | `crates/api/tests/effects.rs::a_good_day_of_gzclp_moves_its_weights_and_a_missed_one_its_stage` | ✓ |
| SS-46 | 2.0+: A workout summary after Finish, with volume, sets done / total and top e1RM, and highlights only when real (PRs, stage changes); 1.6 showed only the snackbar "Workout saved. Next day loaded." | 2.0+ | summary | `WorkoutView.totals`, `WorkoutView.records` | D | `app/test/summary_share_test.dart::"new records are named, with what was the best before: en"`; `app/test/session_card_test.dart::"finish says what is not done, keeps training on no, shows the summary on yes"`; `crates/analytics/tests/analytics.rs::a_new_record_beats_every_earlier_set_with_as_many_reps` | ✓ |
| SS-47 | 2.0+: "What the program does with this": the next weight per lift, and questions about maxes with Yes / Not now | 2.0+ | history/summary | `Effect`, `Request::Decide` | D | `app/test/flow_test.dart::"a program from its start to what it does with the first day"`; `crates/api/tests/effects.rs::a_question_about_a_max_waits_for_the_lifters_answer` | ✓ |
| SS-48 | 2.0+: Summary per exercise: # · weight × reps · RPE · e1RM; warm-ups dim, skipped sets struck through, the best set marked | 2.0+ | summary | `SetView` | D | `app/test/summary_share_test.dart::"each set of an exercise: done with its estimate, or left out"` | ✓ |
| SS-49 | 2.0+: The summary says when a week or the whole program is done | 2.0+ | history/summary | `Effect::WeekDone`, `Effect::ProgramDone` | D | `crates/api/tests/effects.rs::the_last_day_of_a_week_moves_on_and_the_last_week_ends_the_program` | ✓ |

### Weight tools

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| SS-50 | Converter (from the set sheet, or Me): kg/lb switch, weight input, converted value, the nearest weight the gym can load | widgets/weight_tools_sheet.dart | me/converter_sheet | `Request::Convert` | T | `app/test/settings_test.dart::"kilograms become pounds, also the other way around"` | ✓ |
| SS-51 | Converter: plate loading for the weight; "Use for this set" applies the value and the unit | widgets/weight_tools_sheet.dart | me/converter_sheet | `Request::Convert`, `Change::Aim` | T | `app/test/session_card_test.dart::"a weight in pounds from the converter goes to the set"` | ✓ |
| SS-52 | (core) Plate breakdown with the 1.6 plates (kg 25 … 1.25, lb 45 … 2.5) and bars (20 kg, 45 lb), exact for every standard load, with the rest reported otherwise; kg ↔ lb conversion round-trips | lib/src/domain/weight_tools.dart | — | `core::plates`, `core::rack`, `core::units` | D | `crates/core/src/plates.rs::greedy_breakdown`; `crates/core/src/plates.rs::light_and_unreachable_loads`; `crates/core/tests/properties.rs::unit_conversion_round_trips` | |
| SS-53 | 2.0+: Share a finished workout as a picture (1080 × 1440) or as text | 2.0+ | summary/share_sheet | — | D | `app/test/summary_share_test.dart::"a workout as a picture of 1080 × 1440, and as text"` | ✓ |
| SS-54 | 2.0+: Warm-ups the program does not have come by themselves; switched off for an exercise from the set sheet or its page, or left out today | 2.0+ | session/set_sheet, me/exercise_screen, widgets/warm_up_switch | `Request::SetWarmUps`, `Change::RemoveSet` | T | `app/test/session_card_test.dart::"warm-ups the program does not have are switched off, or left out today"`; `crates/api/tests/warm_ups.rs` | ✓ |

## 4. Free training

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| FT-01 | Free training screen from the Today quick action and the no-plan card: "Leaves your plan progress unchanged." | screens/free_training_screen.dart | today/free_training | — | T | `app/test/free_training_test.dart::"exercises come with the sets of last time, and the plan stays where it is"` | ✓ |
| FT-02 | "Add from library" picks exercises; a numbered list "3 sets · 12 reps · adjustable while recording"; ✕ removes one | screens/free_training_screen.dart | today/free_training | `Request::Exercises` | T | `app/test/free_training_test.dart::"an exercise is removed and comes back with undo; the list is kept"` | ✓ |
| FT-03 | "Start free training" makes 3 × 12 sets with no weight (1.6: 0 kg), tier T3, 90 s rest, and opens the session in free mode | screens/free_training_screen.dart | today/free_training | `Request::StartWorkout` (no day), `Change::AddEntry`, `Change::AddSet` | T | `crates/api/tests/free.rs::a_free_workout_has_the_sets_that_were_chosen_and_moves_no_program`; `app/test/free_training_test.dart::"exercises come with the sets of last time, and the plan stays where it is"` | ✓ |
| FT-04 | One free draft per account: "Resume free training", or "Discard unfinished free training" with a confirm | screens/free_training_screen.dart | today/free_training | `Home.open`, `Change::Discard` | T | `app/test/free_training_test.dart::"exercises come with the sets of last time, and the plan stays where it is"` | ✓ |
| FT-05 | Finishing saves a free workout and leaves the plan as it is; the confirm says the plan is unchanged | lib/src/application/services/free_session_completion.dart | session/finish_sheet | `Change::Finish` | T | `crates/api/tests/workouts.rs::a_workout_of_the_lifters_own_moves_no_program` | ✓ |

## 5. Plans

### Library

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PL-01 | Library "Training plans" with All / Built-in / Custom filters | screens/plan_library_screen.dart | plans/library | `Request::Programs`; planned: api built-in or custom flag | D | | |
| PL-02 | Plan card: Built-in/Custom eyebrow, "Active" dot, name, description, tags for the first 3 workout names, stats (1.6: workouts, exercises, running; 2.0: days a week, weeks, exercises) | screens/plan_library_screen.dart | plans/library | `ProgramCard`; planned: api day names and exercise count | D | | |
| PL-03 | 2.0+: The active plan comes first as a larger card with its week and "Next: <day>" | 2.0+ | plans/library | `RunView` | D | | |
| PL-04 | Five built-in plans: GZCLP 4-Day 12-Week, Jacked & Tan 2.0, TSA Intermediate Approach 2.0, 12-Week Powerbuilding 4-Day, Shen's Five-Day Split (沈师五分划) | lib/src/data/seeds/*.dart | plans/library | `Request::Programs` | D | `crates/api/tests/programs.rs::there_are_five_programs_with_their_shape` | |
| PL-05 | Plan, day and lift names in English and Chinese | localization/plan_text.dart | plans | `Request::SetLanguage` | D | `crates/api/tests/programs.rs::names_come_in_the_language_of_the_settings`; `crates/api/tests/programs.rs::the_main_lifts_have_a_name_in_each_language` | |
| PL-06 | "+ New plan" opens the plan editor | screens/plan_library_screen.dart | plans/library | `Request::ProgramForm` (no `id`) | T | `crates/api/tests/own_programs.rs::a_program_is_made_changed_in_its_place_and_started`; `app/test/plan_editor_test.dart::"a plan from nothing: a day written as text, saved, ready to start"` | ✓ |

### Detail and start

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PL-07 | Plan detail: eyebrow, name, "Currently active", "Training instructions", stats; Edit (2.0+: and Share) buttons | screens/plan_library_screen.dart | plans/detail | `Request::Setup` (`ProgramCard`) | D | | |
| PL-08 | Weekly structure: day cards (D#, name, exercise names, "N exercises · M min"); a card opens the day detail | screens/plan_library_screen.dart | plans/detail | `RunView.days`; planned: api days of a plan not started | D | | |
| PL-09 | Progression card: number of stages, intensity range %, and a summary in plain words | screens/plan_library_screen.dart | plans/detail | planned: api progression summary | D | | |
| PL-10 | 2.0+: "Your maxes": what the plan needs, with the kind of max (training max, 1RM, 5RM) | 2.0+ | plans/detail | `Setup.maxes` (`MaxKind`) | D | `crates/api/tests/programs.rs::setup_asks_for_exactly_the_lifts_with_a_max_of_their_own` | |
| PL-11 | Start ("Switch plan") makes the plan the active one; asking twice starts one run | screens/plan_library_screen.dart | plans/detail | `Request::StartRun` | D | `crates/api/tests/programs.rs::the_same_run_asked_twice_is_one_run_and_a_new_one_takes_its_place` | |
| PL-12 | Each max the plan needs is entered before it starts (2.0: a sheet per max with the number pad and help for its kind) | screens/plan_library_screen.dart | plans/start | `Request::Setup`, `Request::StartRun` | D | `app/test/flow_test.dart::"a program from its start to what it does with the first day"` | |
| PL-13 | 2.0+: "I don't know" for a max: those sets ask for a weight instead | 2.0+ | plans/start | `Target::Missing` | D | | |
| PL-14 | 5RM plans: "Estimate 5RM from 1RM"; the main lift then starts at 85 % | lib/src/domain/starting_load_estimator.dart | plans/start | `Request::FiveRepMax` | T | `crates/api/tests/run_control.rs::a_five_rep_max_is_worked_out_from_a_single`; `app/test/plan_control_test.dart::"a five-rep max is worked out from a one-rep max"` | ✓ |
| PL-15 | Start-load review for a new plan: suggested loads, a source label, warnings, an editable "Confirmed load", then "Confirm & start" | widgets/plan_start_load_review_dialog.dart | plans/start | `Request::StartReview` (`FirstWeight`), `Request::StartRun` (`weights`) | T | `crates/api/tests/first_weights.rs::what_the_program_says_and_what_it_works_out_are_shown_with_their_source`; `crates/api/tests/first_weights.rs::a_set_with_the_wanted_reps_is_the_best_ground`; `app/test/plan_control_test.dart::"first weights come from the lifter’s own sets, and can be changed"` | ✓ |
| PL-16 | Stop plan | screens/plan_library_screen.dart | plans/detail | `Request::EndRun` | T | `crates/api/tests/programs.rs::an_ended_run_keeps_its_workouts_and_nothing_is_planned_after_it`; `app/test/plan_control_test.dart::"a stopped plan goes on where it was"` | ✓ |
| PL-17 | Resume a stopped plan where it was | screens/plan_library_screen.dart | plans/detail | `ProgramView.stopped`, `Request::ResumeRun` | T | `crates/api/tests/run_control.rs::a_stopped_run_goes_on_where_it_was`; `app/test/plan_control_test.dart::"a stopped plan goes on where it was"` | ✓ |
| PL-18 | Restart: a confirm, then the maxes and the start-load review again | screens/plan_library_screen.dart | plans/detail | `Request::Setup` (the maxes of the last run), `Request::StartReview`, `Request::StartRun` | T | `crates/api/tests/run_control.rs::a_restart_begins_with_the_maxes_the_last_run_ended_with`; `app/test/plan_control_test.dart::"a plan is restarted from week 1 after a question"` | ✓ |
| PL-19 | 2.0+: Delete a custom plan from the plan screen (1.6: only through the AI) | 2.0+ | plans/detail | `Request::DeleteProgram` | T | `crates/api/tests/own_programs.rs::a_deleted_program_leaves_the_list_and_its_workouts_stay`; `app/test/plan_control_test.dart::"a copy is made, renamed and deleted; workouts stay"` | ✓ |

### Day detail

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PL-20 | Day detail: one card per exercise with name, "Ns rest", notes, and set rows "# · reps or AMRAP · weight (%TM, bodyweight, measured 5RM) · RPE · set type" | screens/plan_day_detail_screen.dart | plans/day | `Request::Day` (`PlannedSlot`); planned: rest seconds in `PlannedSlot` | D | | |
| PL-21 | Week chips for periodized plans | screens/plan_day_detail_screen.dart | plans/day | planned: api `Day` for any week | D | | |

### Editor

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PL-22 | Editor header: Share (the draft) and Save; a banner says built-in and active plans save as a copy and custom plans are edited in place; the toast after saving says which ("Template updated." or "Saved as a new template copy.") | screens/plan_editor_screen.dart | plans/editor | `Request::SaveProgram`, `Request::ShareForm` | T | `crates/api/tests/own_programs.rs::a_built_in_program_and_the_current_one_are_saved_as_a_copy`; `app/test/plan_editor_test.dart::"a built-in plan is changed as a copy: a rep typed on the keys, a name"`; `app/test/plan_editor_test.dart::"a plan from nothing: a day written as text, saved, ready to start"` | ✓ |
| PL-23 | Validation banner; tapping an issue goes to it | screens/plan_editor_screen.dart | plans/editor | `Request::CheckProgram` (`ProgramProblem.place`) | T | `crates/api/tests/own_programs.rs::a_program_with_problems_is_not_saved`; `app/test/plan_editor_test.dart::"Save goes to what is wrong and says it"` | ✓ |
| PL-24 | (core) Plan validation refuses what 1.6 refuses | lib/src/domain/template_validation.dart | — | `plan::validate` | T | `crates/plan/tests/validation_parity.rs::validation_matches_dart` | ✓ |
| PL-25 | Plan settings: name, description, schedule mode Linear or Periodized; Periodized: day and week slot chips with one day editor; Linear: all days and "Add workout" | lib/src/application/template_editor_provider.dart | plans/editor | `ProgramForm` (`blocks`, `weeks`, `days`) | T | `crates/api/tests/own_programs.rs::a_program_is_made_changed_in_its_place_and_started`; `app/test/plan_editor_test.dart::"a built-in plan is changed as a copy: a rep typed on the keys, a name"`; `app/test/plan_editor_test.dart::"one week is changed alone, and a week is added"` | ✓ |
| PL-26 | Day editor: name, day label, minutes; move up or down, duplicate, delete | screens/plan_editor_screen.dart | plans/editor | `DayForm` | T | `app/test/plan_editor_test.dart::"a day is copied, renamed and deleted"` | ✓ |
| PL-27 | Exercise editor: move, duplicate, delete, "Add exercise"; name, rest seconds, start weight, load unit (kg, lbs, bodyweight, cable stack, %1RM), equipment (general, barbell, dumbbell, machine, cable, bodyweight); advanced: movement ID, tier T1/T2/T3, the training max it maps to (none, squat, bench, deadlift, OHP) | screens/plan_editor_screen.dart | plans/editor | `SlotForm`, `LiftForm`, `TrackForm` | T | `app/test/plan_editor_test.dart::"an exercise is picked, copied, deleted, and back with undo"` | ✓ |
| PL-28 | Stages (name; move, duplicate, delete; "Add stage") with sets: role (warm-up, working), type (straight, top, back-off, AMRAP, warm-up), reps, intensity, target RPE; move, duplicate, delete; "Add set" | screens/plan_editor_screen.dart | plans/editor | `StageForm`, `GroupForm` | T | `app/test/plan_editor_test.dart::"a built-in plan is changed as a copy: a rep typed on the keys, a name"`; `app/test/plan_editor_test.dart::"a plan from nothing: a day written as text, saved, ready to start"` | ✓ |
| PL-29 | Progression rules on success and on failure: Stay, Add weight, Multiply, Jump to stage, with an amount, a multiplier or a stage; a rule can be deleted | screens/plan_editor_screen.dart | plans/editor | `RuleForm` | T | `crates/api/tests/editor.rs::every_pattern_can_be_chosen_and_is_read_back`; `app/test/plan_editor_test.dart::"how a weight moves is chosen from patterns, and changed rule by rule"` | ✓ |
| PL-30 | 2.0+: A day's sets can also be typed as text ("wu 1x5 50%, 1x1 @8, 4x3 -10%") | 2.0+ | plans/editor | `Request::{SetsText, ReadSets, DayText, ReadDay}` | T | `crates/api/tests/program_text.rs::sets_are_typed_and_read`; `crates/api/tests/program_text.rs::a_day_is_typed_and_what_the_text_does_not_say_stays`; `app/test/plan_editor_test.dart::"a plan from nothing: a day written as text, saved, ready to start"` | ✓ |

### Share and import

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PL-31 | Share: "Share training plan" with the plan name; a dotted QR code on white up to 2953 bytes, otherwise "Plan too large for QR"; "Copy plan data", with a dialog of selectable text when copying fails | screens/share_screen.dart | plans/share | `Request::ShareProgram` (`text`, `qr`, `fits_qr`) | T | `crates/api/tests/own_programs.rs::a_large_program_has_a_code_that_does_not_fit_in_a_picture`; `app/test/plan_control_test.dart::"a plan is shared as a code, and the code becomes a plan again"`; `app/test/plan_control_test.dart::"a built-in plan is a QR code, and is opened, not copied"`; `crates/api/tests/qr.rs::a_camera_reads_the_text_back` | ✓ |
| PL-32 | "Paste plan": paste a code, Preview, "Import copy"; the filter then shows Custom | screens/share_screen.dart (PastePlanDialog) | plans/import | `Request::ReadCode`, `Request::ImportCode` | T | `crates/api/tests/own_programs.rs::a_program_of_the_lifter_is_shared_with_what_others_do_not_have`; `app/test/plan_control_test.dart::"a plan is shared as a code, and the code becomes a plan again"`; `app/test/plan_control_test.dart::"what is no plan code says why"` | ✓ |
| PL-33 | "Scan plan QR" imports at once; an invalid code says so and the scanner retries after 2 s | screens/share_screen.dart (QRScannerScreen) | plans/import | `Request::ImportCode` | T | `crates/api/tests/own_programs.rs::a_text_that_is_no_program_is_not_imported` | |
| PL-34 | Share codes stay 1.6 codes (`fittin-plan:` + gzip + base64url, with the size limits); a 1.6 code imports into 2.0 | lib/src/application/services/export_service.dart | plans/import | `Request::ShareProgram`, `Request::ImportCode` | T | `crates/api/tests/own_programs.rs::a_plan_of_1x_can_be_changed_shared_and_deleted`; `crates/api/tests/own_programs.rs::what_a_1x_plan_had_and_2_0_has_not_is_told_once`; `crates/plan/tests/share.rs::a_code_that_the_dart_app_made_is_read`; `crates/plan/tests/share.rs::the_limits_are_those_of_1x`; `crates/plan/tests/share.rs::a_program_of_2_0_comes_back_whole` | ✓ |

## 6. History and records

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| HI-01 | 2.0+: History ("Training log") from Today and the PR tab, by month, with sessions and tonnage per month (1.6 had no list; records were reached through the calendar) | 2.0+ | history/list | `Request::History` | D | `app/test/today_test.dart::"history groups workouts by month with their totals"` | ✓ |
| HI-02 | 2.0+: A workout row: date block, name, the two best sets, duration and volume | 2.0+ | history/list | `WorkoutCard.lines` | D | `crates/api/tests/history.rs::a_card_says_how_many_work_sets_were_done_and_the_best_one` | ✓ |
| HI-03 | 2.0+: Pages load while scrolling, newest first, with skeleton rows; empty state "Your finished workouts appear here" | 2.0+ | history/list | `Request::History` (`before`, `limit`) | D | `crates/api/tests/history.rs::history_is_newest_first_in_pages` | ✓ |
| HI-04 | 2.0+: Discarded workouts with the days left and Restore | 2.0+ | history/discarded | `Request::Discarded`, `Change::Restore` | D | `crates/api/tests/history.rs::a_workout_put_away_leaves_the_history_and_the_program_and_comes_back` | ✓ |
| HI-05 | Record detail: the date, then one card per workout of that day with its name and "day label · HH:mm" | screens/workout_record_detail_screen.dart | history/record | `Request::Workout` | D | `app/test/progress_test.dart::"a record has its day, its sets with RPE and e1RM, its marks, and goes on"` | ✓ |
| HI-06 | Set rows: warm-up mark, status, reps done/target, target RPE, RPE, weight in the display unit; a summary of completed sets and volume | screens/workout_record_detail_screen.dart | history/record | `SetView` | D | `app/test/progress_test.dart::"a record has its day, its sets with RPE and e1RM, its marks, and goes on"` | ✓ |
| HI-07 | Fix: sets read as "reps × weight @ RPE" with e1RM and PR marks (1.6: "Completed sets 8/8 … 70.0 kg") | screens/workout_record_detail_screen.dart | history/record | `DoneSet`; planned: analytics e1RM and PRs | D | `app/test/progress_test.dart::"a record has its day, its sets with RPE and e1RM, its marks, and goes on"` | ✓ |
| HI-08 | Fix: bodyweight sets show "BW" or "自重", never "0.0 kg" | screens/workout_record_detail_screen.dart | history/record | `DoneSet.weight` is none | D | `app/test/progress_test.dart::"a record has its day, its sets with RPE and e1RM, its marks, and goes on"` | ✓ |
| HI-09 | Edit a past workout (when it has working sets) in its own editing session, apart from the live one | screens/workout_record_detail_screen.dart, lib/src/domain/workout_session_editing.dart | history/correct | `Request::Preview`, `Request::Command` | T | `app/test/correct_test.dart::"applying a correction changes what the program does next"` | ✓ |
| HI-10 | History edit: a date/time picker; Save without a dialog; a new weight does not change the later sets | screens/active_session_screen.dart | history/correct | `Change::StartedAt` (a finished workout keeps its length) | T | `app/test/past_test.dart::"a workout is moved to another day and keeps its length"`; `crates/session/tests/changes.rs::a_finished_workout_that_is_moved_keeps_its_length` | ✓ |
| HI-11 | Editing says whether the program changes (1.6: "updated" or "updated, no progression rewrite"; 2.0: "This would change…" with Apply or Keep current loads) | screens/workout_record_detail_screen.dart | history/correct | `Request::Preview`, `Request::CommandKeeping` | T | `app/test/correct_test.dart::"a correction shows what it would change, and can keep the loads"`; `crates/api/tests/corrections.rs::a_correction_keeping_the_loads_changes_only_the_workout` | ✓ |
| HI-12 | "Delete only": the workout goes and the plan stays where it is | screens/workout_record_detail_screen.dart | history/record | `Change::Discard` sent with `Request::CommandKeeping` | T | `app/test/past_test.dart::"deleted only, the program stays where it is"`; `crates/api/tests/corrections.rs::a_workout_taken_out_of_the_past_moves_the_place_unless_it_is_kept` | ✓ |
| HI-13 | "Delete and release" (not for free workouts): the day becomes available again | screens/workout_record_detail_screen.dart | history/record | `Request::PreviewRelease`, `Request::ReleaseWorkout` | T | `app/test/past_test.dart::"deleted and trained again, the day is open again"`; `crates/api/tests/released.rs::a_day_of_this_week_is_open_again`; `crates/api/tests/released.rs::the_last_workout_of_a_week_takes_the_run_back_to_that_week` | ✓ |
| HI-14 | Released older days wait in a recovery queue, offered in "Choose today's workout" | lib/src/domain/microcycle_schedule.dart | today/choose_sheet | `RunView.released`, `Request::StartReleased`, `Request::SkipReleased` | T | `crates/api/tests/released.rs::an_older_day_waits_on_its_own_and_the_run_stays_where_it_is` | ✓ |
| HI-15 | 2.0+: A set left out can be logged later; the workout stays finished | 2.0+ | history/correct | `Change::Record` | T | `app/test/correct_test.dart::"a set left out can be logged as done, and the workout stays finished"` | ✓ |
| HI-16 | 2.0+: An unfinished workout can be continued from its record | 2.0+ | history/record | `Request::Workout` | D | `app/test/progress_test.dart::"a record has its day, its sets with RPE and e1RM, its marks, and goes on"` | ✓ |

## 7. PR and analytics

### PR dashboard and deep dive

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PR-01 | PR dashboard: an e1RM / Actual PR switch; an empty state without Big-3 data | screens/pr_dashboard_screen.dart | progress/pr | `Request::Progress` | P | `app/test/progress_test.dart::"the tab shows the three lifts, their total and the line of the chosen one"`; `app/test/progress_test.dart::"without a workout the tab says what it will show"` | ✓ |
| PR-02 | Strength cards for Squat, Bench and Deadlift with kg and the change; a card selects its lift's chart | screens/pr_dashboard_screen.dart | progress/pr | `Request::Progress` (`lifts`, `estimated_total`, `lifted_total`) | P | `app/test/progress_test.dart::"the tab shows the three lifts, their total and the line of the chosen one"`; `crates/api/tests/progress.rs::the_total_adds_up_the_three_lifts_as_they_are_shown` | ✓ |
| PR-03 | Strength progression: a swipeable interactive line chart per lift with page dots; tap a point for its detail; "Details" opens the deep dive | screens/pr_dashboard_screen.dart, widgets/charts/interactive_line_chart.dart | progress/pr | `LiftProgress` points | P | `app/test/progress_test.dart::"the tab shows the three lifts, their total and the line of the chosen one"`; `app/test/charts_test.dart::"a tap chooses the nearest point, and its card opens what it is from"` | ✓ |
| PR-04 | Recent milestones with "View all" | screens/pr_dashboard_screen.dart | progress/pr | `Progress.milestones` | P | `app/test/progress_test.dart::"milestones are filtered, and are new only until they were seen"` | ✓ |
| PR-05 | Milestone history: filter by lift, range (all, 30, 90, 365 days) and type (all, estimated, actual); a tile opens the deep dive | screens/pr_dashboard_screen.dart (MilestoneHistoryScreen) | progress/milestones | `Request::MilestoneFeed` | P | `app/test/progress_test.dart::"milestones are filtered, and are new only until they were seen"`; `crates/analytics/tests/analytics.rs::a_new_record_beats_every_earlier_set_with_as_many_reps` | ✓ |
| PR-06 | 2.0+: "Training log" opens History; every number opens the sets it comes from | 2.0+ | progress | `Request::WorkSets`, `Estimate` with its set | P | `app/test/progress_test.dart::"an estimate says how it was made and opens its set"`; `app/test/progress_test.dart::"the volume of a week is made of exercises, and those of sets"` | ✓ |
| PR-07 | Exercise deep dive: name, big e1RM, quick stats (e1RM, 30-day change, sessions) | screens/exercise_deep_dive_screen.dart | progress/deep_dive | `Request::ExerciseProgress` | P | `app/test/progress_test.dart::"one lift has its records by reps, its workouts, and the formula"`; `crates/api/tests/progress.rs::a_lift_says_what_it_is_now_against_the_month_before_and_from_which_sets` | ✓ |
| PR-08 | Deep dive: "Strength trends overlay" (1RM, 3RM and 5RM over the last 10 points) and session history (date, weight × reps, e1RM) | screens/exercise_deep_dive_screen.dart | progress/deep_dive | `ExerciseProgress` (`rep_maxes`, `history`) | P | `app/test/progress_test.dart::"one lift has its records by reps, its workouts, and the formula"`; `crates/api/tests/progress.rs::the_page_of_an_exercise_has_its_records_its_formulas_and_its_workouts` | ✓ |

### Advanced analytics

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PR-09 | Advanced analytics: All / Strength / Cardio; strength sessions with tonnage in tonnes; cardio sessions with minutes and km; "Exercise strength trends" opens Progress analytics | screens/advanced_analytics_screen.dart | progress/analytics | `Request::Volume`, `Request::TrainingDays`; cardio totals: `body` crate | P | `app/test/progress_test.dart::"the volume of a week is made of exercises, and those of sets"`; `crates/api/tests/progress.rs::the_volume_of_a_week_goes_from_monday_to_sunday_where_the_lifter_is` | |
| PR-10 | Training consistency by Week (the last 8 weeks) and by Plan (W1… from the plan start); legend (strength square, cardio circle), weekday header, blended day cells | screens/advanced_analytics_screen.dart | progress/consistency | `Request::TrainingDays` | P | `app/test/progress_test.dart::"the calendar shows the workouts of a day and of a week"`; `crates/api/tests/progress.rs::the_calendar_has_the_days_the_weeks_and_the_weeks_since_the_program_began` | ✓ |
| PR-11 | Training consistency by Month: a calendar with previous, next and Today | screens/advanced_analytics_screen.dart, lib/src/domain/calendar_month.dart | progress/consistency | `Request::TrainingDays` | P | `app/test/progress_test.dart::"the calendar shows the workouts of a day and of a week"` | ✓ |
| PR-12 | Training day detail: the STRENGTH card ("N strength sessions") opens the record detail; CARDIO cards show name, minutes and km | screens/advanced_analytics_screen.dart (_TrainingDayDetailScreen) | progress/day | `Request::WorkoutsBetween`; cardio records: `body` crate | P | `app/test/progress_test.dart::"the calendar shows the workouts of a day and of a week"` | |
| PR-13 | Muscle load bars for the top 5 muscles | screens/advanced_analytics_screen.dart | progress/analytics | `Request::MuscleLoad` | P | `app/test/progress_test.dart::"a muscle opens the exercises that trained it, and those their sets"`; `crates/analytics/tests/analytics.rs::a_hard_set_counts_in_full_for_the_main_muscles_and_half_for_the_others` | ✓ |
| PR-14 | Anatomy load map: front, back and side views; tap a title to enlarge it, "All three views" to go back; tap a muscle for its contribution; a total-sets pill and an intensity legend | widgets/anatomy_load_map.dart | progress/anatomy | `Request::MuscleLoad` | P | `app/test/progress_test.dart::"a muscle opens the exercises that trained it, and those their sets"`; `crates/api/tests/progress.rs::the_muscles_of_the_last_days_say_which_exercises_trained_them` | ✓ |

### Progress analytics

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| PR-15 | 1RM formula choice (Epley, Brzycki, Landers, Lombardi, Mayhew, O'Conner, Wathan), saved and used for every e1RM | screens/progress_analytics_screen.dart | progress/exercises | `Request::SetFormula` | P | `app/test/progress_test.dart::"one lift has its records by reps, its workouts, and the formula"` | ✓ |
| PR-16 | (core) The seven formulas give the 1.6 values | lib/src/domain/one_rep_max.dart | — | `core::e1rm` | P | `crates/core/src/e1rm.rs::known_values` | ✓ |
| PR-17 | Overview: workouts done, training days, recent volume, highlight lift | screens/progress_analytics_screen.dart | progress/exercises | `Progress.overview` | P | `app/test/progress_test.dart::"all lifts have a page with the last 30 days"`; `crates/api/tests/progress.rs::the_overview_counts_the_last_30_days_and_this_week` | ✓ |
| PR-18 | Exercise cards: a "Stagnating" pill, e1RM, actual 1RM, recent change, sessions | screens/progress_analytics_screen.dart, lib/src/domain/exercise_performance_profile.dart | progress/exercises | `LiftProgress.stuck` | P | `app/test/progress_test.dart::"a stuck lift says why, and an exercise opens its page"`; `crates/analytics/tests/analytics.rs::an_exercise_is_stuck_after_four_workouts_in_three_weeks_without_a_new_best` | ✓ |
| PR-19 | Exercise sheet: best e1RM, best actual, best set; estimated trend (last 6) and actual trend; PR pills | screens/progress_analytics_screen.dart | progress/exercises | `Request::ExerciseProgress` | P | `app/test/progress_test.dart::"one lift has its records by reps, its workouts, and the formula"` | ✓ |

## 8. Body

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| BD-01 | Weight hero: the latest weight in large type with a kg/lb toggle, and the change since the last check-in | screens/body_metrics_screen.dart | body | `Request::Body`, `Request::SetBodyUnit` | B | `crates/api/tests/body.rs::a_week_of_weigh_ins_shows_where_the_weight_goes`; `app/test/body_test.dart::kg and lb change the body page and not the gym`; `app/test/body_test.dart::the first weigh-in is one number` | ✓ |
| BD-02 | Interactive weight chart | screens/body_metrics_screen.dart | body/chart | `Request::Body`, body::week | B | `crates/api/tests/body.rs::the_chart_can_show_the_last_days_only`; `app/test/body_test.dart::the chart follows the range, and body fat has its own`; `app/test/trend_chart_test.dart::a finger reads off the nearest day, also at the edges` | ✓ |
| BD-03 | Empty states: "Record first check-in", "Add first measurement", "Add complete measurement" | screens/body_metrics_screen.dart | body | `Request::Body` | B | `crates/api/tests/body.rs::the_page_is_empty_before_the_first_weigh_in`; `app/test/body_test.dart::the first weigh-in is one number` | ✓ |
| BD-04 | Current snapshot: body fat %, waist in cm (latest value, change, date), number of check-ins | screens/body_metrics_screen.dart | body | `Request::Body` | B | `crates/api/tests/body.rs::everything_is_shown_in_one_unit_and_kept_as_it_was_entered`; `app/test/body_test.dart::the chart follows the range, and body fat has its own` | ✓ |
| BD-05 | Progress photos: add from the gallery or the camera (quality 88, max width 1600) | screens/body_metrics_screen.dart | body/photos | `Request::SavePhoto` | B | `crates/api/tests/body.rs::a_photo_says_what_the_lifter_weighed_then`; `app/test/body_test.dart::photos are taken, compared, chosen and deleted` | ✓ |
| BD-06 | Progress photos: "No photos", "1 photo" or "Recent comparison" with the two latest side by side and date chips | screens/body_metrics_screen.dart | body/photos | `Request::Photos` | B | `crates/api/tests/body.rs::a_photo_says_what_the_lifter_weighed_then`; `app/test/body_test.dart::photos are taken, compared, chosen and deleted` | ✓ |
| BD-07 | Delete a photo with a confirm; the deletion syncs | screens/body_metrics_screen.dart | body/photos | `Request::DeletePhoto` (a tombstone, for the sync step) | B | `app/test/body_test.dart::photos are taken, compared, chosen and deleted` | ✓ |
| BD-08 | Check-in prompt and the add-measurement dialog: weight in kg, body fat %, waist in cm, an optional note, with validation | screens/body_metrics_screen.dart | body/add | `Request::SaveMeasurement`, body::check | B | `crates/api/tests/body.rs::what_cannot_be_is_not_saved`; `app/test/body_test.dart::a normal morning is two taps`; `app/test/body_test.dart::a weight nobody has is refused in the sheet` | ✓ |
| BD-09 | Measurement log: date, weight / body fat / waist pills, note; delete with a confirm that says it syncs to other devices | screens/body_metrics_screen.dart | body/log | `Request::DeleteMeasurement` (undo in place of a confirm; a tombstone, for the sync step) | B | `crates/api/tests/body.rs::a_measurement_is_corrected_deleted_and_brought_back`; `app/test/body_test.dart::a measurement is corrected, deleted, and the delete undone` | ✓ |
| BD-10 | Fix: body cards keep phone width on a tablet (1.6 cards grew to half the screen) | screens/body_metrics_screen.dart | body | — | B | `app/test/body_test.dart::cards keep the width of a phone on a tablet` | ✓ |

## 9. Cardio

### Hub, records and import

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| CA-01 | "Record cardio" hub from Today and the no-plan card, with an Import button; without location tracking the manual editor opens instead | screens/cardio_screen.dart | cardio/hub | `Request::Cardio` | C | `app/test/cardio_test.dart::a run is recorded, looked at and saved`; `app/test/cardio_test.dart::a file is looked at, imported once, and its route given away` | ✓ |
| CA-02 | Cards for unfinished or unsaved sessions ("tap to continue", "Unsaved activity · review") | screens/cardio_screen.dart, lib/src/data/cardio_recording_store.dart | cardio/hub | `Request::Cardio` | C | `crates/api/tests/recording.rs::one_activity_goes_on_at_a_time`; `app/test/cardio_test.dart::a clock goes on while another page is open, and one goes on at a time` | ✓ |
| CA-03 | Activity grid (2 or 4 columns): 26 built-in activities (5 with GPS, 21 timer-only) and custom ones | screens/cardio_screen.dart, lib/src/domain/models/cardio.dart | cardio/hub | `Request::CardioActivities`, cardio::activity | C | `crates/cardio/src/activity.rs::there_are_26_and_five_have_a_route`; `app/test/cardio_test.dart::an activity of one's own is made, used and deleted` | ✓ |
| CA-04 | Recent records (the last 20): name and "min · km · pace/km"; a tap opens the review; delete with a confirm | screens/cardio_screen.dart | cardio/hub | `Request::Cardio`, `Request::CardioRecords` | C | `crates/api/tests/cardio.rs::the_first_page_has_what_was_done_lately_and_this_week`; `crates/api/tests/cardio.rs::records_come_in_pages`; `app/test/cardio_test.dart::a record is typed in: what is missing comes first` | ✓ |
| CA-05 | Manual editor: start time and the required and optional metrics with validation (duration, distance, speed, pace, incline, average and max heart rate, cadence, elevation, kcal, steps, stroke rate, pool length, resistance, power) | screens/cardio_screen.dart (CardioRecordEditorScreen) | cardio/editor | `Request::SaveCardioRecord`, cardio::record | C | `crates/api/tests/cardio.rs::a_record_needs_what_its_activity_asks_for`; `app/test/cardio_test.dart::a record is typed in: what is missing comes first` | ✓ |
| CA-06 | Editor: elapsed time including pauses, a note (500 characters), "Save cardio record"; the same editor edits a saved record | screens/cardio_screen.dart (CardioRecordEditorScreen) | cardio/editor | `Request::SaveCardioRecord` | C | `crates/api/tests/cardio.rs::a_record_is_corrected_deleted_and_brought_back`; `app/test/cardio_test.dart::a record is typed in: what is missing comes first` | ✓ |
| CA-07 | Import GPX, TCX, FIT and CSV, parsed on the device, up to 20 MB | screens/cardio_screen.dart (CardioImportPanel), lib/src/application/cardio_import_service.dart | cardio/import | `Request::ImportFile`, cardio::import | C | `crates/api/tests/imports.rs::a_file_is_looked_at_and_only_then_saved`; `crates/api/tests/imports.rs::a_file_comes_in_parts`; `crates/api/tests/imports.rs::a_file_that_cannot_be_read_says_why`; `app/test/cardio_test.dart::a file is looked at, imported once, and its route given away` | ✓ |
| CA-08 | CSV column mapping; a preview of new records, duplicates and minutes; "Import N records" | screens/cardio_screen.dart (CardioImportPanel) | cardio/import | `Request::ImportColumns`, `Request::ImportRecords` | C | `crates/api/tests/imports.rs::the_lifter_says_what_the_columns_are`; `crates/api/tests/imports.rs::the_same_activity_from_somewhere_else_is_noticed`; `app/test/cardio_test.dart::a table without known headings asks for its columns` | ✓ |

### Recording

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| CA-09 | Ready state: "Location ready" or "Acquiring…", a privacy note, Check location → Start activity, Cancel location check, "Review unfinished activity", "Log manually", background-recording info; on the web, a warning that recording works only in the foreground | screens/cardio_recording_screen.dart | cardio/record | — | C | `app/test/cardio_test.dart::a run is recorded, looked at and saved`; `app/test/cardio_test.dart::what Android may do to a recording is said, and leads to its settings`; `app/test/cardio_test.dart::a browser says that it records only while it is open` | ✓ |
| CA-10 | Recording: status (Recording, Paused, Interrupted, Activity review), a big moving-time clock, distance in km, average pace (speed for cycling), current pace or speed, location accuracy | screens/cardio_recording_screen.dart | cardio/record | `Request::Record`, cardio::recorder | C | `crates/api/tests/recording.rs::a_run_is_recorded_reviewed_and_saved`; `app/test/cardio_test.dart::a run is recorded, looked at and saved`; `app/test/cardio_test.dart::lost positions interrupt a run and are said` | ✓ |
| CA-11 | Pause and Resume, and an Auto-pause switch | screens/cardio_recording_screen.dart, lib/src/application/cardio_recording_provider.dart | cardio/record | `Request::Record`, cardio::recorder | C | `crates/cardio/src/recorder.rs::auto_pause_stops_the_clock_on_one_spot`; `app/test/cardio_test.dart::what Android may do to a recording is said, and leads to its settings` | ✓ |
| CA-12 | Laps: a Lap button and automatic splits in "Time and splits", with the elapsed time; a live route preview | screens/cardio_recording_screen.dart, widgets/cardio_split_list.dart | cardio/record | `Request::Record`, `Request::Route` | C | `crates/api/tests/recording.rs::a_run_is_recorded_reviewed_and_saved`; `app/test/cardio_test.dart::a run is recorded, looked at and saved` | ✓ |
| CA-13 | Screen lock: unlock with a long press ("Hold this button to unlock"); back is blocked while locked | screens/cardio_recording_screen.dart | cardio/record | — | C | `app/test/cardio_test.dart::a locked screen opens only when its button is held` | |
| CA-14 | "Finish activity" (confirm "Finish & review"), then "Save activity"; missing required metrics open the editor | screens/cardio_recording_screen.dart | cardio/record | `Request::Record`, `Request::SaveRecording` | C | `crates/api/tests/recording.rs::a_run_without_a_distance_asks_for_it`; `app/test/cardio_test.dart::a recording without a distance asks for it before it is saved` | ✓ |
| CA-15 | Background status: notifications, battery optimisation, power saving, "Open system settings" | lib/src/data/cardio_background_support.dart | cardio/record | — | C | `app/test/cardio_test.dart::what Android may do to a recording is said, and leads to its settings` | ✓ |
| CA-16 | Timer-only recording for indoor activities | screens/cardio_recording_screen.dart | cardio/record | `Request::StartRecording` | C | `crates/api/tests/recording.rs::a_ride_by_the_clock_goes_on_while_the_app_is_closed`; `app/test/cardio_test.dart::a clock goes on while another page is open, and one goes on at a time` | ✓ |

### Review, routes and map

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| CA-17 | Route review: edit-summary button, full date, metrics (duration, distance, pace or speed, elapsed time, heart rate, cadence, ascent, power) and a source label (manual, device GPS, timer, local, GPX/FIT/TCX/CSV import) | screens/cardio_route_review_screen.dart | cardio/review | `Request::CardioRecord` | C | `crates/api/tests/cardio.rs::every_sport_says_how_fast_in_its_own_way`; `app/test/cardio_test.dart::a record is typed in: what is missing comes first` | ✓ |
| CA-18 | Offline route drawing (gaps in the track are not joined) and laps | widgets/cardio_route_preview.dart, widgets/cardio_split_list.dart | cardio/review | `Request::Route`, cardio::drawing | C | `crates/cardio/src/drawing.rs::a_gap_stays_open_and_a_single_spot_is_a_spot`; `app/test/cardio_test.dart::a file is looked at, imported once, and its route given away` | ✓ |
| CA-19 | "Export route GPX": a confirm, then the system share sheet | lib/src/application/cardio_route_export.dart, lib/src/data/private_file_export.dart | cardio/review | `Request::ExportRoute` | C | `crates/api/tests/recording.rs::the_route_can_be_exported_drawn_on_a_map_and_deleted`; `app/test/cardio_test.dart::a file is looked at, imported once, and its route given away` | ✓ |
| CA-20 | "Delete local route and laps"; a list of local routes (from Data & privacy) | screens/cardio_route_review_screen.dart (LocalCardioRoutesScreen) | cardio/routes | `Request::Routes`, `Request::DeleteRoute` | C | `crates/api/tests/recording.rs::the_route_can_be_exported_drawn_on_a_map_and_deleted`; `app/test/cardio_test.dart::a file is looked at, imported once, and its route given away` | ✓ |
| CA-21 | Private cloud routes: upload, download and delete one route; a list that needs sign-in, can delete incomplete uploads and has "Load more" | lib/src/application/cardio_route_sync.dart, screens/cardio_route_review_screen.dart (CloudCardioRoutesScreen) | cardio/routes | list and delete: the server of 1.x; upload and download are missing | S | `app/test/account_test.dart::"they are listed page by page and deleted one by one"` | |
| CA-22 | Online AMap (高德) map only after an opt-in consent (only the centre point is sent); zoom, "Fit route", "Close map" | widgets/cardio_online_map_panel.dart, lib/src/data/cardio_online_map.dart | cardio/review | `Request::RouteMap`, cardio::map | C | `crates/api/tests/recording.rs::the_route_can_be_exported_drawn_on_a_map_and_deleted`; `app/test/cardio_test.dart::a file is looked at, imported once, and its route given away`; `app/test/map_pictures_test.dart::one point and the zoom are sent, nothing else` | ✓ |

### Activity library

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| CA-23 | Activity library (Me → Training & libraries): rows "N required · M optional"; Copy as custom; Edit and Delete for custom activities; "New activity" | screens/cardio_activity_library_screen.dart | cardio/library | `Request::CardioActivities`, `Request::DeleteCardioActivity` | C | `crates/api/tests/cardio.rs::an_activity_of_the_lifters_own_is_used_like_any_other`; `app/test/cardio_test.dart::an activity of one's own is made, used and deleted` | ✓ |
| CA-24 | Activity editor: Chinese and English names, an icon (run, incline, bike, row, stairs, swim, elliptical, generic), metrics marked Required or Optional | screens/cardio_activity_library_screen.dart | cardio/library | `Request::SaveCardioActivity` | C | `crates/api/tests/cardio.rs::an_activity_needs_a_name_and_an_id_of_the_lifter`; `app/test/cardio_test.dart::an activity of one's own is made, used and deleted` | ✓ |

## 10. AI agent

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| AI-01 | Header: icon, title, a status dot with the model name or "not configured"; when not configured, an empty state with Configure and a privacy note | screens/agent_screen.dart | agent/chat | planned: agent provider settings | A | `app/test/agent_test.dart::"without a model the tab says what it is for and what is sent where"` | ✓ |
| AI-02 | Settings for an OpenAI-compatible model: base URL, model ID, API key (show/hide, "stored" hint), context window 8192–262144 (default 32768), and a note on where the key is kept (web or device) | screens/agent_settings_screen.dart | agent/settings | planned: agent provider settings | A | `app/test/agent_test.dart::"a model is connected, tested and used; the key stays out of the data"`; `crates/agent/tests/provider.rs::everything_that_is_wrong_is_said_at_once` | ✓ |
| AI-03 | Test connection (tools verified or chat only, with the capabilities seen), Save, Clear configuration; cost and privacy sections | screens/agent_settings_screen.dart | agent/settings | planned: agent provider settings | A | `app/test/agent_test.dart::"a model is connected, tested and used; the key stays out of the data"`; `crates/api/tests/agent.rs::a_test_says_what_the_connection_can_do`; `crates/api/tests/agent.rs::a_service_is_connected_changed_and_taken_away` | ✓ |
| AI-04 | Suggested prompts: strength trend over 8 weeks, uneven muscle volume, add a deload week | screens/agent_screen.dart | agent/chat | — | A | `app/test/agent_test.dart::"an empty conversation begins with questions about the own plan"` | ✓ |
| AI-05 | Answers stream in as markdown; the text is selectable and links work | widgets/agent_streaming_markdown.dart, widgets/agent_markdown.dart | agent/chat | planned: agent run | A | `app/test/agent_test.dart::"a question is answered from the log, with a chart the app draws"`; `crates/agent/tests/markdown.rs::an_answer_becomes_blocks`; `crates/agent/tests/stream.rs::an_answer_is_the_same_in_whatever_pieces_it_arrives` | ✓ |
| AI-06 | Tool activity cards, a phase indicator (connecting, compacting context, continuing, tool working, streaming) and a run timeline with tokens | screens/agent_screen.dart, widgets/agent_run_timeline.dart | agent/chat | planned: agent run | A | `app/test/agent_test.dart::"a question is answered from the log, with a chart the app draws"`; `crates/api/tests/agent.rs::the_last_answer_says_what_the_question_took` | ✓ |
| AI-07 | Long conversations compact their context and go on | lib/src/application/agent_context_compaction.dart | agent/chat | planned: agent context | A | `crates/api/tests/agent.rs::a_long_conversation_is_shortened_for_the_model_only` | ✓ |
| AI-08 | Read tools: plans, the active plan, workout history, training analysis, body metrics, exercises, theme palettes | lib/src/application/agent_tools.dart | — | planned: agent tools that send the app's own requests (`Request::Programs`, `Request::History`, …) | A | `crates/api/tests/agent_tools.rs::the_program_that_is_run_is_read_with_its_weights`; `crates/api/tests/agent_tools.rs::the_history_is_read_newest_first_and_in_pages`; `crates/api/tests/agent_tools.rs::the_hard_sets_of_each_muscle_are_read`; `crates/api/tests/agent_own.rs::a_measurement_is_added_corrected_and_deleted_and_comes_back` | ✓ |
| AI-09 | Proposals to create, revise or delete plans and workout logs | lib/src/application/agent_plan_tools.dart, lib/src/application/agent_workout_input.dart | agent/proposal | planned: agent proposals | A | `crates/api/tests/agent_programs.rs::a_new_program_is_made_from_text`; `crates/api/tests/agent_programs.rs::the_program_that_is_run_is_changed_as_a_copy`; `crates/api/tests/agent_programs.rs::an_own_program_is_deleted_and_brought_back`; `crates/api/tests/agent_tools.rs::a_workout_that_was_not_logged_is_added`; `crates/api/tests/agent_tools.rs::a_set_that_was_logged_wrong_is_corrected_with_what_follows`; `crates/api/tests/agent_tools.rs::a_workout_is_deleted_and_brought_back` | ✓ |
| AI-10 | Proposals to create, revise or delete body metrics, custom exercises and custom palettes | lib/src/application/agent_tools.dart | agent/proposal | planned: agent proposals | A | `crates/api/tests/agent_own.rs::a_measurement_is_added_corrected_and_deleted_and_comes_back`; `crates/api/tests/agent_own.rs::an_own_exercise_is_changed_and_deleted_and_comes_back`; `crates/api/tests/agent_own.rs::a_palette_is_put_on_when_it_is_confirmed_and_off_when_it_is_undone` | ✓ |
| AI-11 | Proposal card: "Change preview", title, summary, data version, before/after rows or "Review all N changes", and a warning when the progression changes | lib/src/application/agent_mutation_diff.dart | agent/proposal | planned: agent proposals through `Request::Preview` | A | `app/test/agent_test.dart::"a proposal changes nothing until it is confirmed, and can be undone"`; `crates/api/tests/agent_tools.rs::a_max_moves_what_rests_on_it` | ✓ |
| AI-12 | Nothing changes without Confirm; Reject drops the proposal | lib/src/application/agent_mutation_coordinator.dart | agent/proposal | planned: agent proposals | A | `app/test/agent_test.dart::"a proposal that is not wanted leaves everything and asks nothing"`; `crates/api/tests/agent_tools.rs::a_working_weight_changes_only_when_the_lifter_confirms`; `crates/api/tests/agent_tools.rs::a_change_the_lifter_did_not_see_is_not_made` | ✓ |
| AI-13 | Action history with Undo, and a "View all actions" sheet | screens/agent_screen.dart | agent/actions | planned: agent undo | A | `app/test/agent_test.dart::"a proposal changes nothing until it is confirmed, and can be undone"`; `crates/api/tests/agent_tools.rs::a_change_can_be_undone_after_its_conversation_is_deleted` | ✓ |
| AI-14 | Conversation history (dates, delete, "Load older history"), New conversation, "Load earlier messages" and "Jump to latest" | screens/agent_screen.dart | agent/history | planned: agent transcripts | A | `app/test/agent_test.dart::"conversations are kept, opened again and deleted"` | ✓ |
| AI-15 | Composer: Send and Stop; while the agent is busy, Steer ("at the next safe step") | screens/agent_screen.dart | agent/chat | planned: agent run | A | `app/test/agent_test.dart::"an answer can be stopped, and gets more to read on the way"`; `crates/api/tests/agent.rs::what_is_written_meanwhile_is_read_before_the_next_step` | ✓ |
| AI-16 | Error card: Reconcile, Retry after setup, Resume | screens/agent_screen.dart | agent/chat | planned: agent run | A | `app/test/agent_test.dart::"a fault says what to do, and it goes on from there"`; `crates/api/tests/agent.rs::every_fault_is_told_and_can_be_resumed` | ✓ |
| AI-17 | Local preferences: "Remember explicit preferences" (N/50), edit, delete, "Clear all preferences"; kept per account and never synced | widgets/agent_local_settings.dart | agent/settings | planned: agent memory | A | `app/test/agent_test.dart::"preferences are written, changed and deleted by the lifter"`; `crates/api/tests/agent.rs::preferences_are_kept_changed_and_deleted` | ✓ |
| AI-18 | "Export sanitized diagnostics" copies the JSON of the last 200 events | widgets/agent_local_settings.dart | agent/settings | planned: agent diagnostics | A | `crates/api/tests/agent.rs::the_report_for_a_fault_has_no_words_and_no_secrets` | ✓ |
| AI-19 | The Agent row in Me shows its status (ready, needs test, not configured) and opens the same settings | screens/profile_hub_screen.dart | me/hub | planned: agent provider settings | A | `app/test/agent_test.dart::"the row in Me says how the connection stands, and opens it"` | ✓ |

## 11. Me and settings

### Hub, profile and logging mode

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| ME-01 | "My Fittin" hub with six rows (Account & sync, Training & libraries, Appearance & language, Agent, Data & privacy, About); the account row shows the email or "signed out" | screens/profile_hub_screen.dart | me/hub | — | M | `app/test/settings_test.dart::"every page of Me fits 320 px at 1.3 times the text: $language"`; `app/test/account_test.dart::"the page says so in one sentence, and nothing is asked: $language"`; `app/test/agent_test.dart::"the row in Me says how the connection stands, and opens it"` | ✓ |
| ME-02 | Display name with Save and Clear | screens/profile_preferences_screen.dart | me/profile | `Request::SetDisplayName` | M | `app/test/settings_test.dart::"a name is saved, greets on Today, and can be removed"` | ✓ |
| ME-03 | Logging mode: Card logger (with its gesture help) or Traditional logger; the choice is kept | screens/profile_hub_screen.dart (TrainingSettingsScreen) | me/training | `Request::SetLogging` | M | `app/test/settings_test.dart::"the logging mode and the signals of a rest are kept in the core"`; `crates/api/tests/me.rs::every_choice_is_kept_after_reopening_and_comes_back_with_a_backup` | ✓ |
| ME-04 | 2.0+: The logging mode can also change from the session's ⋯ menu | 2.0+ | session/top_bar | planned: settings logging mode | D | | |
| ME-05 | 2.0+: Default unit kg or lb, kept after a restart | 2.0+ | me/training | `Request::SetUnit` | M | `crates/api/tests/core.rs::the_unit_starts_as_kg_and_a_change_is_kept_after_reopening`; `crates/api/tests/gyms.rs::changing_the_unit_moves_to_a_gym_of_that_unit_and_a_gym_can_be_of_the_other` | ✓ |

### Exercise library

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| ME-06 | About 231 built-in exercises from the 1.6 seeds, with 7 equipment types (barbell, dumbbell, cable, machine, bodyweight, band, mixed), 19 muscles and 27 movement patterns | lib/src/domain/exercise_library.dart | me/exercises | `library::built_in`, `Request::Exercise` | T | `crates/library/tests/seeds.rs::every_exercise_is_as_the_file_says`; `app/test/settings_test.dart::"an exercise says when it was done and where it is used"` | ✓ |
| ME-07 | Search by name, equipment, muscle, tag, alias or execution; equipment and muscle chips | screens/exercise_library_management_screen.dart | me/exercises | `Request::Exercises` (`query`, `equipment`, `muscle`) | T | `crates/library/tests/library.rs::every_word_about_an_exercise_is_searched`; `crates/api/tests/exercises.rs::the_exercises_done_last_come_first_and_the_others_by_name`; `app/test/settings_test.dart::"search in both languages and filters"` | ✓ |
| ME-08 | Row menu: Copy as custom; Edit and Delete for custom exercises; deleting one keeps its history | screens/exercise_library_management_screen.dart | me/exercises | `Request::Exercise` (its form), `Request::SaveExercise` (`copied_from`), `Request::DeleteExercise` | T | `crates/api/tests/exercises.rs::the_lifter_makes_changes_and_deletes_an_exercise`; `crates/api/tests/exercises.rs::a_copy_starts_from_the_exercise_it_was_made_of`; `app/test/settings_test.dart::"one of your own: problems in words, saved, changed, deleted, brought back"`; `app/test/settings_test.dart::"a copy starts from its exercise"` | ✓ |
| ME-09 | Custom exercise editor: Chinese and English names, movement pattern, equipment, load meaning, load increment (0–25), primary muscles (at least one) and secondary muscles | screens/exercise_library_management_screen.dart | me/exercises | `Request::SaveExercise` (`ExerciseForm`), `Response::ExerciseProblems` | T | `crates/api/tests/exercises.rs::an_exercise_that_is_not_complete_is_not_saved`; `app/test/settings_test.dart::"one of your own: problems in words, saved, changed, deleted, brought back"` | ✓ |
| ME-10 | Editor: execution details (laterality, grip, position, measurement, equipment variation, up to 6 techniques) and tags (comma-separated, up to 20) | screens/exercise_library_management_screen.dart, lib/src/domain/exercise_execution.dart | me/exercises | `ExerciseForm` (`laterality`, `grip`, `position`, `measurement`, `variation`, `techniques`, `tags`) | T | `crates/api/tests/exercises.rs::the_lifter_makes_changes_and_deletes_an_exercise`; `app/test/settings_test.dart::"every page of Me fits 320 px at 1.3 times the text: $language"` | ✓ |

### Milestones, weight tools and guide

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| ME-11 | Milestone exercises: search with clear, "N selected", checkboxes, "Reset to big three" (default squat, bench press, deadlift); the choice drives the PR milestones | screens/milestone_exercise_settings_screen.dart | me/milestones | `Request::Milestones`, `Request::SetMilestones` | T | `crates/api/tests/exercises.rs::the_lifter_chooses_the_milestone_lifts`; `app/test/settings_test.dart::"milestone lifts are chosen from the library and given back"` | ✓ |
| ME-12 | Weight tools card: the kg and lb bar weights (saved on submit) and "Open converter" | screens/profile_hub_screen.dart (WeightToolsSettingsCard) | me/training | `Request::Gyms`, `Request::SaveGym`, `Request::GymSample`, `Request::Convert` | T | `crates/api/tests/gyms.rs::a_gym_is_saved_used_and_every_weight_is_made_of_its_plates`; `app/test/settings_test.dart::"plates that are taken away change the weights of today"`; `app/test/settings_test.dart::"kilograms become pounds, also the other way around"` | ✓ |
| ME-13 | Training set guide: `assets/guides/set_types_{en,zh}.md` as numbered entries | screens/set_type_guide_screen.dart | me/guide | — | T | `app/test/settings_test.dart::"every page of Me fits 320 px at 1.3 times the text: $language"` | ✓ |

### Language

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| ME-14 | Language English or 中文: every word changes and the choice is kept; the first launch follows the system language | lib/src/application/app_locale_provider.dart | me/appearance | `Request::SetLanguage` | M | `app/test/settings_test.dart::"the language changes every word, and the choice is kept"`; `app/test/settings_test.dart::"every page of Me fits 320 px at 1.3 times the text: $language"` | ✓ |
| ME-15 | Every string exists in English and Chinese | localization/app_strings.dart | app/strings | — | M | `app/test/kinds_test.dart::"both languages have every string"`; `app/test/settings_test.dart::"both languages have every string of Me and the finder"` | ✓ |

### Appearance

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| ME-16 | 8 built-in palettes with their fonts (Obsidian Brass the default, Porcelain Ink the light one); Noto Sans SC for Chinese text | theme/fittin_theme.dart, theme/app_typography.dart | design/palettes | — | D | | |
| ME-17 | Palette picker: the current palette, a swipe hint, a row of 224 px tiles (name, description, mock-up, colour strip, check); a tap applies the palette at once | widgets/appearance_palette_picker.dart | me/appearance | `Request::SetPalette` | M | `app/test/settings_test.dart::"a tap on a dot of the hub puts a palette on for good"` | ✓ |
| ME-18 | The chosen palette (also a custom one) is saved and applies at launch | lib/src/application/fittin_theme_provider.dart | app/startup | `Request::SetPalette` | M | `crates/api/tests/me.rs::every_choice_is_kept_after_reopening_and_comes_back_with_a_backup`; `app/test/settings_test.dart::"what the alpha kept on the device goes to the core once"` | ✓ |
| ME-19 | Palette library: My palettes (apply, Duplicate, Edit, Delete; an empty state with "Create palette") and Built-in palettes (apply, "Copy as custom") | screens/theme_palette_library_screen.dart | me/palettes | `Request::SavePalette`, `Request::DeletePalette` | M | `crates/api/tests/me.rs::a_palette_is_chosen_changed_and_deleted`; `app/test/settings_test.dart::"a palette of your own: what cannot be read is named and fixed"` | ✓ |
| ME-20 | Custom palette editor: name, base palette (typography and shape), Dark or Light, 11 hex colour roles, live preview, "Validate and save" | screens/theme_palette_library_screen.dart, lib/src/domain/models/custom_theme_palette.dart | me/palettes | `Request::SavePalette` | M | `app/test/settings_test.dart::"a palette of your own: what cannot be read is named and fixed"`; `crates/api/tests/me.rs::a_light_palette_is_light_and_a_name_is_kept_without_the_spaces_around_it` | ✓ |
| ME-21 | Contrast checks: 4.5 for text on background and surface and for accent on accentInk; 3.0 for muted text and data colours; cyan and teal are refused | lib/src/domain/models/custom_theme_palette.dart | me/palettes | `Request::CheckPalette` (`crates/look`) | M | `crates/look/tests/palette.rs::every_rule_is_looked_at_with_what_it_needs`; `crates/look/tests/palette.rs::strength_and_cardio_that_look_alike_and_a_teal_are_refused`; `crates/api/tests/me.rs::a_palette_that_cannot_be_read_is_not_saved` | ✓ |
| ME-22 | 2.0+: The contrast checks pass for all 8 built-in palettes, in a test | 2.0+ | design/palettes | — | D | | |
| ME-23 | Glass opacity slider (0.1–1). Fix: it really changes the glass of the tab bar, the sheets and the set card (1.6 saved it, but nothing used it) | screens/profile_hub_screen.dart (AppearanceSettingsScreen), lib/src/application/ui_settings_provider.dart | me/appearance, design/glass | `Request::SetGlass` | M | `app/test/settings_test.dart::"the glass is kept when the slider is let go"`; `crates/api/tests/me.rs::glass_covers_from_35_percent_to_everything` | ✓ |

### Data & privacy, about and updates

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| ME-24 | Data & privacy: "Local activity routes", info cards (local first, agent credentials, progress photos kept from the agent), "Manage account and sync" | screens/profile_hub_screen.dart (DataPrivacyScreen) | me/privacy | — | M | `app/test/settings_test.dart::"data and privacy: where it is, what goes online, and the routes"`; `app/test/account_test.dart::"deleting everything here signs out first, so the account keeps its own"` (the account has its own row on Me, under this one) | ✓ |
| ME-25 | About: identity card with the tagline; version, build and platform | screens/about_screen.dart | me/about | `Request::About` | M | `app/test/settings_test.dart::"asks for a newer version only when it is tapped"` | ✓ |
| ME-26 | Check for updates; when there is one, "Download Android update" (APK) or "View new release", and "View release notes" | screens/about_screen.dart, lib/src/application/app_update_provider.dart | me/about | — | M | `app/test/settings_test.dart::"asks for a newer version only when it is tapped"`; `app/test/settings_test.dart::"a version comes after another"` | ✓ |
| ME-27 | When the check fails, "Open official downloads"; a card that explains how updates are installed | screens/about_screen.dart | me/about | — | M | `app/test/settings_test.dart::"asks for a newer version only when it is tapped"`; `app/test/settings_test.dart::"only a page of GitHub is ever opened"` | ✓ |
| ME-28 | 2.0+: A licences page for the bundled OFL fonts and the libraries (1.6 had none) | 2.0+ | me/about | — | M | `app/test/settings_test.dart::"the licences of the fonts are there"` | ✓ |

## 12. Account and sync

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| AC-01 | Account screen; a "cloud unavailable" card when sync is not set up | screens/account_screen.dart | me/account | `Request::Account` | S | `app/test/account_test.dart::"the page says so in one sentence, and nothing is asked: en"`; `app/test/account_test.dart::"every state fits 320 px at 1.3 times the text: en"` | |
| AC-02 | Signed out: Sign in or Create account with email and password, with error and info cards; signed in: the email and Sign out | screens/account_screen.dart, lib/src/application/auth_provider.dart | me/account | `Request::OpenAccount` | S | `app/test/account_test.dart::"what is missing or wrong is said under its field"`; `app/test/account_test.dart::"a new account needs a longer password and a new address"`; `app/test/account_test.dart::"signing out keeps the training and forgets the token"` | |
| AC-03 | Sync status (hydrating, syncing, synced, conflict preserved N, retry needed, ready) with "Sync now" or "Retry sync" | screens/account_screen.dart, lib/src/application/sync_provider.dart | me/account | `Request::SyncCall`, `Request::SyncAnswer` | S | `app/test/account_test.dart::"while it goes on, and when the server has a problem"`; `app/test/account_test.dart::"without a connection everything waits, and says so"` | |
| AC-04 | Sync when the app returns to the foreground | lib/main.dart (SyncLifecycleGate) | app | `sync` | S | `app/test/account_test.dart::"what the other device did shows without a tap"` | |
| AC-05 | Startup hydration and validation run in the background and never block training | lib/src/application/app_startup_provider.dart | app/startup | `sync` | S | `app/test/account_test.dart::"without a connection everything waits, and says so"` | |
| AC-06 | Finishing a workout starts a sync | lib/src/application/active_session_provider.dart | session | `sync` | S | `app/test/account_test.dart::"a workout is in the account a moment after it was done"` | |
| AC-07 | Conflicts are kept, never overwritten in silence | lib/src/data/sync/sync_service.dart | me/account | `Request::Conflicts`, `Request::Settle` | S | `crates/sync/tests/cases.rs::a_gym_changed_on_two_devices_asks_and_the_choice_counts_everywhere`; `crates/sync/tests/cases.rs::a_set_recorded_twice_is_kept_beside_until_somebody_chose`; `app/test/account_test.dart::"both are shown, and the choice goes to the account"` | |
| AC-08 | Deleted workouts, measurements and photos are deleted on the other devices too | lib/src/data/sync/sync_service.dart | — | `sync`, `sync-protocol` (photos stay on their device, so only the first two) | S | `crates/sync/tests/cases.rs::deleting_a_workout_deletes_it_everywhere_but_not_under_somebody_who_trains`; `crates/sync/tests/equal.rs::devices_end_equal_whatever_they_do_and_in_whatever_order_they_sync` | |
| AC-09 | Each account has its own data, drafts and agent settings; signing in to another account never mixes them | lib/src/application/agent_owner_scope.dart, lib/src/application/active_session_provider.dart | — | `Request::SwitchAccount` | S | `app/test/account_test.dart::"somebody else’s training is put aside, and comes back"`; `crates/api/tests/sync.rs::two_accounts_on_one_device_never_mix`; `crates/store/tests/aside.rs::everybody_finds_their_own_data_again` | |
| AC-10 | 2.0+: Simulated devices end with equal data, whatever the order of the syncs | 2.0+ | — | `sync-protocol`, `sync` | S | `crates/sync/tests/equal.rs::devices_end_equal_whatever_they_do_and_in_whatever_order_they_sync`; `backend/internal/app/event_log_test.go::TestManyDevicesAtOnceGetNumbersWithoutHoles` | |

## 13. Background and data

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| BG-01 | Local first: every feature works offline and signed out | lib/src/bootstrap/local_persistence_factory.dart | — | `store` (SQLite; the browser's private file system) | D | | |
| BG-02 | (core) The linear and periodized engines with training maxes (TM or 5RM) give the 1.6 results | lib/src/domain/program_engine.dart, lib/src/domain/rule_engine.dart | — | `engine` | D | `crates/engine/tests/golden_parity.rs::rust_engine_matches_dart_goldens` | |
| BG-03 | (core) Every built-in plan converts to a 2.0 program and gives the 1.6 loads, except the intended differences | lib/src/data/seeds/*.dart | — | `plan::program::from_v1`, `engine::run` | D | `crates/plan/tests/from_v1.rs::every_built_in_plan_converts_to_a_program_without_problems`; `crates/engine/tests/import_parity.rs::every_built_in_plan_gives_the_1x_loads_except_for_the_intended_differences` | |
| BG-04 | (core) The days of a week can be done in any order (moving a day to today); the week ends with its last day | lib/src/domain/microcycle_schedule.dart | — | `engine::run` | T | `crates/engine/tests/run_rules.rs::days_of_a_week_can_be_done_in_any_order_and_the_week_ends_with_its_last_day` | |
| BG-05 | Draft slots per account: a plan workout and a free workout (2.0: any number of open workouts) | lib/src/application/active_session_provider.dart | — | `Home.open` | T | | |
| BG-06 | 2.0+: Every planned weight explains itself and can be loaded exactly, in kg and in lb | 2.0+ | — | `Load` (`why`, `plates`) | D | `crates/api/tests/explain.rs::every_weight_of_gzclp_is_explained_and_made_exactly` (and the three other `every_weight_of_*` tests); `crates/api/tests/explain.rs::the_plates_make_every_planned_weight_of_a_first_week_exactly_in_kg_and_lb` | |
| BG-07 | 2.0+: Backups (daily, before an update, before a restore); a restore can be taken back | 2.0+ | me/backups | `Request::Backups`, `Request::MakeBackup`, `Request::RestoreBackup` | M | `crates/api/tests/files.rs::a_restore_brings_back_the_run_and_the_workouts_and_can_be_taken_back`; `app/test/settings_test.dart::"a backup is made, and restoring it brings the data back"` | |
| BG-08 | 2.0+: Logging stays quick with years of history (a replay cache) | 2.0+ | — | planned: store replay cache | T | | |
| BG-09 | 2.0+: No request can crash the core; every answer is a response | 2.0+ | — | `Core::handle` | D | `crates/api/tests/random.rs::random_requests_never_break_the_core` | |

## 14. 1.7.1 extras

Confirmed from `git log v1.6.0..v1.7.1`, `docs/release-notes-v1.7.{0,1}.md` and the
`personal-strength-studio` OpenSpec change at tag `v1.7.1`. Most rows are step X; a row
whose feature belongs to another step names that step.

### In the session

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-01 | The rest counts from the time of the last set: it is right after leaving the app, a call, the lock screen or a restart | screens/active_session_screen.dart @1.7.1 | session/rest | `WorkoutView.rest` (`RestView.since`) | X | `crates/session/tests/rest.rs`; `app/test/session_test.dart::"the rest counts up from the last set, also outside the session"` | ✓ |
| XT-02 | Lock-screen rest: an Android notification and an iOS Live Activity show only the time left (no exercise, weight or video) | screens/active_session_screen.dart @1.7.1, ios/StrengthRest/*.swift @1.7.1 | session/rest (platform) | — | X | | |
| XT-03 | Rest controls: pause and resume, −15 s, "End rest"; an "Automatic rest" switch; "Keep screen awake" during training | screens/active_session_screen.dart @1.7.1 | session/rest, session/top_bar | — | X | | |
| XT-04 | A "Saved 105 kg × 5" receipt with Undo after each set | screens/active_session_screen.dart @1.7.1 | session/toast | `Change::Undo` | D | | |
| XT-05 | "Same as last completed set" in one tap | screens/active_session_screen.dart @1.7.1 | design/number_pad | `EntryView.sets` | X | | |
| XT-06 | A tap button for every gesture (previous set, next set, log, skip), with screen-reader labels | screens/active_session_screen.dart @1.7.1 | session/set_dock, session/set_sheet | — | D | `app/test/session_card_test.dart::"the sheet of a set keeps every tile in its place, dimmed when it cannot be used"`; `app/test/session_card_test.dart::"a tap on Log set logs the set as it shows, the next card is current"` | ✓ |
| XT-07 | Logging confirms the weight and reps only: the actual RPE stays empty unless it is entered | lib/src/application/active_session_provider.dart @1.7.1 | session/set_card | `DoneSet.rpe` | D | `app/test/flow_test.dart::"a program from its start to what it does with the first day"` | ✓ |
| XT-08 | Blind effort rating: rate the set before the target is shown | screens/active_session_screen.dart @1.7.1 | session/set_card | — | X | | |
| XT-09 | "Unusually heavy" check for a typed weight (the decimal point and the unit) | screens/active_session_screen.dart @1.7.1 | design/number_pad | — | X | | |
| XT-10 | The plate change per side from the previous set ("add 20 kg × 1, remove 15 kg × 1"; "no plate change per side") | screens/active_session_screen.dart @1.7.1 | design/plate_bar | `core::plates::per_side_plate_changes` | X | `crates/core/src/plates.rs::changes_between_sets` | |
| XT-11 | Top-set back-off by the reported RPE: a first-set RPE of 9 or more gives 88 %, otherwise 90 %; without a rating the planned loads stay | lib/src/domain/top_set_backoff.dart @1.7.1 | session | `engine::backoff::top_set_backoff` | X | `crates/engine/tests/engine_parity.rs::top_set_backoff_reads_the_session_snapshot` | |
| XT-12 | A swap to another exercise or implement never takes over an unsuitable weight; it asks for a weight | lib/src/application/active_session_provider.dart @1.7.1 | session/exercise_sheet | `Change::Swap` | T | | |
| XT-13 | "How it went" for a set that is done: reps left, too few reps, failed, helped or partial, to standard or not, machine or setup; also in a finished workout | widgets/set_observations.dart @1.7.1 | session/set_sheet, widgets/set_details, summary/correct_sheet | `RequestCommand` with `ChangeObserve`; `SetView.observed` | X | `crates/api/tests/set_details.rs::what_the_lifter_saw_is_kept_and_decides_what_a_set_is_worth`; `app/test/session_card_test.dart::"what the lifter saw in a set is kept, all of it, and can be taken back"` | ✓ |

### Gyms and equipment

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-14 | "Gyms & plates": gym name, unit, empty bar, collar weight per side, plate stock (weight:quantity), load increment, machine setups (uprights, safeties, footrest, seat); "Clear gyms & use defaults" | widgets/gym_rack_settings.dart @1.7.1, lib/src/domain/gym_rack.dart @1.7.1 | me/gyms | `core::gym` (`Gym`, `Rack`, `PlateStock`); planned: api gym requests, library machine setups | T | | |
| XT-15 | (core) Limited plate stock and counted collars change the loadable weight; a kg bar with lb plates is exact; a kg program in a lb gym gets lb plates; fixed dumbbells round to the nearest pair | lib/src/domain/gym_rack.dart @1.7.1 | — | `core::rack`, `core::equipment`, `Request::Load` | T | `crates/core/tests/rack.rs::limited_stock_changes_the_answer`; `crates/core/src/plates.rs::collars_are_part_of_the_load`; `crates/core/tests/rack.rs::a_kilogram_bar_with_pound_plates_is_exact`; `crates/api/tests/programs.rs::a_kilogram_program_in_a_pound_gym_is_loaded_with_pound_plates`; `crates/core/tests/equipment.rs::dumbbells_round_to_the_nearest_pair_and_stop_at_both_ends` | |
| XT-16 | Bar assembly drawing: counted collars or uncounted spring clips; the whole bar, the sleeve and the collar in detail; a warning when the plates exceed the sleeve; fixed dumbbells get their own drawing without barbell controls | widgets/strength_hardware.dart @1.7.1, lib/src/domain/equipment_geometry.dart @1.7.1 | design/plate_bar, design/dumbbell_glyph | `Plates.collar_each`, `Plates.both_sides` | T | | |
| XT-17 | The converter shows the weight the current gym can load | widgets/weight_tools_sheet.dart @1.7.1 | me/converter_sheet | `Request::Convert` (`Converted.loaded`) | T | `app/test/session_card_test.dart::"a weight in pounds from the converter goes to the set"`; `app/test/settings_test.dart::"kilograms become pounds, also the other way around"` | ✓ |

### Drop segments

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-18 | (core) A plan set holds up to 20 prescribed drop segments; broken segments are refused as in 1.7.1 | lib/src/domain/models/training_plan.dart @1.7.1 | — | `SetGroup.drops`; `GroupForm.drops`; text `3x8 w > 8 -25%` | X | `crates/plan/tests/accessors.rs::up_to_twenty_drop_segments`; `crates/plan/tests/builtin_round_trip.rs::invalid_drop_segments_fail_to_decode_like_1x` | |
| XT-19 | Prescribed drop segments are edited in the plan editor; performed ones are recorded under one work set, with "Use prescribed continuations" | widgets/drop_segment_editor.dart @1.7.1 | plans/editor, session/set_sheet, widgets/set_details | `GroupForm.drops`, `PlannedSet.drops`; `ChangeDrops` | X | `crates/api/tests/set_details.rs::drops_are_part_of_their_set`; `app/test/session_card_test.dart::"what followed a set without a rest: added, corrected, and taken away"`; `app/test/session_card_test.dart::"drops of the plan are taken with one tap"` | |
| XT-20 | History shows each performed segment and counts one work set; the volume adds only the performed segments (30 × 6, 22.5 × 8, 15 × 12 = 540 kg) | screens/workout_record_detail_screen.dart @1.7.1 | summary/summary_screen | `SetView.drops`; `Totals.volume` | X | `crates/api/tests/set_details.rs::drops_are_part_of_their_set`; `app/test/summary_share_test.dart::"each set of an exercise: done with its estimate, or left out"` | ✓ |

### Set videos

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-21 | "Film this set" (requested frame rate, with a standard fallback) or import a clip; the clip is bound to the set | widgets/set_camera_capture.dart @1.7.1, lib/src/data/set_clip_native.dart @1.7.1 | session/set_menu | planned: media set clips | X | | |
| XT-22 | Clip review: play and pause, slow playback, one frame back or forward | widgets/set_clip_review.dart @1.7.1 | history/clip | planned: media set clips | X | | |
| XT-23 | Annotate a frame with lines and angles, and notes at a time; compare with a local reference clip side by side and play both | widgets/set_clip_review.dart @1.7.1, widgets/clip_drawing.dart @1.7.1 | history/clip | planned: media set clips | X | | |
| XT-24 | Export a clip (with a warning that it is the original, unredacted video) or delete it; clips stay on the device and play offline | widgets/set_clip_review.dart @1.7.1, lib/src/data/set_clip_web.dart @1.7.1 | history/clip | planned: media set clips | X | | |
| XT-25 | Back up and restore clips with their notes, bound to their sets, without duplicates | lib/src/domain/set_clip_backup.dart @1.7.1 | me/privacy | planned: media backup | X | | |

### Tables and files

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-26 | Plan from a table: paste cells or choose a CSV/XLSX worksheet; weights labelled kg or lb, or a unit column; a preview | widgets/plan_table_import.dart @1.7.1, lib/src/domain/plan_table.dart @1.7.1 | plans/table_import | planned: plan table import | X | | |
| XT-27 | Grid editing: edit a cell range, fill down, add a row, validate and preview; "Append exercises from a table" in the editor | widgets/plan_table_import.dart @1.7.1, lib/src/domain/plan_grid_range.dart @1.7.1 | plans/editor | planned: plan table import | X | | |
| XT-28 | Import history tables: CSV, TSV or XLSX, several files and sheets, or pasted cells; map the columns, the short date order (DD/MM/YYYY, MM/DD/YYYY, ISO) and the unit of unlabelled weights | widgets/history_table_import.dart @1.7.1, lib/src/domain/history_table.dart @1.7.1 | me/privacy | `RequestPreviewHistory` (`HistoryTable`); `fittin-tables` | X | `crates/tables/tests/tables.rs`; `crates/api/tests/history_tables.rs::a_spreadsheet_and_columns_the_lifter_chose`; `app/test/tables_test.dart::"a workbook of Excel"`; `app/test/tables_test.dart::"pasted cells, and the questions about dates and unit"`; `app/test/tables_test.dart::"a column with an unknown name, and rows that cannot be read"` | ✓ |
| XT-29 | History import preview and reconcile: duplicates are skipped; conflicting or deleted workouts are not overwritten; unknown names are kept; same-name equipment with another id or unit stays apart | widgets/history_table_import.dart @1.7.1 | me/privacy | `HistoryPreview.added/same/kept/unknown`; `RequestImportHistory` | X | `crates/api/tests/history_tables.rs::what_is_there_is_never_written_over`; `app/test/tables_test.dart::"a file: what is in it, and its workouts once"` | ✓ |
| XT-30 | Back up the strength history and the clips to a file, and restore it on a new device without duplicates | widgets/personal_training_files.dart @1.7.1, lib/src/domain/strength_archive.dart @1.7.1 | me/privacy | `Request::Export`, `Request::FileContents`, `Request::TakeFile` | X | `crates/api/tests/taken.rs::a_new_app_shows_the_same_as_the_old_one`; `crates/api/tests/taken.rs::adding_keeps_what_is_here_and_counts_what_is_new`; `app/test/settings_test.dart::"a file is added to what is here, and that can be undone"` (the clips are open) | |

### Plan editor and annual schedule

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-31 | Plan editor undo, redo and edit history | screens/plan_editor_screen.dart @1.7.1 | plans/editor | planned: plan editor history | X | | |
| XT-32 | Duplicate a whole phase with its own ids; edits to a later phase stay in that phase | lib/src/application/template_editor_provider.dart @1.7.1 | plans/editor | `plan::program` (blocks) | X | | |
| XT-33 | Stale draft guard: "This plan changed. Your draft is intact."; compare fields, save the draft as a copy, or reload | screens/plan_editor_screen.dart @1.7.1 | plans/editor | `store::programs` (versions) | X | | |
| XT-34 | Export a printable plan (HTML) and a training day to the calendar (iCal) | screens/share_screen.dart @1.7.1, lib/src/domain/plan_documents.dart @1.7.1 | plans/share | planned: plan documents | X | | |
| XT-35 | Annual phases (from the active plan): add a phase of N cycles or a recovery phase, with days between sessions | screens/annual_schedule_screen.dart @1.7.1, lib/src/domain/annual_schedule.dart @1.7.1 | plans/annual | `RequestYearPlan`, `RequestChangeYear` (`addPhase`, `addRecovery`); `fittin-engine::year` | X | `crates/api/tests/year.rs::a_phase_has_the_days_of_its_program_on_dates`; `app/test/plan_year_test.dart::"phases follow each other, move together, and leave the plan alone"` | ✓ |
| XT-36 | Move a phase's start, end or test day, or insert a recovery week, with a preview of the calendar changes; past dates and finished workouts never move; overlaps are refused; an unreadable calendar is kept, not overwritten | screens/annual_schedule_screen.dart @1.7.1 | plans/annual | `RequestPreviewYear`, `RequestChangeYear` (`moveStart`, `moveEnd`); `YearPlan.unreadable` | X | `crates/engine/tests/year.rs`; `crates/api/tests/year.rs::{what_is_moved_moves_everything_after_it, a_plan_that_cannot_be_read_is_kept}`; `app/test/plan_year_test.dart::"phases follow each other, move together, and leave the plan alone"`; `app/test/plan_year_test.dart::"two phases on one day cannot be saved, and it is said"` | ✓ |

### Personal review and check-in

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-37 | Compare two periods (Advanced analytics → "Compare training periods"): work sets, hard sets, volume, rated / work sets; every number opens its source workouts and sets; filter by exercise and equipment | screens/personal_review_screen.dart @1.7.1, lib/src/domain/strength_review_period.dart @1.7.1 | progress/review | `RequestReviewPeriod` | X | `crates/api/tests/review.rs::some_days_stand_next_to_as_many_days_before_them`; `app/test/progress_test.dart::"a review sets days side by side, and a number opens its sets"` | ✓ |
| XT-38 | Relative intensity against a measured maximum: reps at or above a threshold, INOL, and the excluded sets with the reason; sets without RPE show as coverage, never as a low RPE | widgets/relative_intensity_review.dart @1.7.1 | progress/review | `RequestRelativeIntensity` | X | `crates/api/tests/review.rs::sets_are_weighed_against_a_max_that_was_measured`; `app/test/progress_test.dart::"a review sets days side by side, and a number opens its sets"` | ✓ |
| XT-39 | Muscle sources per set; unclassified sets are counted (also in Advanced analytics) | screens/advanced_analytics_screen.dart @1.7.1 | progress/analytics | `RequestMuscleLoad` (`parts`, `unknown`), `RequestWorkSets` | X | `crates/api/tests/progress.rs`; `crates/analytics/tests/analytics.rs::a_hard_set_counts_in_full_for_the_main_muscles_and_half_for_the_others` | |
| XT-40 | Review queue: deviations and "standard not met"; mark as reviewed | widgets/personal_review_queue.dart @1.7.1 | progress/review | `RequestReviewQueue`, `RequestMarkReviewed` | X | `crates/api/tests/review.rs::sets_that_went_another_way_wait_to_be_looked_at`; `app/test/progress_test.dart::"a set with a note waits to be checked, until it is marked"` | ✓ |
| XT-41 | Private check-in (from Body): sleep hours and quality, resting heart rate, HRV, perceived recovery, with the source (self report or transcribed reading); discomfort with the body part and the movement that triggers it | screens/personal_review_screen.dart @1.7.1 | body/check_in | `Request::CheckIn`, `SaveCheckIn` | X | `app/test/check_in_test.dart::"a day is filled in with taps, and a second tap takes one back"`; `app/test/check_in_test.dart::"a number says where it is from, and one that cannot be is refused"`; `crates/body/src/check_in.rs::the_limits_are_those_of_1x` | ✓ |
| XT-42 | Sensitive entries (menstrual cycle, postpartum, medication, supplements) only after an adult opt-in; kept on this device, never synced or sent to the AI; delete one entry or clear the day | screens/personal_review_screen.dart @1.7.1 | body/check_in | `Request::PrivateEntry`, `SavePrivateEntry`, `ClearCheckIn` | X | `app/test/check_in_test.dart::"a private entry asks for an adult each time and never shows its words"`; `app/test/check_in_test.dart::"another day is its own, and a day is cleared at once"`; `crates/store/tests/check_ins.rs::they_are_in_no_backup_and_a_restore_leaves_them_as_they_are`; `crates/store/tests/check_ins.rs::what_is_deleted_is_not_in_the_file_any_more`; `crates/api/tests/check_ins.rs::it_is_in_no_file_and_nothing_waits_to_be_sent`; open: the backup of the phone itself (Google, iCloud) may still copy the database |  |

### Records and sync

| ID | Feature (1.6) | 1.6 source | 2.0 screen | Core support | Step | Test | ✓ |
|---|---|---|---|---|---|---|---|
| XT-43 | The record shows the plan version and the prescription at the start of the session, target next to actual | screens/workout_record_detail_screen.dart @1.7.1 | history/record | `SetView.planned` (kept with the workout) | D | `crates/api/tests/workouts.rs::a_workout_keeps_the_explanations_it_was_started_with` | |
| XT-44 | Two devices that edit one plan: the versions are checked; keep the draft and read the cloud version; nothing is overwritten in silence | screens/plan_editor_screen.dart @1.7.1 | plans/editor | planned: sync-protocol plan versions | S | | |

## Counts

Rows per section and per step, and how many rows already name a test. Nothing is ticked yet.

| Section | D | T | P | B | C | M | A | S | X | Rows | With a test |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Shell and startup | 12 |  |  |  |  | 3 |  | 1 |  | 16 | 2 |
| Today | 13 | 3 | 5 |  |  |  |  |  |  | 21 | 1 |
| Session | 47 | 7 |  |  |  |  |  |  |  | 54 | 50 |
| Free training |  | 5 |  |  |  |  |  |  |  | 5 | 1 |
| Plans | 14 | 20 |  |  |  |  |  |  |  | 34 | 7 |
| History and records | 9 | 7 |  |  |  |  |  |  |  | 16 | 8 |
| PR and analytics |  |  | 19 |  |  |  |  |  |  | 19 | 1 |
| Body |  |  |  | 10 |  |  |  |  |  | 10 | 0 |
| Cardio |  |  |  |  | 23 |  |  | 1 |  | 24 | 0 |
| AI agent |  |  |  |  |  |  | 19 |  |  | 19 | 0 |
| Me and settings | 3 | 8 |  |  |  | 17 |  |  |  | 28 | 3 |
| Account and sync |  |  |  |  |  |  |  | 10 |  | 10 | 0 |
| Background and data | 5 | 3 |  |  |  | 1 |  |  |  | 9 | 6 |
| 1.7.1 extras | 4 | 5 |  |  |  |  |  | 1 | 34 | 44 | 6 |
| **Total** | 106 | 57 | 24 | 10 | 23 | 21 | 19 | 13 | 34 | 307 | 54 |
