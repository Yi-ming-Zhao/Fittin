# Audit of Fittin 1.6.0

Date: 2026-12-18. Baseline: tag `v1.6.0` (`8605c69`). Method: code reading only; the app was not run.
Line numbers are for `v1.6.0` and paths are under `lib/src/` unless stated.

**Status**
- **confirmed**: the code path was read twice, by a reviewer and again by hand, or calculated from the built-in plans.
- **traced**: followed through the code once. Reproduce it with a failing test before fixing it.
- **suspected**: likely, not followed to the end.

The last column says where it gets fixed: `1.x` = server fix or the 1.8 release, `2.0` = the rewrite.

## A. Can lose or damage data

| # | Problem | Where | Status | Fix |
|---|---|---|---|---|
| A1 | Pull cursors use the time of training, not of arrival. Late uploads and later edits never reach other devices. | `data/remote/supabase_serializers.dart:77,96,115`, `data/sync/sync_service.dart:339-376` | confirmed, also in 1.7.1 | 1.x: migration `000005` |
| A2 | Device IDs are never set (`fetchOrCreateDeviceId` has no caller) and the server treats two empty IDs as the same device. Equal versions overwrite each other silently. | `backend/internal/app/server.go:1252` | confirmed, also in 1.7.1 | 1.x |
| A3 | An unfinished workout that does not match the regenerated schedule is deleted, with no copy. | `application/active_session_provider.dart:200-204, 280` | confirmed, also in 1.7.1 | 1.x keeps a copy, 2.0 |
| A4 | Swapping a loaded lift for a bodyweight one sets targets to 0, so finishing always fails. Reopening then triggers A3. | `application/active_session_provider.dart:416`, `application/services/today_workout_gateway.dart:258` | confirmed | 2.0 |
| A5 | Any upload error except 409 stops the whole queue. One bad photo blocks all later workouts. | `data/sync/sync_service.dart:126-137` | confirmed, also in 1.7.1 | 1.x |
| A6 | Pull runs before push, so a photo missing on the server stops uploads too. | `data/sync/sync_service.dart:79, 593` | traced | 1.x |
| A7 | Stopping a plan, or correcting the last workout, changes local plan state without queueing it. The next sync puts the old state back. | `data/database_repository.dart:1044, 1092` | traced | 2.0 |
| A8 | Signing in during a workout renames the plan instance but not its draft. | `data/database_repository.dart:1497` | traced | 2.0 |
| A9 | Starting a plan while signed out, then signing in, can replace the account's progress on that device. | `data/database_repository.dart:1498-1510` | traced | 2.0 |
| A10 | "New plan" can reopen the last custom plan, and saving can overwrite it. | `application/template_editor_provider.dart:19`, `presentation/screens/plan_editor_screen.dart:41` | traced (the reopening is confirmed) | 2.0 |
| A11 | If an upload succeeds but the answer is lost, a false conflict appears. The app offers only "Retry". | `data/sync/sync_service.dart:1166` | traced | 2.0 |
| A12 | One unreadable log breaks the whole history. | `data/database_repository.dart:1415` | traced | 2.0 |
| A13 | Back from history editing drops the edits without warning. | `application/active_session_provider.dart:665` | traced | 2.0 |
| A14 | No full backup, export or restore. No strength-history import. No password reset or account deletion. | – | confirmed by search | 1.x backup, 2.0 |
| A15 | Every log carries two copies of plan progress, whose `history` lists only grow. Simulated with the built-in plans: Jacked & Tan 28 MB after 624 workouts and 72 MB after 1,040; GZCLP 16 MB and 40 MB. | `application/services/today_workout_gateway.dart:302` | confirmed | 2.0 |

## B. Gives wrong training loads

| # | Problem | Where | Status |
|---|---|---|---|
| B1 | After the last week a periodized plan shows "Week 1" but repeats final-week loads forever. | `domain/program_engine.dart:239`, `application/services/today_workout_gateway.dart:82` | confirmed |
| B2 | A plan in lb prescribes the same number in kg. | `data/seeds/seed_utils.dart:141`, `domain/program_engine.dart:326` | confirmed |
| B3 | Suggested start loads already allow for reps and RPE; the engine applies the RPE table again. e1RM 100, 8 reps @8: about 50 instead of 67.5. | `domain/starting_load_estimator.dart:559`, `domain/program_engine.dart:430` | confirmed |
| B4 | The editor's schedule mode is ignored; the engine reads only `engineFamily`. | `application/template_editor_provider.dart:119`, `domain/program_engine.dart:11` | confirmed |
| B5 | Changing one weight changes every later unfinished set, including back-offs. | `application/active_session_provider.dart:344` | confirmed |
| B6 | Success/failure rules ignore the weight lifted: 80 instead of 100 still counts as success. | `domain/rule_engine.dart:68` | confirmed |
| B7 | With the same rules, a skipped exercise counts as failed. | `domain/rule_engine.dart:68` | confirmed |
| B8 | Nothing ever raises a training max. Rules on training-max lifts, and stage jumps in periodized plans, are dropped. | `domain/program_engine.dart:210-230` | confirmed |
| B9 | Loads are rounded twice. 4.3% of Jacked & Tan training-max loads differ from rounding once, by up to 5 kg (maxes from 60 to 260 kg). TSA and Powerbuilding are not affected. | `domain/program_engine.dart:379` | confirmed |
| B10 | RPE targets below 6.5 are treated as 6.5, and more than 12 reps as 12. Powerbuilding has 89 sets below 6.5 and 81 above 12 reps. | `domain/program_engine.dart:438` | confirmed |
| B11 | GZCLP takes the last completed set as the new base, so one lighter last set resets the lift. | `domain/rule_engine.dart:31` | confirmed |
| B12 | Training-max lifts chosen in the editor never enter `requiredTrainingMaxKeys`: no prompt, or activation fails. | `data/seeds/seed_utils.dart:129` | traced |
| B13 | Intensity is an uncapped multiplier: typing 85 means 85 times. A decimal comma becomes 0. | `application/template_editor_provider.dart:443`, `presentation/screens/plan_editor_screen.dart:2098` | traced |
| B14 | The gym screen shows plates that don't add up, with no warning (102 kg shows plates for 100). Pound round-trips lose small plates (300 lb shows 295). | `presentation/screens/active_session_screen.dart:2273`, `domain/weight_tools.dart:51` | traced |
| B15 | Changing unit in the weight tools keeps the number: 100 kg becomes 100 lb. | `presentation/widgets/weight_tools_sheet.dart:125` | traced |
| B16 | All phases of a plan are flattened into one repeating week. | `domain/models/training_plan.dart` (`workouts`) | confirmed |

All of section B is fixed in 2.0, not in 1.x: changing loads in a running 1.x plan would surprise people.

## C. Records things that did not happen

| # | Problem | Where | Status |
|---|---|---|---|
| C1 | A blank RPE is saved as the target RPE. 1.7.1 fixed this for new workouts; older data cannot be told apart. | `domain/program_engine.dart:418` | confirmed |
| C2 | Cancelling the RPE dialog erases the saved RPE. | `presentation/screens/active_session_screen.dart:727, 748` | traced |
| C3 | Double-tapping the check logs two sets. A logged set can't go back to pending. | `application/active_session_provider.dart:444` | traced |
| C4 | A 200 kg single gives an e1RM of 206.7. | `domain/one_rep_max.dart:42` | confirmed |
| C5 | Ramping singles count as several PRs, and so does a first session. | `application/pr_dashboard_provider.dart:110` | traced |
| C6 | A renamed exercise keeps its old identity and PRs. | `application/template_editor_provider.dart:224` | traced |
| C7 | "Stagnating" means 42 days without training. | `application/progress_analytics_provider.dart:295` | traced |
| C8 | "30D change" is the last session minus the one before. Rep-max lines mix two formulas. | `presentation/screens/exercise_deep_dive_screen.dart:84, 131` | traced |
| C9 | Muscle load is all-time but labelled as the period. Weights sum to 1 per exercise, so 10 bench sets count as 4.5 chest sets. | `application/advanced_analytics_provider.dart:224`, `domain/exercise_library.dart:547` | traced |
| C10 | Volume ignores load type: dumbbells, bodyweight, added and assisted weight. | `domain/models/workout_log.dart:79` | traced |
| C11 | The agent's approval card hides the exercises, sets and loads being approved. | `application/agent_tools.dart:944, 1162` | traced |

## D. Missing for a serious lifter

- **Logging:** rest timer (a widget exists, unused), adding or removing sets and exercises, last-time numbers, PR notice, warm-ups, notes, tempo, RIR, supersets, entering a past workout, start time and duration.
- **Equipment:** bar per lift, collars, plate stock, plates under 1.25 kg, weight steps that follow the exercise.
- **Programming:** rep ranges, back-offs from today's top set, double progression, AMRAP rules, training-max changes, % of a parent lift, unsaved-changes warning, editing a running plan without restarting it.
- **Analysis:** e1RM with RPE, rep PRs, intensity zones, weekly sets per muscle, bodyweight trend, DOTS.

## E. Keep

- Finishing a workout saves the log, progress and upload queue in one transaction, and is safe to repeat.
- Every change in a workout is saved at once, in order, with a visible retry.
- One shared definition of performed work (`countsAsWork`).
- The bilingual exercise catalog with load types, sources and evidence grades.
- The start-load estimator's source, confidence and warnings.
- The agent's propose, approve, apply and undo flow.
- Server ownership checks, hashed rotating refresh tokens, soft deletes.
- QR and paste sharing of plans.
