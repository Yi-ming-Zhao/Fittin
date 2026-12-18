## Context

Read `docs/audit-1.6.0.md` first; `A3`, `B1` and so on refer to it. The crate map is in `rust-core-rewrite/design.md`.

## D1. The workout is its own record (A3, A4, B5, C3)

- `fittin-session` holds a `Workout` with exercises and sets, each with its own ID. Every set has an optional `planned` copy of what was suggested and an `actual` part that only the lifter fills in.
- It changes only through commands: start, complete, undo, edit, add, remove, move, swap, group as superset, skip, note, finish, discard. Each command has an ID, so a repeated tap does nothing.
- Each command is saved in one transaction before the screen changes.
- A plan change during a workout never touches the workout. Finishing compares nothing with the schedule.
- Only an explicit discard removes a workout, and it stays recoverable for 30 days.
- Changing a weight affects that set. "Also change the remaining sets like this one" is an offer, and covers only sets with the same plan.

## D2. Program state is calculated (A7, A9, A15, B6, B7)

```text
state = checkpoint  +  completed workouts (in order)  +  manual changes
```

- A `ProgramRun` stores the program version, the checkpoint and manual changes. Week, stage, working loads and training maxes are a pure function of these and the workouts. The result is cached and can always be rebuilt.
- Logs no longer contain copies of progress.
- Editing an old workout recalculates forward. The lifter sees which future loads would change, then applies or keeps the current ones.
- A 1.x plan in progress imports its current state as the checkpoint. Old workouts become history and are not replayed, so no load changes on upgrade day.
- Two devices that trained offline merge by combining workouts; there is no progress record to fight over.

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

## D5. Honest numbers (C1, C4-C10)

- RPE is `recorded`, `imported-uncertain` (1.x value equal to the target) or absent. Only `recorded` is used for estimates.
- A single is an actual max. An estimate never replaces an actual.
- A PR is the best set of a session for that variation, compared with all earlier history. A first session sets the baseline and is not a PR.
- Hard sets per muscle: 1 for main muscles, 0.5 for assisting ones, always for the period shown.

## D6. Sync (A1, A2, A5, A11)

- The order comes from a per-user number given by the server. Clocks are only shown, never compared.
- Each item in the upload queue succeeds, waits or asks on its own.
- Workouts merge set by set. If both devices changed the same set, the lifter sees both.

## D7. Intended differences from 1.x

The comparison with the Dart engine stays. Every difference must be listed in `next/crates/engine/tests/intended_differences.rs` with its audit number, and any other difference fails CI. Expected: B1, B2, B3, B6, B7, B8, B9, B10, B11.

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
