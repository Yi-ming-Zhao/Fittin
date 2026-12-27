//! Values of the requests and answers about programs the lifter owns (step T2).

use fittin_api::wire::{
    ActionForm, BlockForm, CodePreview, CodeProblem, Condition, DayForm, DropForm, DropLoadForm,
    EditText, EquipmentKind, GroupForm, ImportNote, LiftForm, LiftMaxForm, LoadForm, MaxKind,
    ProgramCode, ProgramFault, ProgramForm, ProgramPart, ProgramPlace, ProgramProblem, ProgramView,
    RatedForm, Reps, Request, Response, ReviewForm, Role, RuleForm, SavedProgram, SlotForm,
    StageForm, StartForm, TextFault, TextProblem, TrackForm, WeekForm, WeekKind,
};
use serde_reflection::Tracer;

use super::{kg, lbs};

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<LiftMaxForm>().unwrap();
    tracer.trace_simple_type::<StartForm>().unwrap();
    tracer.trace_simple_type::<ActionForm>().unwrap();
    tracer.trace_simple_type::<LoadForm>().unwrap();
    tracer.trace_simple_type::<ProgramPart>().unwrap();
    tracer.trace_simple_type::<ProgramFault>().unwrap();
    tracer.trace_simple_type::<TextFault>().unwrap();
    tracer.trace_simple_type::<ImportNote>().unwrap();
    tracer.trace_simple_type::<CodeProblem>().unwrap();
}

fn typed(text: &str) -> EditText {
    EditText { text: text.into(), saved: Default::default() }
}

fn both(text: &str, zh: &str) -> EditText {
    let saved = [("", text), ("zh", zh)].map(|(at, text)| (at.to_string(), text.to_string()));
    EditText { text: zh.into(), saved: saved.into() }
}

fn groups() -> Vec<GroupForm> {
    let group = |role, until_rpe, reps, rpe, load| GroupForm {
        role,
        sets: 3,
        until_rpe,
        reps,
        rpe,
        load,
        rated: until_rpe.then_some(RatedForm { percent: 10.0, hard: 12.0 }),
        drops: vec![
            DropForm { reps: 8, load: DropLoadForm::Less { percent: 25.0 } },
            DropForm { reps: 12, load: DropLoadForm::Fixed { weight: kg(15.0) } },
        ],
    };
    vec![
        group(
            Role::Warmup,
            false,
            Reps::Fixed { reps: 5 },
            None,
            LoadForm::OfMax { percent: 50.0 },
        ),
        group(Role::Work, true, Reps::Fixed { reps: 1 }, Some(8.5), LoadForm::Open),
        group(
            Role::Work,
            false,
            Reps::Range { min: 8, max: 12 },
            None,
            LoadForm::BackOff { percent: 10.0 },
        ),
        group(
            Role::Work,
            false,
            Reps::Amrap { min: 5, cap: Some(10) },
            None,
            LoadForm::OfWorking { percent: 100.0 },
        ),
        group(
            Role::Work,
            false,
            Reps::Seconds { seconds: 30 },
            None,
            LoadForm::Fixed { weight: lbs(45.0) },
        ),
    ]
}

fn rules() -> Vec<RuleForm> {
    vec![
        RuleForm {
            when: vec![Condition::AllSetsDone, Condition::RpeAtMost { rpe: 8.0 }],
            then: vec![
                ActionForm::Add { weight: kg(2.5) },
                ActionForm::RaiseMax { lift: "squat".into(), by: kg(5.0) },
            ],
        },
        RuleForm {
            when: vec![Condition::Always],
            then: vec![
                ActionForm::Subtract { weight: kg(2.5) },
                ActionForm::Scale { percent: 90.0 },
                ActionForm::TakeLifted { percent: 85.0 },
                ActionForm::GoToStage { stage: "b".into() },
            ],
        },
    ]
}

fn day() -> DayForm {
    let slot = SlotForm {
        exercise: "squat".into(),
        name: both("Squat", "深蹲"),
        equipment: Some(EquipmentKind::Barbell),
        lift: Some("squat".into()),
        track: Some("t1".into()),
        groups: groups(),
        rest_seconds: Some(180),
        note: typed("Brace"),
        rules: rules(),
        superset: Some("A".into()),
        tier: Some("T1".into()),
    };
    let bare = SlotForm {
        exercise: "dip".into(),
        name: typed("Dip"),
        equipment: None,
        lift: None,
        track: None,
        groups: vec![],
        rest_seconds: None,
        note: typed(""),
        rules: vec![],
        superset: None,
        tier: None,
    };
    DayForm { name: both("Day 1", "第 1 天"), minutes: Some(60), slots: vec![slot, bare] }
}

pub fn form() -> ProgramForm {
    let starts = [
        StartForm::Ask,
        StartForm::Weight { weight: kg(60.0) },
        StartForm::OfMax { lift: "squat".into(), percent: 85.0 },
        StartForm::OfTrack { track: "t1".into(), percent: 70.0 },
    ];
    let tracks = starts.into_iter().zip(1..).map(|(start, number)| TrackForm {
        id: format!("t{number}"),
        start,
        stages: vec![StageForm {
            id: "a".into(),
            name: typed("5x3"),
            groups: groups(),
            rules: rules(),
        }],
    });
    let own = LiftMaxForm::Own { kind: MaxKind::TrainingMax };
    let share = LiftMaxForm::OfLift { lift: "squat".into(), percent: 90.0 };
    let week = WeekForm {
        name: typed("Intro"),
        kind: WeekKind::Deload,
        days: vec![day(), DayForm { minutes: None, ..day() }],
    };
    ProgramForm {
        id: "user-program:1".into(),
        version: 3,
        language: "zh".into(),
        name: both("My Plan", "我的计划"),
        description: typed(""),
        repeats: true,
        lifts: vec![
            LiftForm { id: "squat".into(), name: both("Squat", "深蹲"), max: own },
            LiftForm { id: "pause".into(), name: typed("Pause"), max: share },
        ],
        tracks: tracks.collect(),
        blocks: vec![BlockForm {
            name: typed(""),
            weeks: vec![week],
            review: vec![ReviewForm { lift: "squat".into(), add: kg(5.0) }],
        }],
    }
}

fn code() -> String {
    "fittin-plan:H4sI".to_string()
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let (id, new_id) = (|| "gzclp".to_string(), || "user-program:2".to_string());
    vec![
        ("program-form", Request::ProgramForm { id: Some(id()) }),
        ("program-form-new", Request::ProgramForm { id: None }),
        ("check-program", Request::CheckProgram { form: form() }),
        ("save-program", Request::SaveProgram { form: form(), new_id: new_id(), as_copy: true }),
        ("copy-program", Request::CopyProgram { id: id(), new_id: new_id() }),
        ("rename-program", Request::RenameProgram { id: new_id(), name: "力量".into() }),
        ("delete-program", Request::DeleteProgram { id: new_id() }),
        ("sets-text", Request::SetsText { groups: groups() }),
        ("read-sets", Request::ReadSets { text: "wu 1x5 50%, 4x3 -10%".into() }),
        ("day-text", Request::DayText { day: day() }),
        ("read-day", Request::ReadDay { text: "Dip\n深蹲：3x5".into(), day: day() }),
        ("share-program", Request::ShareProgram { id: id() }),
        ("share-form", Request::ShareForm { form: form() }),
        ("read-code", Request::ReadCode { code: code() }),
        ("import-code", Request::ImportCode { code: code(), new_id: new_id() }),
    ]
}

fn faults() -> Vec<ProgramFault> {
    use ProgramFault as F;
    let count = [
        ProgramPart::Blocks,
        ProgramPart::Weeks,
        ProgramPart::Days,
        ProgramPart::Exercises,
        ProgramPart::Groups,
        ProgramPart::Stages,
        ProgramPart::Conditions,
    ];
    let mut faults = vec![
        F::NoName,
        F::SameId { id: "t1".into() },
        F::NoSuchLift { lift: "bench".into() },
        F::NoSuchTrack { track: "t9".into() },
        F::NoSuchStage { stage: "c".into() },
        F::Circle,
        F::NotAnOwnMax { lift: "pause".into() },
        F::PercentNeedsLift,
        F::WorkingWeightNeedsTrack,
        F::RuleNeedsTrack,
        F::BackOffNeedsTopSet,
        F::NoSets,
        F::Rest { most: 3600 },
        F::Minutes { most: 1440 },
        F::LongTier { most: 20 },
        F::TooManySets { most: 100 },
        F::LonelySuperset { label: "A".into() },
        F::Sets { most: 99 },
        F::Reps { most: 999 },
        F::Seconds { most: 3600 },
        F::RepRange,
        F::BackOffNotLighter,
        F::UntilNeedsRpe,
        F::Drops { most: 20 },
        F::DropNotLighter,
        F::Percent,
        F::Weight,
        F::Rpe,
    ];
    faults.extend(count.map(|part| F::Count { part, most: 20 }));
    faults
}

pub fn responses(view: ProgramView) -> Vec<(&'static str, Response)> {
    let everywhere = ProgramPlace {
        lift: Some(0),
        track: Some(1),
        block: Some(2),
        week: Some(3),
        day: Some(4),
        slot: Some(5),
        stage: Some(6),
        group: Some(7),
        rule: Some(8),
        review: Some(9),
    };
    let problems =
        faults().into_iter().zip([everywhere, ProgramPlace::default()].into_iter().cycle());
    let problems = problems.map(|(problem, place)| ProgramProblem { place, problem }).collect();
    let word = || "85".to_string();
    let saved = SavedProgram {
        id: "user-program:2".into(),
        version: 1,
        name: "GZCLP (2)".into(),
        copied: true,
    };
    let text = |name: &'static str, fault| {
        (name, Response::TextProblem(TextProblem { line: 2, column: 12, fault }))
    };
    let refused = |name: &'static str, problem| (name, Response::CodeProblem(problem));
    let notes = vec![
        ImportNote::EmptyParts,
        ImportNote::NumbersMoved,
        ImportNote::CableStackInKilograms,
        ImportNote::RulesLeftOut,
        ImportNote::OwnMax,
    ];
    vec![
        ("program-form", Response::ProgramForm(form())),
        ("program-problems", Response::ProgramProblems(problems)),
        ("saved-program", Response::SavedProgram(saved)),
        ("newer-program", Response::NewerProgram { version: 4 }),
        ("text", Response::Text("深蹲: 4x3 -10%\nDip".into())),
        ("sets", Response::Sets(groups())),
        text("text-problem", TextFault::Empty),
        text("text-problem-no-exercise", TextFault::NoExercise),
        text("text-problem-unknown", TextFault::UnknownExercise { name: "Squad".into() }),
        text("text-problem-sets", TextFault::NotSetsByReps { word: word() }),
        text("text-problem-reps", TextFault::NotReps { word: word() }),
        text("text-problem-load", TextFault::NotALoad { word: word() }),
        text("text-problem-rpe", TextFault::NotAnRpe { word: word() }),
        text("text-problem-more", TextFault::OneTooMany { word: word() }),
        text("text-problem-drop", TextFault::NotADrop { word: word() }),
        text("text-problem-group", TextFault::Group { problem: ProgramFault::RepRange }),
        ("day-form", Response::DayForm(day())),
        (
            "program-code",
            Response::ProgramCode(ProgramCode {
                text: code(),
                qr: "fittin-plan:@gzclp".into(),
                fits_qr: true,
            }),
        ),
        ("code-preview", Response::CodePreview(CodePreview { program: view, notes })),
        refused("code-problem", CodeProblem::NotACode),
        refused("code-problem-large", CodeProblem::TooLarge),
        refused("code-problem-newer", CodeProblem::Newer),
        refused("code-problem-program", CodeProblem::BadProgram),
    ]
}
