> **Partly replaced by `openspec/changes/fittin-2-0/`** (2026-12-18): the two non-goals on visual redesign and
> training methods no longer apply, the milestones moved to its `tasks.md`, and its D8 replaces
> `flutter_rust_bridge` in "Bridge contract" below.

## Context

This document describes the target architecture for the Fittin rewrite. It also covers how to get there without losing user data or the behaviour defined in `openspec/specs/`. The design principles:

1. **One home per rule.** Every business rule is written once, in Rust, and used by app and server alike.
2. **Feature cohesion.** Code that changes together lives together, both in crates and in Dart feature folders.
3. **Narrow seams.** Crates talk through typed values. Flutter talks to Rust through one bridge. Nothing reaches into another module's storage.
4. **A problem has an address.** From a symptom you can name the crate or feature that owns it (see *Where to look* below).
5. **Measured performance.** Heavy work runs in Rust off the UI isolate. Screens get small, ready-to-draw view models instead of whole documents.

## Goals / Non-Goals

**Goals**
- Keep every current feature and every requirement in `openspec/specs/`.
- Use the same storage, sync and engine code on Android, iOS, macOS, Windows, Linux and Web.
- Migrate all existing data (server and devices) with no password resets.
- Enforce module boundaries in CI, so the structure cannot rot again.

**Non-Goals**
- No visual redesign. Screens are ported as they are, then simplified one by one through normal OpenSpec changes.
- No change to the training methods themselves. GZCLP, Jacked & Tan, TSA, Powerbuilding and Shenshi must produce the same numbers.

## Repository layout during the rewrite

```text
Fittin/
  lib/ test/ backend/ ...      current 1.x app (keeps shipping until the switch)
  next/
    Cargo.toml                 Rust workspace
    crates/                    see crate map
    app/                       new Flutter app (view layer only)
    tools/                     boundary checker, parity capture, data migration scripts
```

At the switch, `next/*` moves to the repository root and the 1.x code is deleted (it stays in git history and in the last 1.x tag).

## Crate map

Each crate has one job. The arrows show the only allowed dependencies; `tools/check_boundaries.py` enforces them in CI.

| Crate | Owns | May depend on |
|---|---|---|
| `fittin-core` | IDs, units (kg/lb), load rounding, the RPE table, e1RM formulas, the plate solver, time helpers. No IO. | — |
| `fittin-plan` | Typed plan templates (phases, workouts, exercises, stages, sets, rules), legacy JSON decoding, validation, editor operations, built-in catalog, localized text | core |
| `fittin-engine` | Program engines (linear, periodized, workbook schedule, retest weeks, top-set back-off), building a session, evaluating progression, `ProgramProgress`, the schedule token | core, plan |
| `fittin-session` | The active-session state machine: commands (complete, skip, substitute, edit, reorder, conclude) and draft snapshots | core, plan, engine |
| `fittin-history` | Workout logs, editing recorded sets with a bounded progression rewrite, free training | core, plan, engine |
| `fittin-analytics` | PRs, e1RM trends, volume, muscle and anatomy load, heatmaps, strength levels, milestones: pure functions over history rows | core, library |
| `fittin-tables` | Old workouts from CSV and spreadsheet cells: columns, dates, units, and what cannot be read | core |
| `fittin-library` | Exercise catalog and aliases, custom exercises, performance profiles, theme palettes and their safety validation | core |
| `fittin-body` | Body metrics validation and trends, progress-photo metadata | core |
| `fittin-cardio` | Activity catalog, live track filtering, distance, splits, pace, GPX/TCX/FIT import, deduplication, route privacy | core |
| `fittin-sync-protocol` | Wire types, entity kinds, revisions, per-entity merge and conflict rules, validation entry points. **Shared by app and server.** | core, plan, library, body, cardio, history |
| `fittin-store` | The SQLite schema, migrations and one repository module per aggregate. The only crate that writes SQL on the device. | all domain crates above |
| `fittin-sync` | The client sync driver: outbox, pull, then push, conflict handling, retries | store, sync-protocol |
| `fittin-agent` | The assistant as text: the conversation, tool schemas, the body of a request, reading a streamed answer, fitting a long conversation into the context, Markdown to blocks. No IO: the app has the network, `fittin-api` answers the tools and makes the changes | — |
| `fittin-media` | Owner-scoped photo and video files, thumbnails, upload queue | store, sync-protocol |
| `fittin-api` | **The only bridge surface.** App-facing commands, queries and event streams, generated into Dart by `flutter_rust_bridge` | everything client-side |
| `fittin-server` | HTTP API: auth, sync, media, agent relay, map relay. PostgreSQL. | core, plan, engine, sync-protocol, library, body, cardio, history |
| `fittin-migrate` | v1 import: the legacy device snapshot into the store, and v1 PostgreSQL into the new server schema | store, server schema, domain crates |

Rules that keep coupling low:
- Domain crates (`core` … `cardio`) do no IO, have no async and no SQL, and know nothing about Flutter or HTTP. They are plain functions over plain types, which makes them easy to test and fast.
- `fittin-store` depends on domain types. Domain crates never depend on the store.
- `fittin-server` never depends on `fittin-store`; the server has its own PostgreSQL layer. Both share `fittin-sync-protocol`, so they agree on rules by construction.
- No crate except `fittin-api` exposes anything to Dart.

## Flutter app (view layer)

```text
next/app/lib/
  main.dart
  bridge/                 generated by flutter_rust_bridge (never edited by hand)
  design_system/          tokens, themes, primitives, chart widgets, gestures
  router/                 routes and deep links; the only place that knows all features
  l10n/                   ARB files with gen-l10n (replaces the 1,447-line app_strings.dart)
  features/
    today/ session/ plans/ editor/ history/ progress/ body/
    cardio/ media/ library/ agent/ profile/ auth/ sharing/
      <feature>_page.dart      screens (target: under 400 lines each)
      widgets/                 widgets used only by this feature
      <feature>_controller.dart  a Riverpod Notifier: calls the bridge, holds UI-only state
```

Rules (checked by `tools/check_boundaries.py`):
- A feature imports only `bridge/`, `design_system/`, `l10n/` and its own folder. Features never import each other. Navigation between them goes through `router/`.
- No storage, HTTP, JSON or business rules in Dart. If a screen needs a number, the core returns it.
- Widgets stay small. Controllers hold UI state such as selection, scroll and animation; data state comes from bridge streams.

## Bridge contract (`fittin-api`)

- **Commands** change state and return a small result, for example `complete_set(session_id, set_id, reps, load, rpe) -> SessionView`. Commands are idempotent where a gesture could fire twice (exactly-once gestures per `training-log-screen-refactor`).
- **Queries** return *view models* shaped for one screen (`TodayCard`, `SessionView`, `HistoryPage{rows, cursor}`, `E1rmSeries`), never raw documents.
- **Streams** push changes: active session, live cardio, sync status, agent tokens.
- All calls are async and run on Rust worker threads. The Dart UI isolate never parses JSON or runs a loop over history.
- Errors are a typed enum (`Validation`, `Conflict`, `NotFound`, `Auth`, `Offline`, `Internal`) with a stable code and localized message keys.

## Typed models instead of string maps

| Today (Dart) | Rust |
|---|---|
| `role: 'working' \| 'warmup'` | `enum SetRole { Warmup, Working }` |
| `loadUnit: 'kg' \| 'lbs' \| 'bodyweight' \| 'cable_stack' \| 'percent_1rm'` | `enum LoadUnit` |
| `condition: 'on_failure'`, `'${failed_sets} == 0'` | `enum Condition { OnSuccess, OnFailure }` (legacy strings parse into it) |
| `type: 'ADD_WEIGHT' …` | `enum Action { AddWeight(f64), MultiplyWeight(f64), JumpToStage(StageId), StayStage }` |
| `engineConfig['completionMetric']` | `enum CompletionMetric { PerSet, TotalWorkReps, LastWorkReps(u32) }` |
| `engineConfig['loadSource'] == 'fixedBase'` | `enum LoadSource { Intensity, FixedBase }` |
| `engineConfig['topSetBackoff'] == '88-90/v1'` | `Option<BackoffRule>` |
| `engineState: Map<String, dynamic>` | `struct ProgramProgress { workout_index, week_index, block_index, cycle_length_weeks, microcycle_generation, workbook_schedule, lifecycle, … }` |

Decoding is lenient: unknown legacy fields are kept in an `extra` map and written back, so a round trip never loses data. Encoding is strict: new data uses canonical forms only.

## Storage (SQLite everywhere)

- Native: `rusqlite` with bundled SQLite, WAL mode, one writer connection plus reader connections.
- Web: the same `rusqlite` code compiled to `wasm32-unknown-unknown` through `sqlite-wasm-rs`. Data persists in OPFS (sync access handle pool, run in a worker), with IndexedDB as the fallback VFS. *Spike S1 confirms this before M4.*
- The schema is normalized where the app queries it and kept as documents where it edits whole trees:
  - `plan_templates` (typed doc), `program_instances` (+ `exercise_states` rows)
  - `workouts` + `workout_sets` (one row per set; indexed by `exercise_id, completed_at` and holding a precomputed `e1rm_kg`, so analytics is a fast indexed query)
  - `active_session` (one row, rewritten in each command's transaction, which makes drafts crash-safe)
  - `body_metrics`, `media_items`, `cardio_activities` + `cardio_tracks` (compact delta-encoded binary points)
  - `user_content` (custom exercises, palettes, preferences), `settings` (typed keys)
  - `agent_conversations`, `agent_messages`, `agent_audit` (device-local, as today)
  - `outbox`, `sync_state`
- Migrations are numbered Rust functions run inside one transaction, with a test for every upgrade path.

## Sync

The old protocol uses per-table timestamp cursors. That design caused clock and ordering bugs, plus a "hydrate first" rule that had to be remembered in two places.

- Every syncable record has `rev`, a per-user sequence number assigned by the server.
- **Pull:** `GET /v2/changes?after=<seq>` returns one ordered feed for all entity kinds, paged. The client stores one cursor.
- **Push:** `POST /v2/changes` sends a batch of `{change_id, kind, id, base_rev, op, doc}`. The server applies each change in a transaction with compare-and-set (`base_rev` must equal the current `rev`). It is idempotent by `change_id`, and it validates with the shared crate.
- **Conflict:** the server returns its current doc. The client merges with the rule for that kind in `fittin-sync-protocol`. For example: completed workout logs keep both revisions as an edit history; plans keep a conflict copy; settings use last writer wins per key. The merged result is pushed again.
- A sync cycle is always pull → merge → push → pull, inside one driver. There is no web/native difference.
- Convergence is tested with simulated devices that make random edits offline, then sync in random order. Every device must end equal to the server.

## Server (`fittin-server`)

- `axum`, `tokio`, `sqlx` (runtime queries, no compile-time macros) and PostgreSQL.
- Modules: `auth` (sign-up/in, refresh rotation, bcrypt verify with an argon2 rehash on login, HS256 JWT compatible with v1 tokens during the switch), `sync`, `media`, `agent_relay`, `map_relay`, `health`.
- The v1 endpoints (`/v1/...`) stay served by a compatibility module until no 1.x clients remain, so old and new apps can run side by side on one account during the switch.

## Performance plan

- The engine, analytics and imports are plain Rust over slices. The targets are benchmarked with `criterion` in CI (warnings on regression):
  - building today's session: under 1 ms
  - PR dashboard over 10 years of logs (about 200k sets): under 20 ms
  - GPX import of 50k points: under 50 ms
- Write-time precomputation: e1RM, volume and tonnage per set are stored when written, so reads don't recompute them.
- Lists and charts use paged queries and downsampled series sized to the chart width.
- Bridge payloads use flutter_rust_bridge's binary codec. There is no JSON on the hot path.

## Testing and parity

1. **Unit tests** in every crate. Property tests for rounding, the plate solver and unit conversion.
2. **Engine parity:** a CI job runs the current Dart engine (`tool/parity/capture_engine_goldens_test.dart`) over every built-in template with synthetic session outcomes and writes golden JSON. The Rust engine must reproduce it exactly. Goldens use synthetic data only, never personal training data. They are made fresh in each CI run and are not committed.
8. **Mutation testing:** `cargo-mutants` changes the Rust code this branch touches, one small bug at a time. A test must fail for every bug; one that survives marks code no test really checks.
3. **Workbook replay:** the existing GZCLP workbook check is ported as an opt-in test that runs only when the private workbook is present locally, as today.
4. **Store:** migration upgrade tests, and an equivalence test between native and wasm builds of the same queries.
5. **Sync:** the multi-device convergence simulation, run against the real server on a PostgreSQL container in CI.
6. **Flutter:** widget tests run against a fake bridge, so UI tests need no Rust. A small set of integration tests runs the real core.
7. **Parity checklist:** every requirement heading in `openspec/specs/*` maps to a test or a manual check in `next/PARITY.md`. The switch happens when every line is checked.

## Data migration

- **Server:** `fittin-migrate pg-v1` reads v1 tables (`users`, `plans`, `plan_instances`, `workout_logs`, `body_metrics`, `progress_photos`, `user_content`, refresh sessions). It decodes every `raw_json` document with the lenient legacy decoders and writes v2 rows. Modes: `--dry-run` (report only), then `--apply`. Every rejected row is listed with a reason. Nothing is dropped silently.
- **Devices:** the final 1.x release (1.8) writes a full JSON snapshot (the existing export format plus drafts and settings) into the app documents folder on each start and after each workout. The 2.0 app has the same application ID and signing key, so it upgrades in place. It imports that snapshot on first start, then syncs. Signed-in users also get everything from the server. The new app never needs to read Isar files.
- Media files are moved, not copied, when they are already on the device.

## Where to look (problem → owner)

| Symptom | Look in |
|---|---|
| Wrong weight or stage after a workout | `fittin-engine` (parity tests show which template and day) |
| A set or draft lost after a crash | `fittin-session` commands + `fittin-store::active_session` |
| Data differs between devices | `fittin-sync-protocol` merge rule for that kind, then the `fittin-sync` driver |
| Server rejects data | `fittin-server::sync` (validation is in the shared crate) |
| Slow screen | that screen's query in `fittin-api` (benchmarks name it) |
| Layout or visual bug | `next/app/lib/features/<feature>/` |
| Wrong chart number | `fittin-analytics` |
| GPS track or split wrong | `fittin-cardio` |

## Risks / Trade-offs

- **Web storage through wasm (highest risk).** OPFS needs a worker and, with flutter_rust_bridge threads, cross-origin isolation (COOP/COEP headers). Map tiles and agent calls already go through same-origin relays, which keeps COEP workable. Mitigation: spike S1 runs before any UI work, with IndexedDB VFS as the fallback.
- **Build complexity.** Rust cross-compiles for six targets. Mitigation: one `just`/script entry per target, CI builds all of them on every pull request, and toolchain versions are pinned.
- **Two languages.** The rule is simple: if it is a rule or data, it is Rust; if it is pixels or gestures, it is Dart.
- **Long parallel period.** Mitigation: 1.x stays in maintenance-only mode, with fixes only. Each new spec change is written once for the new core.
- **Parity gaps.** These are found by goldens and the checklist, not by users.

## Milestones

| | Scope | Done when |
|---|---|---|
| M0 | Workspace, CI, boundary checker, `core`, typed `plan` (all built-in templates parse and round-trip), `engine` (linear + periodized + rules), `store` skeleton with migrations | Rust CI green on the branch |
| M1 | Engine parity: Dart golden capture in CI, workbook replay, retest weeks, top-set back-off, microcycle reorder and skip | Goldens match for all 5 built-in templates |
| M2 | `session`, `history`, full `store`, draft durability | Crash-safety and edit tests pass |
| S1 | Spike: the bridge on Android plus web with OPFS SQLite | A demo screen reads and writes through Rust on both |
| M3 | `sync-protocol`, `sync`, `fittin-server` (auth + sync + v1 compatibility), `fittin-migrate pg-v1` | The convergence simulation and the migration dry run pass |
| M4 | Flutter shell, design system, Today, Session, History | Core loop usable on Android and web |
| M5 | Plans and editor, progress and analytics, body, library, profile, sharing | Parity checklist for these specs passes |
| M6 | Cardio, media, agent | Parity checklist passes |
| M7 | 1.8 snapshot release, device import, beta, switch | All of `PARITY.md` is checked, and 2.0 is released |
