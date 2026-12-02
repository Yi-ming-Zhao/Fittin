## ADDED Requirements
### Requirement: Personal gym workflow
The app SHALL distinguish prescriptions from observations, record offline, restore the active set and rest, and present a tap alternative to each recording gesture.
#### Scenario: Unreported effort
- **WHEN** a user confirms a prescribed set without reporting effort
- **THEN** the actual effort remains absent after reopening history.
### Requirement: Personal authoring and ownership
The app SHALL support gym-specific loads, versioned prescriptions, editable plans and portable personal histories without duplicate imports.
#### Scenario: Changing equipment
- **WHEN** a different implement is selected
- **THEN** incompatible weights are not carried over silently.
### Requirement: Inspectable equipment and consistent loading
The current set and its weight tools SHALL use the same loading result for the bar, both plate stacks and the selected collar pair. A fixed dumbbell SHALL have its own model and SHALL NOT offer barbell loading controls.
#### Scenario: Switching collars for a 120 kg barbell
- **WHEN** the athlete switches a 20 kg bar from uncounted spring clips to collars weighing 2.5 kg each with sufficient plates in stock
- **THEN** the model and instructions change from 50 kg to 47.5 kg of plates on each side, while the total remains 120 kg, and the athlete can inspect either collar design.
### Requirement: Private review
The app SHALL link personal training trends and optional locally recorded videos to their source sets.
#### Scenario: Offline review
- **WHEN** the athlete opens a locally stored set video with networking disabled
- **THEN** replay remains available and no media is uploaded.
#### Scenario: Moving recorded history to a new device
- **WHEN** the athlete explicitly exports strength history with local clips and restores it to a new profile
- **THEN** original videos and annotations are bound to their corresponding sets, changed histories and existing media are not overwritten, and repeating the restore does not create duplicates.
#### Scenario: Comparing reported effort
- **WHEN** a selected period contains performed sets with no reported effort
- **THEN** the report shows effort coverage and never treats an unknown rating as a measured low rating.
### Requirement: Personal plan tables and continuation segments
The app SHALL distinguish planned and performed continuations while keeping the parent as one work set. Import SHALL allow selecting a visible worksheet, interpreting explicit weight units and reviewing bounded edits.
#### Scenario: Logging a drop set
- **WHEN** an athlete records 30 kg for six reps followed by 22.5 kg for eight and 15 kg for twelve
- **THEN** history shows all three actual segments, one formal set and 540 kg of total volume; unreported planned segments do not contribute.
