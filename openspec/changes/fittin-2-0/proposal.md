## Why

The audit of 1.6.0 (`docs/audit-1.6.0.md`) found that a serious lifter cannot rely on the app yet. Most of the harm comes from three designs, not from single mistakes:

- A workout in progress must match the regenerated plan exactly, or it is deleted.
- Program progress is stored and overwritten, instead of being calculated from what was lifted.
- Sync decides what is new from the time of training, not the time of arrival.

`rust-core-rewrite` moves 1.x to Rust unchanged. Copying these designs faithfully would copy the bugs, so 2.0 changes them.

## What Changes

Promise: **never lose a set, never invent a number, always explain a load.**

- The workout becomes its own record. The plan only suggests it.
- Program state is calculated: starting checkpoint + completed workouts + manual changes.
- A typed program model for powerlifting: blocks, weeks, top sets with back-offs, rep ranges, RPE, training-max rules.
- Loads are rounded once, to something the chosen gym can load.
- Analysis separates actual from estimated, and recorded RPE from assumed RPE.
- Full export and restore, automatic local backups, and history import.
- A new interface built around the gym screen.
- Every 1.x feature ships in 2.0.0: cardio GPS, agent, themes, photos, set videos, sharing.

**Replaces in `rust-core-rewrite/design.md`:**
- the non-goal "No visual redesign";
- the non-goal "No change to the training methods themselves". Each intended difference from 1.x is now listed and tested.

Its crate map, dependency rules, bridge contract, server and migration design still apply.

## Scope

- **First athlete:** a powerlifter who trains with RPE and percentages. Olympic and bodybuilding work is supported, not the focus.
- **From 1.7.1:** reuse the logic of the gym rack, history and plan import, annual schedule, training archive, set videos, drop sets, outcomes and notes. Its screens are not ported.
- **Out of scope:** coach and competition features.
