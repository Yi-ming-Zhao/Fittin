## ADDED Requirements

### Requirement: One rounding to a loadable weight
The app SHALL round a suggested load once, to a weight that the selected gym can build.

#### Scenario: Limited plates
- **WHEN** the exact load is 101.3 kg and the smallest pair of plates is 1.25 kg
- **THEN** the suggestion is 100 or 102.5 kg, whichever is nearer, and the plates shown add up to it

### Requirement: Units are never mixed
A weight SHALL keep the unit it was entered in, and conversion SHALL NOT change the recorded value.

#### Scenario: Start weight in pounds
- **WHEN** a plan starts at 225 lb
- **THEN** the suggestion is 225 lb, or the nearest loadable weight in a kg gym

### Requirement: Loads explain themselves
Every suggested load SHALL show how it was calculated.

#### Scenario: Percentage
- **WHEN** the lifter opens the details of a suggested 185 kg
- **THEN** the app shows the percentage, the max, the exact result and the rounding
