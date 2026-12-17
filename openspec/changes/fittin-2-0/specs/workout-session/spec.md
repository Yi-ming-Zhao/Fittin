## ADDED Requirements

### Requirement: A workout never depends on the plan to survive
The app SHALL keep an unfinished workout until the lifter finishes or discards it, whatever happens to the plan, the account or the app.

#### Scenario: Plan changes during a workout
- **WHEN** sync, another device or an edit changes the plan while a workout is open
- **THEN** every recorded set is still there and the workout can be finished

#### Scenario: Process killed
- **WHEN** the app is killed after any action in a workout
- **THEN** the next start shows the workout with that action applied

#### Scenario: Discard
- **WHEN** the lifter discards a workout
- **THEN** it can be restored for 30 days

### Requirement: The workout can differ from the plan
The lifter SHALL be able to add, remove, move, swap and group exercises and sets during a workout.

#### Scenario: Swap to a bodyweight exercise
- **WHEN** a loaded exercise is swapped for a bodyweight one
- **THEN** the workout finishes normally and the planned lift keeps its progress

#### Scenario: Weight of one set
- **WHEN** the lifter changes the weight of a top set
- **THEN** the back-off sets keep their own weights unless the lifter asks for the change

### Requirement: Repeated taps do nothing extra
Each action SHALL be applied once, even if it arrives twice.

#### Scenario: Double tap on complete
- **WHEN** the same complete action arrives twice
- **THEN** one set is completed, and it can be undone
