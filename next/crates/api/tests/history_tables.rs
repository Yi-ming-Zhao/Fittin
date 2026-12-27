//! Old workouts from tables: a preview first, nothing twice, nothing written over.

mod common;

use common::*;
use fittin_api::Core;
use fittin_api::wire::{
    Change, DateOrder, ExportFormat, HistoryPreview, HistoryTable, Reps, Request, Response, Status,
    TableColumn, TableContent, TableField, TableProblem, WeightUnit, WorkoutView,
};

/// 2025-03-01 at noon in UTC.
const MARCH: f64 = 1_740_830_400_000.0;

const TABLE: &str = "date,workout,exercise,kg,reps,rpe,role,note,status\n\
    2025-03-01,Legs,Squat,60,5,,warmup,,\n\
    2025-03-01,Legs,Squat,140,5,8,,deep,\n\
    2025-03-01,Legs,Zercher Hold,80,10,,,,\n\
    2025-02-27 18:30,,Bench Press,100,3,,,,\n\
    2025-02-27 18:30,,Bench Press,100,2,,,,skipped\n";

fn text(text: &str) -> HistoryTable {
    HistoryTable {
        name: "old.csv".into(),
        content: TableContent::Text { text: text.into() },
        order: DateOrder::Clear,
        unit: None,
        columns: vec![],
    }
}

fn answer(core: &mut Core, request: Request) -> HistoryPreview {
    match core.answer(request) {
        Response::HistoryPreview(preview) => preview,
        other => panic!("{other:?}"),
    }
}

fn preview(core: &mut Core, tables: Vec<HistoryTable>) -> HistoryPreview {
    answer(core, Request::PreviewHistory { tables, offset_minutes: 0 })
}

fn import(core: &mut Core, tables: Vec<HistoryTable>) -> HistoryPreview {
    answer(core, Request::ImportHistory { tables, offset_minutes: 0 })
}

/// The new ones, those there already, and those left as they are.
fn counts(preview: &HistoryPreview) -> (usize, u32, usize) {
    (preview.added.len(), preview.same, preview.kept.len())
}

#[test]
fn a_table_is_previewed_and_imported_once() {
    let mut core = core();
    let found = preview(&mut core, vec![text(TABLE)]);
    assert_eq!(counts(&found), (2, 0, 0));
    assert_eq!(found.unknown, ["Zercher Hold"]);
    assert_eq!((found.tables.len(), found.tables[0].issue_count), (1, 0));
    assert_eq!(found.tables[0].columns.len(), 9);
    assert_eq!(found.tables[0].columns[3], TableColumn { field: TableField::Weight, column: 3 });
    assert_eq!(history(&mut core, None, 9), [], "a preview saves nothing");

    // The import does what the preview says.
    assert_eq!(import(&mut core, vec![text(TABLE)]), found);
    let cards = history(&mut core, None, 9);
    assert_eq!(cards.iter().rev().cloned().collect::<Vec<_>>(), found.added);
    let legs = &cards[0];
    assert_eq!((legs.title.as_str(), legs.status), ("Legs", Status::Finished));
    // Only the day is known: noon, and nobody knows how long it took.
    assert_eq!((legs.started_at, legs.finished_at), (MARCH, Some(MARCH)));
    assert_eq!(legs.totals.duration, None);
    // 140 x 5 and 80 x 10; the warm-up does not count.
    assert_eq!((legs.totals.sets_done, legs.totals.volume), (2, kg(1500.0)));
    let bench = &cards[1];
    assert_eq!((bench.title.as_str(), bench.started_at), ("", MARCH - 41.5 * HOUR));
    assert_eq!((bench.totals.sets_done, bench.totals.sets_planned), (1, 2));

    let view: WorkoutView = workout(&mut core, &legs.id);
    let squat = &view.entries[0];
    assert_eq!(squat.exercise.id, "squat");
    let done = squat.sets[1].done.unwrap();
    assert_eq!((done.weight, done.reps, done.rpe), (Some(kg(140.0)), 5, Some(8.0)));
    assert_eq!((squat.sets[1].note.as_str(), squat.sets[1].done_at), ("deep", Some(MARCH)));
    assert_eq!(view.entries[1].exercise.id, "custom:Zercher Hold");

    // Again, also in another order and twice in one import: nothing is added.
    let again = import(&mut core, vec![text(TABLE), text(TABLE)]);
    assert_eq!(counts(&again), (0, 4, 0));
    assert_eq!(history(&mut core, None, 9), cards);
    // A table twice before anything is there: once.
    let mut other = common::core();
    assert_eq!(counts(&import(&mut other, vec![text(TABLE), text(TABLE)])), (2, 2, 0));
}

#[test]
fn what_is_there_is_never_written_over() {
    let mut core = core();
    let found = import(&mut core, vec![text(TABLE)]);
    let legs = found.added[1].id.clone();
    // The lifter corrects one: the table still says what it said.
    let fix = Change::NoteWorkout { text: "good day".into() };
    let mine = send(&mut core, &legs, "c1", vec![fix]);
    assert_eq!(counts(&import(&mut core, vec![text(TABLE)])), (0, 2, 0));
    assert_eq!(workout(&mut core, &legs), mine);

    // The table says something else about a workout that is there.
    let changed = TABLE.replace("Squat,140,5", "Squat,145,5");
    let kept = import(&mut core, vec![text(&changed)]);
    assert_eq!(counts(&kept), (0, 1, 1));
    assert_eq!(kept.kept[0].id, legs);
    assert_eq!(kept.kept[0].totals.volume, kg(1525.0), "what the table says");
    assert_eq!(workout(&mut core, &legs), mine);

    // One that was deleted stays deleted, also when nothing is left of it.
    send(&mut core, &legs, "c2", vec![Change::Discard]);
    let deleted = import(&mut core, vec![text(TABLE)]);
    assert_eq!(counts(&deleted), (0, 1, 1));
    assert_eq!(history(&mut core, None, 9).len(), 1);
}

#[test]
fn two_tables_that_say_two_things_about_one_workout() {
    let mut core = core();
    let changed = TABLE.replace("Squat,140,5", "Squat,145,5");
    let found = import(&mut core, vec![text(TABLE), text(&changed)]);
    assert_eq!(counts(&found), (2, 1, 1));
    let legs = history(&mut core, None, 1).remove(0);
    assert_eq!(legs.totals.volume, kg(1500.0), "the first one");
}

#[test]
fn a_table_this_app_wrote_adds_no_second_workout() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    train(&mut core, "w1", 0);
    let table = "date,log_id,exercise,kg,reps\n2025-12-17,w1,Squat,60,5\n2025-12-18,w2,Squat,60,5";
    let found = import(&mut core, vec![text(table)]);
    assert_eq!(counts(&found), (1, 0, 1));
    assert_eq!(found.added[0].id, "history:id:w2");
    // The run knows nothing of it.
    assert_eq!(run(&mut core).days.iter().filter(|day| day.done).count(), 1);
}

#[test]
fn the_file_with_all_sets_can_be_read_again() {
    let mut mine = core();
    start_with(&mut mine, "r", GZCLP, &[("squat", 100.0)]);
    train(&mut mine, "w1", 0);
    let export = Request::Export { format: ExportFormat::Csv, offset_minutes: 0 };
    let Response::Export(file) = mine.answer(export) else { panic!() };
    // Where the workout is, it is not added a second time.
    assert_eq!(counts(&preview(&mut mine, vec![text(&file.text)])), (0, 0, 1));
    let before = history(&mut mine, None, 1).remove(0);

    let mut other = common::core();
    assert_eq!(counts(&import(&mut other, vec![text(&file.text)])), (1, 0, 0));
    let after = history(&mut other, None, 1).remove(0);
    assert_eq!(after.title, before.title);
    assert_eq!(after.lines.len(), before.lines.len());
    assert_eq!(after.totals.volume, before.totals.volume);
    assert_eq!(after.totals.sets_done, before.totals.sets_done);
    assert_eq!(after.started_at, (before.started_at / 60_000.0).floor() * 60_000.0);
}

#[test]
fn a_set_can_have_seconds_and_no_weight() {
    let mut core = core();
    let table = "date,exercise,weight,reps,seconds\n2025-03-01,Plank,,,60\n2025-03-01,Dip,,8,\n";
    let found = import(&mut core, vec![text(table)]);
    let view = workout(&mut core, &found.added[0].id);
    let plank = view.entries[0].sets[0].planned.as_ref().unwrap();
    assert_eq!(plank.reps, Reps::Seconds { seconds: 60 });
    let dip = view.entries[1].sets[0].done.unwrap();
    assert_eq!((dip.weight, dip.reps), (None, 8));
    assert_eq!(view.entries[0].sets[0].done.unwrap().reps, 60);
}

#[test]
fn a_table_with_an_issue_imports_nothing_at_all() {
    let mut core = core();
    let bad = "date,exercise,weight,reps\n03/04/2025,Squat,100,5\n2025-03-01,Squat,100,x\n";
    let found = import(&mut core, vec![text(TABLE), text(bad)]);
    assert_eq!(counts(&found), (0, 0, 0));
    assert_eq!(found.unknown, Vec::<String>::new());
    let check = &found.tables[1];
    assert_eq!(check.header, ["date", "exercise", "weight", "reps"]);
    let issues: Vec<_> = check.issues.iter().map(|one| (one.row, one.problem.clone())).collect();
    let date = TableProblem::Value { field: TableField::Date };
    assert_eq!(issues, [(2, date), (3, TableProblem::Unit)]);
    assert_eq!(check.issues[0].cells, ["03/04/2025", "Squat", "100", "5"]);
    assert_eq!(history(&mut core, None, 9), []);

    // The lifter says how to read it.
    let good = "date,exercise,weight,reps\n03/04/2025,Squat,100,5\n";
    let said = |order| HistoryTable { order, unit: Some(WeightUnit::Lbs), ..text(good) };
    let day = |core: &mut Core, order| preview(core, vec![said(order)]).added[0].started_at;
    let first = day(&mut core, DateOrder::DayFirst);
    assert_eq!(first, MARCH + 33.0 * DAY);
    assert_eq!(day(&mut core, DateOrder::MonthFirst), MARCH + 3.0 * DAY);
    let one = preview(&mut core, vec![said(DateOrder::DayFirst)]).added.remove(0);
    assert_eq!(one.lines[0].best.unwrap().weight, Some(lbs(100.0)));

    // Only the first 20 are shown.
    let many: String = (0..25).map(|_| "2025-03-01,Squat,100 kg,5\n").collect();
    let check = preview(&mut core, vec![text(&format!("date,exercise,kg,reps\n{many}"))]);
    assert_eq!((check.tables[0].issues.len(), check.tables[0].issue_count), (20, 25));
    let open = preview(&mut core, vec![text("a,\"b")]);
    assert_eq!(open.tables[0].issues[0].problem, TableProblem::Unclosed);
    assert_eq!(open.tables[0].issue_count, 1);
}

#[test]
fn a_spreadsheet_and_columns_the_lifter_chose() {
    let mut core = core();
    let row = |cells: [&str; 4]| cells.map(String::from).to_vec();
    let sheet = HistoryTable {
        name: "old.xlsx".into(),
        content: TableContent::Cells {
            rows: vec![row(["Day", "Lift", "KG", "Reps"]), row(["45717.75", "Squat", "100", "5"])],
            from_1904: false,
        },
        order: DateOrder::Clear,
        unit: None,
        columns: vec![],
    };
    let check = preview(&mut core, vec![sheet.clone()]).tables.remove(0);
    let missing: Vec<_> = check.issues.iter().map(|issue| issue.problem.clone()).collect();
    let column = |field| TableProblem::Column { field };
    assert_eq!(missing, [column(TableField::Date), column(TableField::Exercise)]);
    assert_eq!(check.name, "old.xlsx");

    let chosen = [(TableField::Date, 0), (TableField::Exercise, 1)];
    let columns = chosen.map(|(field, column)| TableColumn { field, column }).to_vec();
    let sheet = HistoryTable { columns, ..sheet };
    let found = answer(
        &mut core,
        Request::PreviewHistory { tables: vec![sheet.clone()], offset_minutes: 540 },
    );
    // Six in the evening where the lifter is.
    assert_eq!(found.added[0].started_at, MARCH + (6.0 - 9.0) * HOUR);
    let far = Request::PreviewHistory { tables: vec![sheet], offset_minutes: 10_000 };
    refused(core.answer(far));
}

/// A workout of 1.x had no id in its table: of one minute there is only one.
#[test]
fn a_workout_of_the_same_minute_as_one_that_is_there_is_left_out() {
    let mut core = core();
    start_with(&mut core, "r", GZCLP, &[("squat", 100.0)]);
    // On 18 December 2025 at 19:33:20 in UTC.
    train(&mut core, "w1", 0);
    let table = "date,exercise,kg,reps\n\
        2025-12-18 19:33,Squat,60,5\n\
        2025-12-18 19:34,Bench Press,60,5\n";
    let found = preview(&mut core, vec![text(table)]);
    assert_eq!(counts(&found), (1, 0, 1));
    assert_eq!(found.kept[0].lines[0].name, "Squat");
}

#[test]
fn a_time_zone_in_a_table_goes_before_that_of_the_lifter() {
    let mut core = core();
    let table = "date,exercise,kg,reps\n2025-03-01T21:00+09:00,Squat,60,5\n";
    let tables = vec![text(table)];
    let found = answer(&mut core, Request::PreviewHistory { tables, offset_minutes: 60 });
    assert_eq!(found.added[0].started_at, MARCH);
}

#[test]
fn what_was_seen_in_a_set_is_kept_and_whether_it_was_left_out() {
    let mut core = core();
    let table = "date,exercise,kg,reps,rir,equipment,status\n\
        2025-03-01,Leg Press,200,10,2,Seat 4,\n\
        2025-03-01,Leg Press,200,10,,,skipped\n";
    let found = import(&mut core, vec![text(table)]);
    let sets = workout(&mut core, &found.added[0].id).entries.remove(0).sets;
    assert_eq!((sets[0].observed.left, sets[0].observed.setup.as_str()), (Some(2), "Seat 4"));
    assert_eq!((sets[0].skipped, sets[1].skipped), (false, true));
}
