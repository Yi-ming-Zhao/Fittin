## Why

Fittin grew feature by feature for nine months. It works, but it has become hard to change safely:

- **Code is grouped by layer, not by feature.** `DatabaseRepository` is one 2,074-line class with 82 methods. It covers plans, instances, workout logs, session drafts, user content, sync cursors and unrelated settings (bar weight, glass opacity, locale). `WebDatabaseRepository` and `InMemoryDatabaseRepository` *extend* it and override parts. Any feature change touches the same file.
- **Storage and sync exist twice on the client and a third time on the server.** Isar has no web support, so web has its own datastore (1,568 lines) and its own sync service (890 lines). Both carry the same `_mergePlans`, `_mergeWorkoutLogs`, `_mergeBodyMetrics` and other merge methods. The Go server has a third copy of the row validation. Many fix commits are sync races, hydration ordering or conflict recovery.
- **Dependencies point the wrong way.**
  - 11 files in `data/` import `application/`.
  - 13 screens import `data/` directly.
  - `domain/program_engine.dart` imports `data/database_repository.dart`.
  - Riverpod providers are declared in `data/` and `domain/`.
- **Rules are stringly typed.** `engineConfig['completionMetric']`, `condition == 'on_failure'`, `role == 'working'`, and an `engineState` map with keys such as `currentWeekIndex` and `lifecycle`. There are 52 such lookups, so a typo is a silent runtime bug.
- **The work runs on the UI isolate.** There are 185 JSON encode/decode sites, plus full-table reads, and isolates are used only once. 21 files are over 1,000 lines, and `active_session_screen.dart` alone has 2,757.
- **Isar 3 is unmaintained** and has already caused release bugs (schema IDs, Android compile SDK).

## What Changes

A clean rewrite in `next/`, built next to the current app and switched in when it reaches parity:

- **A Rust core owns all logic, storage and sync.** The training engine, analytics, cardio track maths and import, validation, storage (SQLite through `rusqlite` on every platform, WebAssembly on web) and sync live in focused crates.
- **One protocol crate is shared by app and server.** The Go server is replaced by a Rust server (`axum` + PostgreSQL) that uses the same plan, engine, validation and sync crates, so every rule exists once.
- **Flutter becomes a thin view layer** split by feature. Each feature talks to the core through one generated bridge (`flutter_rust_bridge`) and never touches storage, HTTP or another feature.
- **Typed models replace string maps:** enums for set roles, load units, conditions, actions, completion metrics and engine families, and a typed `ProgramProgress` instead of the `engineState` map. Legacy JSON still parses.
- **Sync uses a per-user change sequence.** Compare-and-set pushes with idempotency keys replace per-table timestamp cursors.
- **Dependency rules are checked in CI,** for both crates and Dart features.
- **All features are kept:** strength logging, plans and the editor, history, analytics, body metrics, accounts and sync, cardio GPS, photos and set videos, the theme library, sharing and the in-app agent.
- **Existing data migrates:**
  - The server copies v1 PostgreSQL rows through the new parsers.
  - Devices import a legacy snapshot written by a final 1.x release.
  - bcrypt passwords and HS256 tokens keep working.

## Capabilities

### New Capabilities
- `core-architecture`: module boundaries, dependency rules, the bridge contract and parity gates.

### Modified Capabilities
- None at this stage. Behaviour stays as specified. Specs are re-pointed to the new implementation as features reach parity, and each port records which spec requirements it satisfies.

## Impact

- The new code lives in `next/` until the switch. The current app keeps shipping 1.x releases meanwhile.
- New CI jobs: Rust format, lint and tests, the crate boundary check, and engine parity against the current Dart engine. Flutter jobs for `next/app` are added later.
- At the switch, Go `backend/`, Isar models and the duplicate web datastore are removed, and `next/` moves to the repository root.
- Large tracked binaries (design zip, workbooks) and the copied AI-tool skill folders are cleaned up in a separate housekeeping step. The user decides what to keep.
