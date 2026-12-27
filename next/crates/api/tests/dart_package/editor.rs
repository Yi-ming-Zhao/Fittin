//! Values of the requests and answers of the plan editor.

use fittin_api::wire::{
    DoneSet, Draft, DraftCard, EquipmentKind, ExerciseName, FormView, FreeExercise, FreeSuggestion,
    PatternForm, Patterned, ProgramFault, ProgramPlace, ProgramProblem, ProgramView, QrCode,
    Request, Response, StepBackForm,
};
use serde_reflection::Tracer;

use super::{kg, lbs, owned};

/// Enums first, as in `registry`.
pub fn trace(tracer: &mut Tracer) {
    tracer.trace_simple_type::<PatternForm>().unwrap();
}

pub fn patterns() -> Vec<(&'static str, PatternForm)> {
    let back = Some(StepBackForm { misses: 2, less_percent: 10.0 });
    vec![
        ("choose", PatternForm::Choose),
        ("of-max", PatternForm::OfMax { raise: Some(kg(2.5)) }),
        ("stay", PatternForm::Stay),
        ("add", PatternForm::AddWeight { add: kg(2.5), back: None }),
        ("back", PatternForm::AddWeight { add: lbs(5.0), back }),
        ("reps", PatternForm::RepsFirst { add: kg(2.5) }),
        ("rpe", PatternForm::ByRpe { add: kg(2.5) }),
        ("steps", PatternForm::Steps { add: kg(5.0), less_percent: 15.0 }),
    ]
}

fn bench() -> ExerciseName {
    ExerciseName { id: "bench_press".into(), name: "卧推".into() }
}

fn free() -> FreeExercise {
    FreeExercise { exercise: bench(), sets: 3, reps: 8, weight: Some(kg(60.0)) }
}

pub fn requests() -> Vec<(&'static str, Request)> {
    let form = owned::form();
    let slot = form.blocks[0].weeks[0].days[0].slots[0].clone();
    let track = form.tracks.first().cloned();
    let mut requests = vec![
        ("form-view", Request::FormView { form: form.clone() }),
        ("keep-draft", Request::KeepDraft { form }),
        ("draft", Request::Draft { id: Some("user-program:1".into()) }),
        ("draft-new", Request::Draft { id: None }),
        ("drafts", Request::Drafts),
        ("drop-draft", Request::DropDraft { id: Some("user-program:1".into()) }),
        ("pattern", Request::Pattern { slot: slot.clone(), track: track.clone() }),
        ("qr-code", Request::QrCode { text: "fittin-plan:@gzclp".into() }),
        ("free-suggestions", Request::FreeSuggestions { exercises: vec![bench()] }),
        ("start-free", Request::StartFree { id: "w9".into(), exercises: vec![free()] }),
    ];
    requests.extend(patterns().into_iter().map(|(name, pattern)| {
        let (slot, track) = (slot.clone(), track.clone());
        (name, Request::ApplyPattern { slot, track, pattern, new_track: "t9".into() })
    }));
    requests
}

pub fn responses(view: ProgramView) -> Vec<(&'static str, Response)> {
    let form = owned::form();
    let place = ProgramPlace { block: Some(0), ..ProgramPlace::default() };
    let problems = vec![ProgramProblem { place, problem: ProgramFault::NoName }];
    let slot = form.blocks[0].weeks[0].days[0].slots[0].clone();
    let track = form.tracks.first().cloned();
    let at = 1_766_000_000_000.0;
    let card = DraftCard { id: String::new(), name: "我的计划".into(), changed_at: at };
    let suggestion = FreeSuggestion {
        work: free(),
        timed: false,
        equipment: Some(EquipmentKind::Barbell),
        per_hand: false,
        last_time: vec![DoneSet { weight: Some(kg(60.0)), reps: 8, rpe: Some(8.5) }],
        last_time_at: Some(at),
    };
    let mut responses = vec![
        ("form-view", Response::FormView(FormView { program: view, problems })),
        ("draft", Response::Draft(Draft { form: Some(form), changed_at: Some(at) })),
        ("draft-none", Response::Draft(Draft { form: None, changed_at: None })),
        ("drafts", Response::Drafts(vec![card])),
        ("pattern-own", Response::Pattern(None)),
        ("patterned", Response::Patterned(Patterned { slot: slot.clone(), track })),
        ("patterned-no-track", Response::Patterned(Patterned { slot, track: None })),
        ("qr-code", Response::QrCode(QrCode { size: 2, dark: vec![true, false, false, true] })),
        ("free-suggestions", Response::FreeSuggestions(vec![suggestion])),
    ];
    responses.extend(
        patterns().into_iter().map(|(name, pattern)| (name, Response::Pattern(Some(pattern)))),
    );
    responses
}
