## ADDED Requirements

### Requirement: Single home for business rules
Every training, validation, storage and sync rule SHALL be implemented once, in the Rust core, and used by both the app and the server.

#### Scenario: Server validates with the shared rules
- **WHEN** the server receives a synchronized plan, workout log, body metric, cardio activity or user content document
- **THEN** it validates the document with the same Rust validation used by the app before storing it

#### Scenario: No rules in the Flutter layer
- **WHEN** a Flutter feature needs a computed value such as a load, an e1RM or a next workout
- **THEN** it obtains the value from the core bridge and does not compute it in Dart

### Requirement: Enforced module boundaries
The codebase SHALL declare allowed dependencies between crates and between Flutter features, and CI SHALL reject changes that break them.

#### Scenario: Forbidden crate dependency
- **WHEN** a change makes a domain crate depend on the storage crate, or the server crate depend on the device storage crate
- **THEN** the boundary check fails in CI and names the forbidden edge

#### Scenario: Feature imports another feature
- **WHEN** a Flutter feature imports a file from another feature folder
- **THEN** the boundary check fails and the import must go through the router or the bridge

### Requirement: Typed training configuration
Plan templates and program progress SHALL be decoded into typed values. Unknown legacy fields SHALL be preserved on round trip.

#### Scenario: Legacy template round trip
- **WHEN** any built-in or user template in the 1.x JSON format is decoded and encoded again
- **THEN** all fields, including ones the core does not use, are present in the output with equal values

#### Scenario: Invalid rule value
- **WHEN** a template contains an unknown progression action or condition
- **THEN** decoding reports a validation error naming the stage and rule instead of ignoring it at runtime

### Requirement: Engine parity before switch
The Rust engine SHALL reproduce the 1.x engine results for every built-in template before the new app replaces the old one.

#### Scenario: Golden comparison
- **WHEN** CI runs the 1.x Dart engine and the Rust engine on the same synthetic session outcomes
- **THEN** next workout, stage, base weight, training max and generated set targets are equal for every step

### Requirement: Same storage and sync on every platform
The app SHALL use one storage and one sync implementation on Android, iOS, desktop and web.

#### Scenario: Web uses the shared store
- **WHEN** the web build saves a workout
- **THEN** it is written by the same Rust store code as native builds and persists across reloads

### Requirement: Lossless data migration
Existing server data and device data SHALL move to the new system without loss and without password resets.

#### Scenario: Server dry run
- **WHEN** the migration tool runs in dry-run mode against a v1 database
- **THEN** it reports counts per kind and every row it would reject with a reason, and changes nothing

#### Scenario: Existing password
- **WHEN** a v1 user signs in to the new server with their existing password
- **THEN** sign-in succeeds and the stored hash is upgraded
