## ADDED Requirements

### Requirement: Actual and estimated stay apart
The app SHALL show actual and estimated maxes separately and SHALL NOT estimate from a completed single without recorded RPE.

#### Scenario: Single without RPE
- **WHEN** a 200 kg single is logged without RPE
- **THEN** the actual max is 200 kg and no higher estimate is shown

### Requirement: No invented effort
RPE SHALL be used only if the lifter recorded it.

#### Scenario: Blank RPE
- **WHEN** a set with target RPE 8 is completed with no RPE entered
- **THEN** it is stored without RPE

#### Scenario: Imported from 1.x
- **WHEN** an imported RPE equals the target RPE
- **THEN** it is marked uncertain and not used for estimates

### Requirement: One PR per session and lift
The app SHALL compare the best set of a session with all earlier history of the same variation and rep count.

#### Scenario: Ramping singles
- **WHEN** a session has singles at 180, 190 and 200 kg and the old best was 175 kg
- **THEN** one PR of 200 kg is recorded

#### Scenario: First session
- **WHEN** a variation is trained for the first time
- **THEN** it sets a baseline and no PR is recorded

### Requirement: Numbers open their sets
Every number in analysis SHALL lead to the sets it was calculated from.

#### Scenario: Weekly sets
- **WHEN** the lifter taps "14 hard sets" for a muscle
- **THEN** the list shows those sets, with half sets marked
