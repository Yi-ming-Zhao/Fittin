## ADDED Requirements

### Requirement: Order comes from arrival at the server
Changes SHALL be delivered in the order the server received them, whatever date they carry.

#### Scenario: Late upload
- **WHEN** Monday's workout is uploaded on Wednesday, after another device received Tuesday's
- **THEN** that device receives Monday's workout on its next sync

#### Scenario: Wrong device clock
- **WHEN** a device with a clock one year ahead uploads a workout
- **THEN** all devices keep receiving later changes

### Requirement: Failures are isolated
A failed upload SHALL NOT delay other uploads.

#### Scenario: Photo rejected
- **WHEN** the server rejects a photo
- **THEN** all waiting workouts are uploaded and only the photo is reported

### Requirement: Nothing is overwritten silently
If two devices changed the same set, the app SHALL keep both versions until the lifter chooses.

#### Scenario: Same set edited twice
- **WHEN** two offline devices change the weight of the same set
- **THEN** both values are shown with device and time, and everything else merges by itself
