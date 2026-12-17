## ADDED Requirements

### Requirement: Progress is calculated
Program state SHALL be a pure function of its starting checkpoint, the completed workouts and the lifter's manual changes.

#### Scenario: Same input
- **WHEN** state is rebuilt from the same workouts and changes, on any device
- **THEN** the result is identical

#### Scenario: Old workout corrected
- **WHEN** the lifter corrects a set from three weeks ago
- **THEN** the app shows which coming loads would change and applies them only if accepted

### Requirement: Rules judge what was lifted
Progression rules SHALL use the performed weight, reps and recorded RPE.

#### Scenario: Lighter than planned
- **WHEN** 100 kg was planned and all reps were done with 80 kg
- **THEN** the planned load does not go up

#### Scenario: Skipped exercise
- **WHEN** an exercise was skipped
- **THEN** its progress stays the same

### Requirement: Upgrades do not change loads
A 1.x plan in progress SHALL continue with the same next workout and loads, except for the listed intended differences.

#### Scenario: Upgrade in week 5
- **WHEN** a 1.x plan in week 5 is imported
- **THEN** the next workout is the one 1.x would have shown, and each different load names its audit number
