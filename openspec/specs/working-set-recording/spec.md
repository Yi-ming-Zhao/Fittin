## Purpose

Keep warm-up guidance separate from recorded work without rewriting completed history.

## Requirements

### Requirement: Warm-ups are not log entries
New sessions MUST NOT ask the user to record warm-ups or save them as performed work. Warm-up guidance MAY remain in plan details. Existing completed history MUST NOT be destructively rewritten.

#### Scenario: Workout with mixed set roles
- **WHEN** a workout has three warm-ups followed by three work sets
- **THEN** the logger requires three entries and the resulting exercise log contains only those three work sets.
