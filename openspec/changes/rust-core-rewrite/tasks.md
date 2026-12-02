## M0 · Foundations

- [x] 0.1 Proposal, design and the `core-architecture` spec for the rewrite.
- [x] 0.2 Rust workspace in `next/` with pinned toolchain, format and lint settings.
- [x] 0.3 `tools/check_boundaries.py`: allowed crate dependency edges (and, later, Dart feature imports), run in CI.
- [x] 0.4 `fittin-core`: units, load rounding, RPE table, e1RM formulas, plate solver, with property tests.
- [x] 0.5 `fittin-plan`: typed templates with lenient legacy decoding. Every built-in template in `assets/plans/` parses, validates and round-trips without losing fields.
- [x] 0.6 `fittin-engine`: linear and periodized engines, the rule engine and the schedule token, with unit tests ported from `test/domain/program_engine_test.dart`.
- [x] 0.7 `fittin-store`: connection setup, numbered migrations, first tables, migration tests.
- [x] 0.8 CI workflow `next-rust.yml`: fmt, clippy, tests and the boundary check on pushes to rewrite branches.

## M1 · Engine parity

- [ ] 1.1 `tool/capture_engine_goldens.dart`: runs the current Dart engine over each built-in template with synthetic outcomes and writes golden JSON (synthetic data only).
- [ ] 1.2 CI job: capture goldens with Flutter, then the Rust parity test compares them.
- [ ] 1.3 Port microcycle reorder and skip, starting-load estimation and training-max setup. (Retest weeks and top-set back-off were ported in M0.)
- [ ] 1.4 Opt-in GZCLP workbook replay test (runs only when the private workbook is present).

## M2 · Session, history, store

- [ ] 2.1 `fittin-session` state machine with exactly-once commands and draft snapshots.
- [ ] 2.2 `fittin-history`: log editing with a bounded progression rewrite, and free training.
- [ ] 2.3 Store repositories for every aggregate, with precomputed per-set e1RM and volume.

## S1 · Bridge and web storage spike

- [ ] S1.1 flutter_rust_bridge demo on Android, desktop and web.
- [ ] S1.2 `rusqlite` on wasm with OPFS (and IndexedDB fallback). Measure startup and write latency.

## M3 · Sync and server

- [ ] 3.1 `fittin-sync-protocol` wire types and merge rules per entity kind.
- [ ] 3.2 `fittin-sync` client driver (outbox, pull/merge/push).
- [ ] 3.3 `fittin-server`: auth (bcrypt verify, argon2 rehash), sync v2, media, relays, and the v1 compatibility endpoints.
- [ ] 3.4 Multi-device convergence simulation against PostgreSQL in CI.
- [ ] 3.5 `fittin-migrate pg-v1` with dry-run report.

## M4–M6 · App features

- [ ] 4.1 Flutter shell, router, design system, l10n (ARB) and fake bridge for widget tests.
- [ ] 4.2 Today, session logger (card and traditional modes), history.
- [ ] 5.1 Plans library, editor, progress and analytics, PR dashboard, body, exercise library, profile, sharing (QR, JSON).
- [ ] 6.1 Cardio recording and import, media (photos, set videos), agent.

## M7 · Switch

- [ ] 7.1 1.8 release that writes the legacy snapshot.
- [ ] 7.2 2.0 first-start snapshot import.
- [ ] 7.3 `next/PARITY.md` fully checked, beta, release, move `next/` to the root, remove 1.x code.
