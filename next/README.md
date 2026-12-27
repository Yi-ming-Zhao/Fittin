# Fittin 2.0 (in progress)

The plan is `openspec/changes/fittin-2-0/`; the crate map is in `openspec/changes/rust-core-rewrite/`. Rust owns every
business rule, storage and sync; Flutter (`next/app/`, see its README) is only the view layer.
The 1.x app outside this folder keeps working until the switch (milestone M7).

## Layout

| Path | Job |
|---|---|
| `crates/core` | Units, load rounding, RPE table, e1RM formulas, plate solver. No IO. |
| `crates/plan` | Typed plan templates: lenient 1.x decoding, strict validation, lookups, built-in catalog. |
| `crates/engine` | Program engines (linear, periodized), progression rules, retest weeks, top-set back-off, schedule token. |
| `crates/tables` | Old workouts and plans from CSV and spreadsheet cells: columns, dates, units. No IO. |
| `crates/library` | Exercises: the built-in ones and the rules for the lifter's own, search, what each is loaded with. No IO. |
| `crates/analytics` | What the finished workouts say: estimates, records, plateaus, volume, muscles, days. No IO. |
| `crates/store` | SQLite schema, numbered migrations, one repository per aggregate. The only crate with SQL. |
| `crates/api` | The only door into the core: one request in, one response out, as bytes. Its types are the source of the Dart classes in `app/packages/fittin_api`. |
| `crates/ffi` | The core as a C library for phones and desktops. Moves bytes only. The only crate with `unsafe`. |
| `crates/web` | The core as WebAssembly for a browser worker. Moves bytes only; empty on other targets. |
| `app` | The Flutter app. CI: `.github/workflows/next-app.yml`. |
| `tools/check_boundaries.py` | Fails CI when a crate (or, later, a Flutter feature) depends on something it should not. Tested by `tools/test_check_boundaries.py`. |

The allowed dependencies between crates are in `design.md` ("Crate map") and enforced by
`tools/check_boundaries.py`.

## Build and test

```sh
cd next
python3 tools/check_boundaries.py
python3 -m unittest discover -s tools -p "test_*.py"
cargo fmt --all --check
cargo clippy --workspace --all-targets
cargo test --workspace
```

CI (`.github/workflows/next-rust.yml`) runs these, plus two checks that show whether the
tests really test something:

- **Parity with 1.x.** `tool/parity/capture_engine_goldens_test.dart` plays made-up
  athletes through every built-in plan with the Dart engine. `engine/tests/golden_parity.rs`
  replays each workout and must match the session, back-off and conclusion exactly, and
  must print numbers the way Dart does (the schedule token contains them). The same run
  breaks copies of the plans one problem at a time, and
  `plan/tests/validation_parity.rs` must report what the Dart validator reports. To run
  them locally (needs Flutter):

  ```sh
  FITTIN_GOLDENS_DIR=/tmp/goldens flutter test tool/parity/capture_engine_goldens_test.dart
  cd next && FITTIN_ENGINE_GOLDENS=/tmp/goldens cargo test -p fittin-engine -p fittin-plan
  ```

  Without `FITTIN_ENGINE_GOLDENS` the parity tests skip.
- **Mutation testing.** `cargo-mutants` adds one small bug at a time to the Rust code the
  branch changes (for example `+` becomes `-`, or a function returns a default value). Some
  test must fail for each bug. CI lists the bugs that no test caught in the job summary.
  Fix one by adding the missing test, or by deleting code that cannot matter. Only a bug
  that behaves exactly like the real code may be skipped, in `.cargo/mutants.toml`, with
  the reason next to it. Each crate's own tests must catch its bugs: a mutant in `plan`
  runs only the `plan` tests. A whole run takes hours, so it has its own workflow
  (`next-mutants.yml`): it starts on `main`, and on a branch when the commit message
  contains `[mutants]`. Run it before a merge.

## Where to look

| Problem | Look in |
|---|---|
| A parity failure (`golden_parity.rs`) | The message names the plan, step, exercise and set; the catalog test points at plan loading |
| A missed mutant in CI | The job summary lists it as `file:line: change`; write a test that fails with that change |
| Wrong target weight for a set | `engine/src/build.rs` (`resolve_set_intensity`, `build_exercise_session`) |
| Wrong progression after a workout | `engine/src/rules.rs` (`evaluate_stage`) |
| Wrong week, block or retest week | `engine/src/engines.rs` |
| A plan fails to load or loses a field | `plan/src/model.rs`, test `plan/tests/builtin_round_trip.rs` |
| A plan is rejected, or a bad plan is accepted | `plan/src/validate.rs` |
| Plate math, rounding, e1RM, units | `core/src/` |
| A wrong record, plateau, week or muscle on the progress pages | `analytics/src/` (one file each); what is read and named: `api/src/progress.rs`, `training.rs` |
| Data not saved or a schema upgrade fails | `store/src/migrations.rs` and the repository module for that data |
