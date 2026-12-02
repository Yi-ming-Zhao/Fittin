# Fittin 2.0 (in progress)

The clean rewrite described in `openspec/changes/rust-core-rewrite/`. Rust owns every
business rule, storage and sync; Flutter (later in `next/app/`) is only the view layer.
The 1.x app outside this folder keeps working until the switch (milestone M7).

## Layout

| Path | Job |
|---|---|
| `crates/core` | Units, load rounding, RPE table, e1RM formulas, plate solver. No IO. |
| `crates/plan` | Typed plan templates: lenient 1.x decoding, strict validation, lookups, built-in catalog. |
| `crates/engine` | Program engines (linear, periodized), progression rules, retest weeks, top-set back-off, schedule token. |
| `crates/store` | SQLite schema, numbered migrations, one repository per aggregate. The only crate with SQL. |
| `tools/check_boundaries.py` | Fails CI when a crate (or, later, a Flutter feature) depends on something it should not. |

The allowed dependencies between crates are in `design.md` ("Crate map") and enforced by
`tools/check_boundaries.py`.

## Build and test

```sh
cd next
python3 tools/check_boundaries.py
cargo fmt --all --check
cargo clippy --workspace --all-targets
cargo test --workspace
```

CI runs the same steps in `.github/workflows/next-rust.yml`.

## Where to look

| Problem | Look in |
|---|---|
| Wrong target weight for a set | `engine/src/build.rs` (`resolve_set_intensity`, `build_exercise_session`) |
| Wrong progression after a workout | `engine/src/rules.rs` (`evaluate_stage`) |
| Wrong week, block or retest week | `engine/src/engines.rs` |
| A plan fails to load or loses a field | `plan/src/model.rs`, test `plan/tests/builtin_round_trip.rs` |
| A plan is rejected, or a bad plan is accepted | `plan/src/validate.rs` |
| Plate math, rounding, e1RM, units | `core/src/` |
| Data not saved or a schema upgrade fails | `store/src/migrations.rs` and the repository module for that data |
