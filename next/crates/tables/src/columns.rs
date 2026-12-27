use fittin_core::WeightUnit;

/// What a column holds.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Field {
    Date,
    /// The time of day, when it is not in the same cell as the date.
    Time,
    /// What the workout was called.
    Workout,
    /// The id of the workout in the app that wrote the table.
    WorkoutId,
    Exercise,
    ExerciseId,
    Weight,
    Unit,
    Reps,
    /// In place of reps, for a set that is held for a time.
    Seconds,
    /// How many sets the row stands for.
    Sets,
    /// Which set of the exercise it is, from 1.
    Set,
    Rpe,
    /// Reps in reserve.
    Left,
    Note,
    Status,
    /// Warm-up or work.
    Role,
    Setup,
    /// The seconds between the sets of a plan.
    Rest,
}

impl Field {
    pub const ALL: [Self; 19] = [
        Self::Date,
        Self::Time,
        Self::Workout,
        Self::WorkoutId,
        Self::Exercise,
        Self::ExerciseId,
        Self::Weight,
        Self::Unit,
        Self::Reps,
        Self::Seconds,
        Self::Sets,
        Self::Set,
        Self::Rpe,
        Self::Left,
        Self::Note,
        Self::Status,
        Self::Role,
        Self::Setup,
        Self::Rest,
    ];

    /// Without these a row says nothing.
    pub const REQUIRED: [Self; 4] = [Self::Date, Self::Exercise, Self::Weight, Self::Reps];

    /// What such a column is called, in small letters.
    fn headers(self) -> &'static [&'static str] {
        match self {
            Self::Date => &["date", "datetime", "completed_at", "日期", "训练日期"],
            Self::Time => &["time", "时间"],
            Self::Workout => &["session", "workout", "workout_name", "训练日", "场次", "训练名称"],
            Self::WorkoutId => &["log_id", "session_id", "训练编号"],
            Self::Exercise => &["exercise", "exercise_name", "动作", "动作名称"],
            Self::ExerciseId => &["exercise_id"],
            Self::Weight => &["actual_kg", "weight", "重量"],
            Self::Unit => &["unit", "单位"],
            Self::Reps => &["actual_reps", "reps", "次数", "实际次数"],
            Self::Seconds => &["seconds", "秒"],
            Self::Sets => &["sets", "组数"],
            Self::Set => &["set", "组序", "第几组"],
            Self::Rpe => &["reported_rpe", "rpe", "用力程度"],
            Self::Left => &["rir", "剩余次数"],
            Self::Note => &["note", "notes", "备注"],
            Self::Status => &["status", "状态"],
            Self::Role => &["role", "kind", "组型"],
            Self::Setup => &["equipment", "器械"],
            Self::Rest => &["rest", "rest_seconds", "休息"],
        }
    }

    fn is_called(self, header: &str) -> bool {
        self.headers().contains(&normal(header).as_str())
            || self == Self::Weight && header_unit(header).is_some()
    }
}

/// Small letters, and no spaces around.
pub(crate) fn normal(text: &str) -> String {
    text.trim_matches(|c: char| c.is_whitespace() || c == '\u{feff}').to_lowercase()
}

pub(crate) fn unit(text: &str) -> Option<WeightUnit> {
    match normal(text).as_str() {
        "kg" | "kgs" | "公斤" | "千克" => Some(WeightUnit::Kg),
        "lb" | "lbs" | "磅" => Some(WeightUnit::Lbs),
        _ => None,
    }
}

/// The unit in the header of a weight column: `kg`, `Weight (lb)`, `重量（公斤）`,
/// `actual_kg`. A target weight, or a setting of a machine with "kg" in it, is no weight that
/// was lifted, so nothing else is taken for one.
pub fn header_unit(header: &str) -> Option<WeightUnit> {
    let header = normal(header);
    if header == "actual_kg" {
        return Some(WeightUnit::Kg);
    }
    const NAMES: [&str; 6] = ["actual weight", "weight", "load", "实际重量", "实做重量", "重量"];
    let rest = NAMES.iter().find_map(|name| header.strip_prefix(name)).unwrap_or(&header);
    let around = |c: char| c.is_whitespace() || "_:()（）[]".contains(c);
    unit(rest.trim_matches(around))
}

/// Which column holds what, by its place from 0.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct Columns(Vec<(Field, usize)>);

impl Columns {
    /// The columns as the header names them, with the `chosen` ones in place of the guesses.
    /// Of two that could be the same thing none is taken.
    pub fn of(header: &[String], chosen: &[(Field, usize)]) -> Self {
        let found = Field::ALL.into_iter().filter_map(|field| {
            if let Some((_, column)) = chosen.iter().find(|(known, _)| *known == field) {
                return (*column < header.len()).then_some((field, *column));
            }
            let mut called = (0..header.len()).filter(|at| field.is_called(&header[*at]));
            let first = called.next()?;
            called.next().is_none().then_some((field, first))
        });
        let mut found: Vec<(Field, usize)> = found.collect();
        // One column with both is often called only "time".
        if found.iter().all(|(field, _)| *field != Field::Date)
            && let Some(time) = found.iter_mut().find(|(field, _)| *field == Field::Time)
        {
            time.0 = Field::Date;
        }
        Self(found)
    }

    pub fn get(&self, field: Field) -> Option<usize> {
        self.0.iter().find(|(known, _)| *known == field).map(|(_, column)| *column)
    }

    pub fn iter(&self) -> impl Iterator<Item = (Field, usize)> {
        self.0.iter().copied()
    }

    /// What the row has in this column.
    pub(crate) fn cell<'c>(&self, cells: &'c [String], field: Field) -> &'c str {
        self.get(field).and_then(|at| cells.get(at)).map_or("", |cell| cell.trim())
    }

    /// What is missing that every row of old workouts needs.
    pub fn missing(&self) -> Vec<Field> {
        self.missing_of(&Field::REQUIRED)
    }

    /// What is missing that every row needs, or is in the same column as something else that
    /// every row needs. Seconds can stand in place of reps.
    pub(crate) fn missing_of(&self, required: &[Field]) -> Vec<Field> {
        let at = |field: &Field| match field {
            Field::Reps => self.get(Field::Reps).or(self.get(Field::Seconds)),
            other => self.get(*other),
        };
        let twice =
            |field: &Field| required.iter().any(|other| other != field && at(other) == at(field));
        let missing = |field: &Field| at(field).is_none() || twice(field);
        required.iter().copied().filter(missing).collect()
    }
}
