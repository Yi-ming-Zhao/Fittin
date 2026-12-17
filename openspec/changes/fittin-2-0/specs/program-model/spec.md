## ADDED Requirements

### Requirement: Programs have blocks and an end
A program SHALL consist of blocks, weeks and days, and SHALL say what happens after its last week.

#### Scenario: Last week completed
- **WHEN** the last workout of a program is finished
- **THEN** the app shows a block review and does not repeat the last week by itself

### Requirement: Powerlifting prescriptions
The program model SHALL express percentages of a training max, RPE targets, a top set followed by back-offs, rep ranges, AMRAP sets, deload weeks and loads based on a parent lift.

#### Scenario: Back-offs follow the day
- **WHEN** a slot says one single at RPE 8, then 4 sets of 3 at 10% less, and the single was 200 kg
- **THEN** the back-offs are suggested at 180 kg

#### Scenario: Training max goes up
- **WHEN** a program raises the training max after a cycle and the cycle is completed
- **THEN** the new training max is proposed with the reason, and used once accepted

### Requirement: Text form equals the grid
Any set group that can be typed SHALL be shown in the grid, and the other way round, without loss.

#### Scenario: Round trip
- **WHEN** a valid set group is written as text and read again
- **THEN** it is equal to the original
