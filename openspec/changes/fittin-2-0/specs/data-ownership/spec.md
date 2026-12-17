## ADDED Requirements

### Requirement: Full export and restore
The lifter SHALL be able to export all data to an open file format, without an account, and restore it.

#### Scenario: Restore on a new device
- **WHEN** an export is restored on an empty installation
- **THEN** every workout, set, program, body entry and setting equals the original

#### Scenario: Damaged file
- **WHEN** an export file is damaged
- **THEN** nothing is changed and the app names the damaged part

### Requirement: Automatic local backups
The app SHALL keep recent local backups, made after workouts and before every storage upgrade.

#### Scenario: Failed upgrade
- **WHEN** a storage upgrade fails
- **THEN** the data from before the upgrade is still usable

### Requirement: One bad record stays alone
An unreadable record SHALL be set aside and reported, without hiding any other record.

#### Scenario: Unreadable workout
- **WHEN** one of 500 workouts cannot be read
- **THEN** 499 are shown and the app offers to export the damaged one
