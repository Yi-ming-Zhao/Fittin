Each step ends with something the user can check. Tasks from `rust-core-rewrite/tasks.md` are folded in here.

## 0. Rescue 1.x
- [x] 0.1 Audit document and this change.
- [x] 0.2 Server stamps arrival time, heals future cursors, one-time resend script; tested on PostgreSQL in CI. Deploying needs the user's approval.
- [ ] 0.3 1.8 (from 1.7.1): full backup file, keep unmatched drafts, real device IDs, isolated upload failures, one full re-pull after the update.

## 1. Riskiest parts
- [x] 1.1 Flutter to Rust bridge (design D8, our own, not flutter_rust_bridge): one demo on Android and web, iOS builds (`next/app`, CI `next-app.yml`).
- [x] 1.1b The same integration test passing on an iOS simulator in CI (passed 2026-12-19 on `5a22b24` with `next/app/tool/ios_sim_test.sh`).
- [ ] 1.1c The demo on a real iPhone (needs the lifter's phone).
- [x] 1.2 SQLite on web with persistence. Measured in Chromium (`next/spikes/web-store/README.md`).
- [x] 1.2b The app with its database in Firefox and WebKit (CI, `next/app/tool/web_test.py`).
- [ ] 1.2c The disk cut-off test in Firefox and WebKit; the app in Safari on a real Mac and iPhone.
- [ ] 1.3 Rest timer on the lock screen that survives the app being killed, Android and iOS.

## 2. Training model
- [x] 2.1a Weights that keep their unit; racks that find the nearest loadable weight (`fittin-core`).
- [x] 2.1b Working load and max as different types; RPE chart that refuses instead of clamping; one rounding at the rack; explanations of a load (`fittin-core::load`).
- [x] 2.2 Program model, validation, text form (`fittin-plan::program`: lifts, tracks with stages and rules, blocks, weeks, days, slots, set groups; `1x1 @8, 4x3 -10%`).
- [ ] 2.2b Drop sets and cluster sets in the model and the text form. (Drop sets: done, 2026-12-27. Cluster sets are open.)
- [x] 2.3 Engine as a pure function of checkpoint, workouts and manual changes (`fittin-engine::run`: `start`, `apply`, `replay`, `plan_day`, `differences`, `keep`).
- [x] 2.3b Warm-up sets generated from the first work set and the rack (`fittin-core::warm_ups`; the program can also write its own with `wu`).
- [x] 2.4 Convert the five built-in plans and running 1.x plans; intended-differences list.

## 3. Session and storage
- [x] 3.1 Session commands and recovery of discarded workouts.
- [x] 3.2 Store: workouts, runs, programs; kill-after-every-command test.
- [x] 3.2b Gyms: the bar, plates, dumbbells or machine of each exercise (`fittin-core::gym`; the app uses one standard gym).
- [x] 3.2c Gyms stored per lifter, a gym on each workout, the Gyms screen.
- [x] 3.3 History editing with recalculation preview (engine `correction`, store, api `Preview` / `CommandKeeping`, the app's correct sheet).
- [ ] 3.3b Entering a past workout in the app (the core already takes a start time in the past).
- [x] 3.4 Automatic backups and restore (a copy a day, before every update and restore; restore in one transaction; kill tests).
- [x] 3.4b Export and import of a portable file (the whole file is read and checked before anything changes; add, or replace after a backup).

## 4. Alpha: logger
- [x] 4.1 Clickable logger design for the user to try (https://yimelo.cc/p/fittin-logger/).
- [x] 4.2 App shell, design system, Chinese and English.
- [x] 4.3 Start a program, Today, Session, History, put-away workouts, plates, rest timer, Settings (web alpha: https://yimelo.cc/p/fittin-alpha/).
- [ ] 4.3b Gyms screen, generated warm-ups, exercise catalog, a timer that rings on the lock screen.
- [x] 4.4 Alpha builds with their own app ID (CI artifact `fittin-next-android`; installs next to 1.x).

## 5. Programs
- [ ] 5.1 Library, grid and text editor, exercise picker, calendar, end-of-block review.
- [ ] 5.2 Plan import from tables; QR sharing. (Core: done, 2026-12-27, also the page to print and the calendar file. Screens are open.)

## 6. Progress
- [ ] 6.1 Analytics crate and screens; every number opens its sets.
- [ ] 6.2 Body, photos, set videos. History import: CSV, Excel, Strong, Hevy.

## 7. Sync and server
- [ ] 7.1 Protocol, client driver, Rust server, conflict screen.
- [ ] 7.2 Account recovery, deletion and data download.
- [ ] 7.3 Simulated devices against PostgreSQL; migration dry run.

## 8. Everything else
- [ ] 8.1 Cardio, agent, themes, sharing; `next/PARITY.md` complete.

## 9. Beta and release
- [ ] 9.1 Upgrade tests from 1.6, 1.7 and 1.8; beta; release.
