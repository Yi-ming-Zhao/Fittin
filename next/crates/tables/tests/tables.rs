//! Workouts from tables: cells, columns, dates, units and everything that is refused.

use fittin_core::{Rpe, Weight, WeightUnit};
use fittin_tables::{
    Amount, Columns, DateOrder, Field, Issue, LocalTime, MAX_PLAN_ROWS, NotADate, Options,
    PlanAmount, PlanDay, PlanRow, Status, Table, TableWorkout, Unclosed, Wrong, cells, header_unit,
    read, read_date, read_plan, read_time,
};

fn table(text: &str) -> Table {
    Table { rows: cells(text).unwrap(), from_1904: false }
}

fn workouts(text: &str) -> Vec<TableWorkout> {
    read(&table(text), &Options::default()).unwrap()
}

fn issues(text: &str) -> Vec<(usize, Wrong)> {
    let issues = read(&table(text), &Options::default()).unwrap_err();
    issues.into_iter().map(|Issue { row, wrong }| (row, wrong)).collect()
}

fn kg(value: f64) -> Weight {
    Weight::kg(value).unwrap()
}

/// Days from 1970 to 2025-03-01.
const MARCH: i64 = 20_148;
const HOUR: i64 = 3_600_000;

fn day(day: i64) -> LocalTime {
    LocalTime { day, time: None, offset: None }
}

#[test]
fn text_is_taken_apart_into_cells() {
    let rows = |text: &str| cells(text).unwrap();
    assert_eq!(rows("a, b ,c\r\n1,,3\n"), [["a", "b", "c"], ["1", "", "3"]]);
    assert_eq!(rows("\u{feff}a\tb,c\n1\t2"), [["a", "b,c"], ["1", "2"]]);
    assert_eq!(rows("\"a, \"\"b\"\"\",\"c\nd\"\n\n , \n1,2"), [["a, \"b\"", "c\nd"], ["1", "2"]]);
    assert_eq!(rows(""), Vec::<Vec<String>>::new());
    assert_eq!(cells("a,\"b\nc,d"), Err(Unclosed));
}

#[test]
fn a_column_is_found_by_its_header_or_chosen() {
    let header = |names: &[&str]| -> Vec<String> { names.iter().map(|n| n.to_string()).collect() };
    let of = |names: &[&str], chosen: &[(Field, usize)]| Columns::of(&header(names), chosen);
    let found = of(&["日期", " Exercise ", "Weight (KG)", "REPS", "备注"], &[]);
    let all: Vec<_> = found.iter().collect();
    assert_eq!(
        all,
        [
            (Field::Date, 0),
            (Field::Exercise, 1),
            (Field::Weight, 2),
            (Field::Reps, 3),
            (Field::Note, 4)
        ]
    );
    assert_eq!(found.missing(), []);
    // The time has a column of its own, or one column has both.
    let both = of(&["date", "time", "exercise"], &[]);
    assert_eq!((both.get(Field::Date), both.get(Field::Time)), (Some(0), Some(1)));
    let one = of(&["动作", "时间"], &[]);
    assert_eq!((one.get(Field::Date), one.get(Field::Time)), (Some(1), None));
    // A target is not what was lifted.
    let names = ["date", "exercise", "target kg", "reps"];
    assert_eq!(of(&names, &[]).missing(), [Field::Weight]);
    assert_eq!(of(&names, &[(Field::Weight, 2)]).missing(), []);
    assert_eq!(of(&names, &[(Field::Weight, 4)]).missing(), [Field::Weight]);
    // Two that could be it: the lifter says which one.
    let names = ["date", "exercise", "kg", "weight", "reps"];
    assert_eq!(of(&names, &[]).missing(), [Field::Weight]);
    assert_eq!(of(&names, &[(Field::Weight, 3)]).get(Field::Weight), Some(3));
    // One column cannot be two things that every row needs.
    let twice = of(&["date", "exercise", "kg", "reps"], &[(Field::Weight, 3)]);
    assert_eq!(twice.missing(), [Field::Weight, Field::Reps]);
}

#[test]
fn a_header_says_the_unit_when_it_is_about_a_weight() {
    let kilograms = [
        "kg",
        "KGS",
        "公斤",
        "千克",
        "weight (kg)",
        "Weight_kg",
        "重量（公斤）",
        "actual_kg",
        "Load: kg",
    ];
    for header in kilograms {
        assert_eq!(header_unit(header), Some(WeightUnit::Kg), "{header}");
    }
    for header in ["lb", "lbs", "磅", "Actual Weight [lbs]", "重量 磅"] {
        assert_eq!(header_unit(header), Some(WeightUnit::Lbs), "{header}");
    }
    for header in ["weight", "target kg", "kg plates", "bodyweight kg", ""] {
        assert_eq!(header_unit(header), None, "{header}");
    }
}

#[test]
fn a_date_is_read_in_the_ways_people_and_spreadsheets_write_it() {
    let read = |text: &str| read_date(text, DateOrder::YearFirst, false);
    for text in ["2025-03-01", "2025/3/1", "2025.03.01", "2025年3月1日", " 2025-03-01 "] {
        assert_eq!(read(text), Ok(day(MARCH)), "{text}");
    }
    let at = |time: i64, offset| Ok(LocalTime { day: MARCH, time: Some(time), offset });
    assert_eq!(read("2025-03-01 18:30"), at(37 * HOUR / 2, None));
    assert_eq!(read("2025年3月1日18:30"), at(37 * HOUR / 2, None));
    assert_eq!(read("2025-03-01T00:00:00"), at(0, None));
    assert_eq!(read("2025-03-01T08:00:01.250Z"), at(8 * HOUR + 1250, Some(0)));
    assert_eq!(read("2025-03-01T08:00:00.123456+09:00"), at(8 * HOUR + 123, Some(540)));
    assert_eq!(read("2025-03-01T08:00-0330"), at(8 * HOUR, Some(-210)));
    // The calendar, before and after 1970.
    for (text, expected) in [
        ("1970-01-01", 0),
        ("1969-12-31", -1),
        ("2000-02-29", 11_016),
        ("2024-12-31", 20_088),
        ("1900-01-01", -25_567),
        ("2200-12-31", 84_370),
    ] {
        assert_eq!(read(text), Ok(day(expected)), "{text}");
    }
    for text in [
        "",
        "yesterday",
        "2025-02-29",
        "1900-02-29",
        "2025-04-31",
        "2025-13-01",
        "2025-00-10",
        "2025-03-00",
        "1899-12-31",
        "2201-01-01",
        "2025-03",
        "2025-03-01-02",
        "2025-003-01",
        "25-03-2025x",
        "2025-03-01 24:00",
        "2025-03-01 10:60",
        "2025-03-01 018:30",
        "2025-03-01 10:10:60",
        "2025-03-01 10",
        "2025-03-01 1a:00",
        "2025-03-01 10:00+9",
        "2025-03-01 10:00+ab:cd",
        "2025-03-01 10:00:00.x",
        "+2025-03-01",
    ] {
        assert_eq!(read(text), Err(NotADate), "{text:?}");
    }
}

#[test]
fn a_date_that_can_be_read_in_two_ways_needs_the_lifters_word() {
    let read = |text: &str, order| read_date(text, order, false);
    let (first_of_march, third_of_january) = (Ok(day(MARCH)), Ok(day(MARCH - 57)));
    assert_eq!(read("01/03/2025", DateOrder::YearFirst), Err(NotADate));
    assert_eq!(read("01/03/2025", DateOrder::DayFirst), first_of_march);
    assert_eq!(read("01/03/2025", DateOrder::MonthFirst), third_of_january);
    // The year first is always clear, and so is a day above 12.
    assert_eq!(read("2025-03-01", DateOrder::MonthFirst), first_of_march);
    assert_eq!(read("31/3/2025", DateOrder::YearFirst), Ok(day(MARCH + 30)));
    assert_eq!(read("3/31/2025", DateOrder::YearFirst), Ok(day(MARCH + 30)));
    assert_eq!(read("12/12/2025", DateOrder::YearFirst), Err(NotADate));
    assert_eq!(read("31/3/2025", DateOrder::MonthFirst), Err(NotADate));
    assert_eq!(read("01/03/25", DateOrder::DayFirst), Err(NotADate));
}

#[test]
fn a_spreadsheet_has_dates_as_numbers() {
    let number = |text: &str| read_date(text, DateOrder::YearFirst, false);
    assert_eq!(number("45717"), Ok(day(MARCH)));
    let evening = LocalTime { day: MARCH, time: Some(18 * HOUR), offset: None };
    assert_eq!(number("45717.75"), Ok(evening));
    // 1900 has no 29th of February, whatever the spreadsheet thinks.
    assert_eq!(number("1"), Ok(day(-25_567)));
    assert_eq!(number("59"), Ok(day(-25_509)));
    assert_eq!(number("60"), Err(NotADate));
    assert_eq!(number("61"), Ok(day(-25_508)));
    for text in ["0", "0.5", "-5", "100000", "NaN", "inf"] {
        assert_eq!(number(text), Err(NotADate), "{text}");
    }
    let mac = |text: &str| read_date(text, DateOrder::YearFirst, true);
    assert_eq!(mac("44255"), Ok(day(MARCH)));
    assert_eq!(mac("60"), Ok(day(-24_107 + 60)));
}

#[test]
fn rows_become_workouts_with_their_exercises_and_sets() {
    let found = workouts(
        "date,workout,exercise,set,kg,reps,rpe,rir,note,status,role,equipment\n\
         2025-03-01,Legs,Squat,1,60,5,,,,,warmup,\n\
         2025-03-01,Legs,Squat,3,\"102,5\",5,8.5,,slow,done,,\n\
         2025-03-01,Legs,Squat,2,100,5,8,2,,完成,working,Rack 2\n\
         2025-03-01,Push,Bench,,80,8,0,,,skipped,,\n\
         2025-03-02,,深蹲,,100,0,,,,pending,,\n\
         2025-03-01,Legs,Leg Curl,,40,12,,,,,,\n",
    );
    let shape: Vec<(i64, &str, Vec<&str>)> = found
        .iter()
        .map(|workout| {
            let names = workout.exercises.iter().map(|exercise| exercise.name.as_str());
            (workout.at.day - MARCH, workout.name.as_str(), names.collect())
        })
        .collect();
    let expected =
        [(0, "Legs", vec!["Squat", "Leg Curl"]), (0, "Push", vec!["Bench"]), (1, "", vec!["深蹲"])];
    assert_eq!(shape, expected);
    // In the order of their numbers.
    let squats = &found[0].exercises[0].sets;
    let numbers: Vec<_> = squats.iter().map(|set| (set.number, set.weight, set.warm_up)).collect();
    assert_eq!(
        numbers,
        [(1, Some(kg(60.0)), true), (2, Some(kg(100.0)), false), (3, Some(kg(102.5)), false)]
    );
    assert_eq!((squats[1].rpe, squats[1].left), (Rpe::new(8.0), Some(2)));
    assert_eq!((squats[2].note.as_str(), squats[1].setup.as_str()), ("slow", "Rack 2"));
    assert_eq!(squats[1].status, Status::Done);
    let bench = &found[1].exercises[0].sets[0];
    assert_eq!((bench.status, bench.rpe), (Status::Skipped, None));
    let last = &found[2].exercises[0].sets[0];
    assert_eq!((last.status, last.amount), (Status::Open, Amount::Reps(0)));
    assert_eq!(workouts(""), []);
    assert_eq!(workouts("date,exercise,kg,reps"), []);
}

#[test]
fn a_set_can_have_a_time_of_day_no_weight_and_seconds() {
    let found = workouts(
        "date,time,exercise,set,kind,weight,unit,reps,seconds\n\
         2025-03-01,18:05,Dip,1,warm-up,,,5,\n\
         2025-03-01,18:05,Dip,1,work,10,kg,8,\n\
         2025-03-01,18:05,Dip,2,work,,,6,\n\
         2025-03-01,18:05,Plank,1,work,,,,60\n\
         2025-03-01,19:00,Dip,1,work,,,6,\n",
    );
    let evening = LocalTime { time: Some(18 * HOUR + HOUR / 12), ..day(MARCH) };
    assert_eq!((found.len(), found[0].at), (2, evening));
    let dips = found[0].exercises[0].sets.iter();
    let dips: Vec<_> = dips.map(|set| (set.number, set.warm_up, set.weight, set.amount)).collect();
    let expected = [
        (1, true, None, Amount::Reps(5)),
        (1, false, Some(kg(10.0)), Amount::Reps(8)),
        (2, false, None, Amount::Reps(6)),
    ];
    assert_eq!(dips, expected);
    assert_eq!(found[0].exercises[1].sets[0].amount, Amount::Seconds(60));
    // What stands with the date goes before the other column.
    let rows = "date,time,exercise,kg,reps\n2025-03-01T07:00,18:05,Dip,0,5";
    assert_eq!(workouts(rows)[0].at.time, Some(7 * HOUR));
    let wrong =
        "date,time,exercise,kg,reps,seconds\n2025-03-01,25:00,Dip,0,5,\n2025-03-01,,Dip,0,,3601";
    let value = |field| Wrong::Value(field);
    assert_eq!(issues(wrong), [(2, value(Field::Time)), (3, value(Field::Seconds))]);
    assert_eq!(read_time("0.75"), Ok(18 * HOUR));
    assert_eq!(read_time(" 7:30 "), Ok(7 * HOUR + HOUR / 2));
    for not_one in ["1.0", "-0.5", "7", "7:30+09:00", "evening"] {
        assert_eq!(read_time(not_one), Err(NotADate), "{not_one}");
    }
}

#[test]
fn seconds_can_stand_in_place_of_a_column_of_reps() {
    let found = workouts("date,exercise,weight kg,seconds\n2025-03-01,Plank,10,60\n");
    assert_eq!(found[0].exercises[0].sets[0].amount, Amount::Seconds(60));
    let neither = issues("date,exercise,weight kg\n2025-03-01,Plank,10\n");
    assert_eq!(neither, [(1, Wrong::Column(Field::Reps))]);
}

#[test]
fn a_row_can_stand_for_more_sets() {
    let found =
        workouts("date,exercise,sets,kg,reps\n2025-03-01,Squat,3,100,5\n2025-03-01,Squat,2,90,8\n");
    let sets = &found[0].exercises[0].sets;
    let sets: Vec<_> = sets.iter().map(|set| (set.number, set.weight.unwrap().value())).collect();
    assert_eq!(sets, [(1, 100.0), (2, 100.0), (3, 100.0), (4, 90.0), (5, 90.0)]);
}

#[test]
fn the_id_of_a_workout_goes_before_its_time_and_name() {
    let rows = "date,log_id,workout,exercise,kg,reps\n\
                2025-03-01,a,Legs,Squat,100,5\n\
                2025-03-01,b,Legs,Squat,90,5\n\
                2025-03-01,a,Legs,Squat,100,5\n";
    let found = workouts(rows);
    assert_eq!(found.len(), 2);
    assert_eq!((found[0].id.as_str(), found[0].exercises[0].sets.len()), ("a", 2));
    let other = format!("{rows}2025-03-02,a,Legs,Squat,100,5\n2025-03-01,a,Push,Squat,100,5");
    assert_eq!(issues(&other), [(5, Wrong::OtherWorkout), (6, Wrong::OtherWorkout)]);
}

#[test]
fn a_machine_with_the_same_name_is_not_always_the_same() {
    let found = workouts(
        "date,exercise,exercise_id,weight,unit,reps\n\
         2025-03-01,Leg Press,a,100,kg,10\n\
         2025-03-01,Leg Press,b,100,kg,10\n\
         2025-03-01,Leg Press,a,200,lb,10\n\
         2025-03-01,Leg Press,a,110,公斤,10\n",
    );
    let shape = found[0].exercises.iter().map(|one| (one.id.as_str(), one.sets.len()));
    assert_eq!(shape.collect::<Vec<_>>(), [("a", 2), ("b", 1), ("a", 1)]);
}

#[test]
fn a_weight_needs_one_unit() {
    let of = |header: &str, unit: &str, options: Option<WeightUnit>| {
        let text = format!("date,exercise,{header},unit,reps\n2025-03-01,Squat,100,{unit},5");
        let options = Options { unit: options, ..Options::default() };
        let unit = |found: Vec<TableWorkout>| found[0].exercises[0].sets[0].weight.unwrap().unit();
        read(&table(&text), &options).map(unit)
    };
    use WeightUnit::{Kg, Lbs};
    let wrong = Err(vec![Issue { row: 2, wrong: Wrong::Unit }]);
    assert_eq!(of("weight", "", None), wrong);
    assert_eq!(of("weight", "stone", Some(Kg)), wrong);
    assert_eq!(of("weight", "", Some(Lbs)), Ok(Lbs));
    assert_eq!(of("weight", "kg", Some(Lbs)), Ok(Kg));
    assert_eq!(of("lb", "", Some(Kg)), Ok(Lbs));
    assert_eq!(of("lb", "lbs", None), Ok(Lbs));
    assert_eq!(of("lb", "kg", None), wrong);
}

#[test]
fn every_value_that_cannot_be_read_is_told_with_its_row() {
    let header = "date,exercise,kg,reps,sets,set,rpe,rir,status,role";
    let row = |cells: &str| issues(&format!("{header}\n{cells}"));
    let value = |field| vec![(2, Wrong::Value(field))];
    for (cells, field) in [
        ("03/04/2025,Squat,100,5,,,,,,", Field::Date),
        ("2025-03-01,,100,5,,,,,,", Field::Exercise),
        ("2025-03-01,Squat,heavy,5,,,,,,", Field::Weight),
        ("2025-03-01,Squat,-5,5,,,,,,", Field::Weight),
        ("2025-03-01,Squat,2000.1,5,,,,,,", Field::Weight),
        ("2025-03-01,Squat,1e2,5,,,,,,", Field::Weight),
        ("2025-03-01,Squat,100,,,,,,,", Field::Reps),
        ("2025-03-01,Squat,100,5.5,,,,,,", Field::Reps),
        ("2025-03-01,Squat,100,1000,,,,,,", Field::Reps),
        ("2025-03-01,Squat,100,5,0,,,,,", Field::Sets),
        ("2025-03-01,Squat,100,5,101,,,,,", Field::Sets),
        ("2025-03-01,Squat,100,5,,0,,,,", Field::Set),
        ("2025-03-01,Squat,100,5,,10001,,,,", Field::Set),
        ("2025-03-01,Squat,100,5,,,8.3,,,", Field::Rpe),
        ("2025-03-01,Squat,100,5,,,11,,,", Field::Rpe),
        ("2025-03-01,Squat,100,5,,,hard,,,", Field::Rpe),
        ("2025-03-01,Squat,100,5,,,,100,,", Field::Left),
        ("2025-03-01,Squat,100,5,,,,,maybe,", Field::Status),
        ("2025-03-01,Squat,100,5,,,,,,cardio", Field::Role),
    ] {
        assert_eq!(row(cells), value(field), "{cells}");
    }
    assert_eq!(workouts(&format!("{header}\n2025-03-01,Squat,2000,999,100,,,99,,热身")).len(), 1);
    assert_eq!(workouts(&format!("{header}\n2025-03-01,Squat,0,0,,10000,,0,,amrap")).len(), 1);
    // All of them, and no workouts from the good rows.
    let text = format!(
        "{header}\n2025-03-01,Squat,100,5,,1,,,,\n2025-03-01,Squat,100,5,,1,,,,\n\
         2025-03-01,Squat,x,5,,,,,,\n"
    );
    assert_eq!(issues(&text), [(3, Wrong::SameSet), (4, Wrong::Value(Field::Weight))]);
    assert_eq!(
        issues("date,name,kg,reps\n2025-03-01,Squat,100,5"),
        [(1, Wrong::Column(Field::Exercise))]
    );
}

#[test]
fn a_table_has_a_limit() {
    let row = |sets: &str| ["2025-03-01", "Squat", "100", "5", sets].map(str::to_string).to_vec();
    let header = ["date", "exercise", "kg", "reps", "sets"].map(str::to_string).to_vec();
    let read_rows = |count: usize, sets: &str| {
        let mut rows = vec![header.clone()];
        // Each row is a workout of its own, so that the sets need no numbers.
        rows.extend((0..count).map(|at| {
            let mut row = row(sets);
            row[1] = format!("Lift {at}");
            row
        }));
        let table = Table { rows, from_1904: false };
        read(&table, &Options::default()).map(|found| found.len())
    };
    let too_many = |row| Err(vec![Issue { row, wrong: Wrong::TooMany }]);
    assert_eq!(read_rows(1500, "100"), Ok(1));
    // The first row over it, once.
    assert_eq!(read_rows(1510, "100"), too_many(1502));
    // A table that is too long is not even looked at.
    let refused_at = |rows: usize| {
        let table = Table { rows: vec![header.clone(); rows + 1], from_1904: false };
        read(&table, &Options::default()).unwrap_err()[0].row
    };
    assert_eq!((refused_at(100_000), refused_at(100_001)), (2, 1));
}

// ---- Plans ----

fn plan(text: &str) -> Vec<PlanDay> {
    read_plan(&table(text), &Options::default()).unwrap()
}

fn plan_issues(text: &str) -> Vec<(usize, Wrong)> {
    let issues = read_plan(&table(text), &Options::default()).unwrap_err();
    issues.into_iter().map(|issue| (issue.row, issue.wrong)).collect()
}

#[test]
fn a_plan_has_a_day_for_each_name_and_a_row_for_equal_sets() {
    let days = plan(
        "workout,exercise,exercise_id,sets,reps,kg,rest,rpe,role,note\n\
         Legs,Squat,sq,2,5,60,90,,warmup,\n\
         Push,Bench Press,,3,8-12,,,,,slow\n\
         Legs,Squat,,1,5+,\"142,5\",180,8.5,,\n",
    );
    let names: Vec<_> = days.iter().map(|day| (day.name.as_str(), day.rows.len())).collect();
    assert_eq!(names, [("Legs", 2), ("Push", 1)]);
    let warm_up = PlanRow {
        exercise: "Squat".into(),
        exercise_id: "sq".into(),
        sets: 2,
        amount: PlanAmount::Reps { min: 5, max: 5 },
        weight: Weight::new(60.0, WeightUnit::Kg),
        rpe: None,
        warm_up: true,
        rest_seconds: Some(90),
        note: String::new(),
    };
    assert_eq!(days[0].rows[0], warm_up);
    let top = &days[0].rows[1];
    assert_eq!((top.amount, top.rpe), (PlanAmount::AtLeast(5), fittin_core::Rpe::new(8.5)));
    assert_eq!(top.weight, Weight::new(142.5, WeightUnit::Kg));
    let bench = &days[1].rows[0];
    assert_eq!((bench.weight, bench.rest_seconds, bench.warm_up), (None, None, false));
    assert_eq!((bench.amount, bench.note.as_str()), (PlanAmount::Reps { min: 8, max: 12 }, "slow"));
}

#[test]
fn a_plan_can_hold_a_set_for_a_time() {
    let days = plan("exercise,sets,seconds,kg\nPlank,3,60,\n");
    assert_eq!((days[0].name.as_str(), days[0].rows[0].amount), ("", PlanAmount::Seconds(60)));
}

#[test]
fn a_plan_with_a_value_that_cannot_be_read_gives_no_days() {
    assert_eq!(
        plan_issues("exercise,reps\nSquat,5\n"),
        [(1, Wrong::Column(Field::Sets)), (1, Wrong::Column(Field::Weight))]
    );
    let row = |row: &str| plan_issues(&format!("exercise,sets,reps,weight,unit,rest,rpe\n{row}\n"));
    let value = |field| [(2, Wrong::Value(field))];
    assert_eq!(row(",3,5,100,kg,,"), value(Field::Exercise));
    for sets in ["", "0", "100", "3.5"] {
        assert_eq!(row(&format!("Squat,{sets},5,100,kg,,")), value(Field::Sets), "{sets}");
    }
    for reps in ["", "0", "1000", "12-8", "+", "5-", "45296"] {
        assert_eq!(row(&format!("Squat,3,{reps},100,kg,,")), value(Field::Reps), "{reps}");
    }
    assert_eq!(row("Squat,3,5,heavy,kg,,"), value(Field::Weight));
    assert_eq!(row("Squat,3,5,100,,,"), [(2, Wrong::Unit)]);
    assert_eq!(row("Squat,3,5,100,kg,3601,"), value(Field::Rest));
    assert_eq!(row("Squat,3,5,100,kg,,11"), value(Field::Rpe));
    let most = "exercise,sets,reps,weight,unit,rest,rpe\nSquat,99,999,100,kg,3600,10\n";
    assert_eq!(plan(most)[0].rows[0].sets, 99);
}

#[test]
fn a_plan_has_at_most_500_rows() {
    let rows = |count: usize| format!("exercise,sets,reps,kg\n{}", "Squat,1,5,100\n".repeat(count));
    assert_eq!(plan(&rows(MAX_PLAN_ROWS))[0].rows.len(), 500);
    assert_eq!(plan_issues(&rows(MAX_PLAN_ROWS + 1)), [(1, Wrong::TooMany)]);
}
