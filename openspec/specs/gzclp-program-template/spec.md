## Purpose

Define the built-in GZCLP template, its training-max-driven activation flow, and the progression metadata needed to run the program correctly.

## Requirements

### Requirement: Training-Max-Driven GZCLP Activation
The four-day workbook template MUST derive initial T1 loads from 85% of the user's current five-rep maximum, not a single-rep maximum or seeded working weight. Main T2 loads SHALL use the workbook percentage of the T1 starter. Independent accessories MUST NOT borrow a main lift max.

#### Scenario: User starts GZCLP from scratch
- **WHEN** the user creates the first GZCLP instance with a bench five-rep maximum of 100 kg
- **THEN** its T1 bench starts at 85 kg, and its main T2 using 70% rounds to 60 kg at 2.5 kg resolution.

### Requirement: Four-day workbook progression
The built-in plan SHALL use the selected workbook tier schemes, prescribed increments, base-volume thresholds, final-set threshold and terminal retest/reset behavior.

#### Scenario: Modified third tier
- **WHEN** a T3 athlete reaches 18 on the final set of the four-by-twelve scheme
- **THEN** its next working load increases by 5 kg, while a final set of 17 retains the weight.

### Requirement: Built-in GZCLP 4-Day Template
The system MUST ship with a built-in GZCLP 4-day template derived from the checked-in workbook `2.0_GZCLP 4-Day 12-Week.xlsx`, using the populated Day 1 to Day 4 exercise lineup and tier structure from that file, and it MUST treat those workouts as a training-max-driven linear plan rather than a fixed-weight seed.

#### Scenario: Seed template on empty database
- **WHEN** the app boots with no saved training templates
- **THEN** it creates a default GZCLP template that includes the populated exercises from the workbook for Day 1 through Day 4 instead of the single-exercise squat demo
- **AND** the seeded template stores engine metadata needed to derive runtime loads from user-entered training max values.

#### Scenario: User customizes the built-in template
- **WHEN** a user opens the built-in GZCLP template in the plan editor and saves changes
- **THEN** the app preserves the original seeded source template and saves the edited result as a user-owned template document that can be started separately.

### Requirement: Tier-specific Progression Metadata
The system MUST encode the progression metadata needed to reproduce GZCLP's linear tier behavior, including training-max-derived starting prescriptions, tier-specific increments, stage changes for T1 lifts, and reset behavior after repeated failure.

#### Scenario: Bench failure advances the T1 stage
- **WHEN** the seeded Day 2 Bench main lift is logged below target reps while on its entry T1 stage
- **THEN** the next scheduled Bench state keeps the same underlying load state or applies the configured fallback and advances to its configured next T1 stage instead of inventing a periodized week change.

#### Scenario: Squat success increases the next load
- **WHEN** the seeded Day 1 Squat main lift is logged at or above target reps for all prescribed work sets
- **THEN** the next scheduled Squat state increases the working prescription by the configured lower-body increment for the next encounter of that lift.
