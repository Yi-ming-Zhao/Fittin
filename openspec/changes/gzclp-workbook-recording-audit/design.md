## Context
Use the actual Start and 4D Week 1–12 sheets; the repository's old inspection script names a nonexistent sheet. Recorded example reps and personal overrides are not universal strength prescriptions.

## Goals / Non-Goals
Implement the saved four-day configuration, preserve historic logs, and verify all app areas before Android publication. Do not silently recalculate an in-progress session or copy someone else's squat max.

## Decisions
- Ask specifically for measured 5RM on activation/restart; where offering a 1RM estimate distinguish it explicitly. Keep the input basis on the plan, not a global strength convention.
- T1 starts at 85% of 5RM; main T2 at 70% of its T1 starting weight, independent accessories have their own starting load. Compare progression against sheet volume and AMRAP formulas rather than the generic all-sets-success rule.
- Preserve set IDs when excluding warm-ups, including on legacy draft restoration. Keep guidance separate from logging.
- Audit routes and code modules with a coverage ledger: distinguish inspected, exercised and not yet checked. Release after regression tests, signed upgrade and public update discovery.

## Risks / Trade-offs
Legacy instance weights have ambiguous provenance. Preserve trained loads, user overrides and historical logs; do not reinterpret old inputs as five-rep measurements.
