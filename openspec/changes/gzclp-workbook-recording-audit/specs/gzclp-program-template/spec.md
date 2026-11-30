## MODIFIED Requirements

### Requirement: Training-Max-Driven GZCLP Activation
The four-day workbook template MUST derive initial T1 loads from 85% of current five-rep max, not from a single-rep maximum. Main T2 loads SHALL use the workbook percentage of the T1 starter. Independent accessories MUST NOT borrow a main lift max.

#### Scenario: User starts GZCLP from scratch
- **WHEN** the user enters a 100 kg bench five-rep maximum
- **THEN** the initial T1 bench prescription is 85 kg, and its main T2 using 70% rounds to 60 kg at 2.5 kg resolution.

## ADDED Requirements

### Requirement: Four-day workbook progression
The built-in plan SHALL use the selected workbook tier schemes, prescribed increments, base-volume thresholds, final-set threshold and terminal retest/reset behavior.

#### Scenario: Modified third tier
- **WHEN** a T3 athlete reaches 18 on the final set of the four-by-twelve scheme
- **THEN** its next working load increases by 5 kg, while a final set of 17 retains the weight.
