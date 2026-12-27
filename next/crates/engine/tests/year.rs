//! The year on a calendar: phases, sessions and weeks to recover.

use fittin_engine::year::{
    CivilDay, DayOf, MovedDay, Phase, Recovery, Session, YearPlan, YearProblem, moved_days,
};

const TODAY: CivilDay = 20_000;

fn session(id: &str, day: CivilDay) -> Session {
    Session { id: id.into(), day: TODAY + day, name: format!("Day {id}") }
}

/// A phase whose days are counted from today.
fn phase(id: &str, start: CivilDay, sessions: &[(&str, CivilDay)]) -> Phase {
    Phase {
        id: id.into(),
        name: id.to_uppercase(),
        start: TODAY + start,
        until: None,
        program: Some("gzclp".into()),
        sessions: sessions.iter().map(|(id, day)| session(id, *day)).collect(),
    }
}

/// One phase under way, one to come with a test day, one after it.
fn year() -> YearPlan {
    let mut second = phase("b", 10, &[("b1", 10), ("b2", 12)]);
    second.until = Some(TODAY + 15);
    let phases = vec![
        second,
        phase("a", -5, &[("a1", -5), ("a2", -3), ("a3", 0), ("a4", 2)]),
        phase("c", 20, &[("c1", 21)]),
    ];
    YearPlan::new(phases).unwrap()
}

/// The days of every phase, from today: start, sessions, end.
fn days(calendar: &YearPlan) -> Vec<(String, CivilDay, Vec<CivilDay>, CivilDay)> {
    let phases = calendar.phases().iter();
    phases
        .map(|phase| {
            let sessions = phase.sessions.iter().map(|session| session.day - TODAY).collect();
            (phase.id.clone(), phase.start - TODAY, sessions, phase.last_day() - TODAY)
        })
        .collect()
}

fn line(
    id: &str,
    start: CivilDay,
    sessions: &[CivilDay],
    end: CivilDay,
) -> (String, CivilDay, Vec<CivilDay>, CivilDay) {
    (id.into(), start, sessions.to_vec(), end)
}

#[test]
fn phases_stand_in_the_order_of_their_days_and_never_overlap() {
    let year = year();
    assert_eq!(
        days(&year),
        [line("a", -5, &[-5, -3, 0, 2], 2), line("b", 10, &[10, 12], 15), line("c", 20, &[21], 21),]
    );
    assert_eq!(phase("x", 3, &[]).last_day(), TODAY + 3);
    let mut early = phase("x", 0, &[("x1", 4)]);
    early.until = Some(TODAY + 2);
    assert_eq!(early.last_day(), TODAY + 4);

    let refused = |phases: Vec<Phase>| YearPlan::new(phases).unwrap_err();
    let change = |change: &dyn Fn(&mut Phase)| {
        let mut one = phase("x", 0, &[("x1", 4)]);
        change(&mut one);
        refused(vec![one])
    };
    use YearProblem::{Id, Name, Number, Overlap};
    // The first one's last day is taken.
    assert_eq!(refused(vec![phase("a", 0, &[("a1", 5)]), phase("b", 5, &[])]), Overlap);
    assert!(YearPlan::new(vec![phase("a", 0, &[("a1", 5)]), phase("b", 6, &[])]).is_ok());
    assert_eq!(change(&|one| one.until = Some(TODAY - 1)), Overlap);
    assert_eq!(change(&|one| one.sessions[0].day = TODAY - 1), Overlap);
    assert_eq!(refused(vec![phase("a", 0, &[]), phase("a", 9, &[])]), Id);
    assert_eq!(refused(vec![phase("a", 0, &[("a", 1)])]), Id);
    assert_eq!(change(&|one| one.id.clear()), Id);
    assert_eq!(change(&|one| one.name = "  ".into()), Name);
    assert_eq!(change(&|one| one.name = "名".repeat(81)), Name);
    let long = Phase { name: "名".repeat(80), ..phase("a", 0, &[]) };
    assert!(YearPlan::new(vec![long]).is_ok());
    assert_eq!(change(&|one| (one.start, one.sessions[0].day) = (-1, 0)), Number);
    let many = |count: i32| {
        let sessions = (0..count).map(|at| session(&at.to_string(), 0)).collect();
        YearPlan::new(vec![Phase { sessions, ..phase("a", 0, &[]) }])
    };
    assert!(many(730).is_ok());
    assert_eq!(many(731), Err(Number));
    let at_the_end =
        |day: CivilDay| YearPlan::new(vec![Phase { start: day, ..phase("a", 0, &[]) }]);
    assert!(at_the_end(84_000).is_ok() && at_the_end(0).is_ok());
    assert_eq!(at_the_end(84_001), Err(Number));
}

#[test]
fn a_phase_is_added_renamed_and_taken_out_again() {
    let year = year();
    let more = year.with(phase("d", 5, &[("d1", 6)]), TODAY).unwrap();
    let ids: Vec<&str> = more.phases().iter().map(|phase| phase.id.as_str()).collect();
    assert_eq!(ids, ["a", "d", "b", "c"]);
    assert_eq!(more.without("d", TODAY).unwrap(), year);
    assert!(year.with(phase("d", 3, &[]), TODAY).is_ok());
    assert_eq!(year.with(phase("d", -9, &[]), TODAY), Err(YearProblem::Past));
    assert_eq!(year.with(phase("d", 2, &[]), TODAY), Err(YearProblem::Overlap));
    assert!(YearPlan::default().with(phase("d", 0, &[]), TODAY).is_ok());

    assert_eq!(year.without("a", TODAY), Err(YearProblem::Past));
    assert!(year.without("b", TODAY + 10).is_ok(), "it begins today");
    assert_eq!(year.without("x", TODAY), Err(YearProblem::NoSuchPhase));
    assert_eq!(year.renamed("a", " Base ").unwrap().phases()[0].name, "Base");
    assert_eq!(year.renamed("a", " "), Err(YearProblem::Name));
    assert_eq!(year.renamed("x", "Base"), Err(YearProblem::NoSuchPhase));
}

#[test]
fn a_new_start_moves_the_phase_and_all_after_it() {
    let year = year();
    let later = year.with_start("b", TODAY + 13, TODAY).unwrap();
    assert_eq!(
        days(&later),
        [line("a", -5, &[-5, -3, 0, 2], 2), line("b", 13, &[13, 15], 18), line("c", 23, &[24], 24),]
    );
    let earlier = year.with_start("b", TODAY + 3, TODAY).unwrap();
    assert_eq!(days(&earlier)[1..], [line("b", 3, &[3, 5], 8), line("c", 13, &[14], 14)]);
    let start = |id: &str, to: CivilDay| year.with_start(id, TODAY + to, TODAY);
    assert_eq!(start("b", 2), Err(YearProblem::Overlap));
    assert_eq!(start("b", -1), Err(YearProblem::Past));
    assert_eq!(start("a", 5), Err(YearProblem::Past));
    assert_eq!(start("x", 5), Err(YearProblem::NoSuchPhase));
    assert_eq!(start("c", 70_000), Err(YearProblem::Number));
    assert_eq!(year.with_start("c", CivilDay::MAX, TODAY), Err(YearProblem::Number));
    // One that begins today can still begin another day, and one can begin today.
    let today = YearPlan::new(vec![phase("a", 0, &[])]).unwrap();
    assert!(today.with_start("a", TODAY + 1, TODAY).is_ok());
    assert!(today.with_start("a", TODAY, TODAY).is_ok());
}

#[test]
fn a_new_end_moves_what_is_still_to_come() {
    let year = year();
    // The phase under way: what was trained stays, the session of today moves too.
    let later = year.with_end("a", TODAY + 5, TODAY).unwrap();
    assert_eq!(
        days(&later),
        [line("a", -5, &[-5, -3, 3, 5], 5), line("b", 13, &[13, 15], 18), line("c", 23, &[24], 24),]
    );
    // The test day of a phase to come: its sessions move with it.
    let moved = year.with_end("b", TODAY + 16, TODAY).unwrap();
    assert_eq!(days(&moved)[1..], [line("b", 10, &[11, 13], 16), line("c", 21, &[22], 22)]);
    // Not to before the phase begins.
    assert_eq!(year.with_end("b", TODAY + 14, TODAY), Err(YearProblem::Overlap));
    let end = |id: &str, to: CivilDay| year.with_end(id, TODAY + to, TODAY);
    // Today's session can stay today, but not move before it.
    assert!(end("a", 2).is_ok());
    assert_eq!(end("a", 1), Err(YearProblem::Past));
    assert_eq!(end("a", -1), Err(YearProblem::Past));
    assert_eq!(end("x", 5), Err(YearProblem::NoSuchPhase));
    assert_eq!(year.with_end("a", TODAY + 9, TODAY + 3), Err(YearProblem::Past), "it is over");
    assert!(year.with_end("a", TODAY + 9, TODAY + 2).is_ok(), "it ends today");
    assert_eq!(year.with_end("c", CivilDay::MIN, CivilDay::MIN), Err(YearProblem::Number));
}

fn recovery(from: CivilDay, days: u32) -> Recovery<'static> {
    Recovery { id: "rest", resume: "a2nd", name: " Rest ", from: TODAY + from, days }
}

#[test]
fn a_week_to_recover_cuts_a_phase_in_two_and_moves_the_rest() {
    let year = year();
    let rested = year.with_recovery(recovery(1, 7), TODAY).unwrap();
    assert_eq!(
        days(&rested),
        [
            line("a", -5, &[-5, -3, 0], 0),
            line("rest", 1, &[], 7),
            line("a2nd", 8, &[9], 9),
            line("b", 17, &[17, 19], 22),
            line("c", 27, &[28], 28),
        ]
    );
    let phases = rested.phases();
    assert_eq!((phases[1].name.as_str(), &phases[1].program), ("Rest", &None));
    assert_eq!((phases[2].name.as_str(), phases[2].program.as_deref()), ("A", Some("gzclp")));
    // Between two phases, and at the start of one, nothing is cut.
    let between = year.with_recovery(recovery(4, 1), TODAY).unwrap();
    assert_eq!(between.phases().len(), 4);
    assert_eq!(days(&between)[2..], [line("b", 11, &[11, 13], 16), line("c", 21, &[22], 22)]);
    let at_start = year.with_recovery(recovery(10, 7), TODAY).unwrap();
    assert_eq!(days(&at_start)[1..3], [line("rest", 10, &[], 16), line("b", 17, &[17, 19], 22)]);
    // On the test day of a phase: the test comes after it.
    let test = year.with_recovery(recovery(15, 7), TODAY).unwrap();
    assert_eq!(
        days(&test)[1..4],
        [line("b", 10, &[10, 12], 14), line("rest", 15, &[], 21), line("a2nd", 22, &[], 22)]
    );

    let refused = |recovery: Recovery| year.with_recovery(recovery, TODAY).unwrap_err();
    assert_eq!(refused(recovery(-1, 7)), YearProblem::Past);
    assert_eq!(refused(recovery(1, 0)), YearProblem::Number);
    assert_eq!(refused(recovery(1, 91)), YearProblem::Number);
    assert!(year.with_recovery(recovery(1, 90), TODAY).is_ok());
    assert!(year.with_recovery(recovery(0, 7), TODAY).is_ok());
    assert_eq!(refused(Recovery { id: "a", ..recovery(4, 7) }), YearProblem::Id);
    assert_eq!(refused(Recovery { name: "", ..recovery(4, 7) }), YearProblem::Name);
    let far = Recovery { from: CivilDay::MAX, ..recovery(4, 7) };
    assert_eq!(refused(far), YearProblem::Number);
}

#[test]
fn a_change_says_every_day_that_moves() {
    let year = year();
    assert_eq!(moved_days(&year, &year), []);
    let after = year.with_end("b", TODAY + 16, TODAY).unwrap();
    let moved = |what, name: &str, from: Option<CivilDay>, to: Option<CivilDay>| MovedDay {
        what,
        name: name.into(),
        from: from.map(|day| TODAY + day),
        to: to.map(|day| TODAY + day),
    };
    assert_eq!(
        moved_days(&year, &after),
        [
            moved(DayOf::Session, "Day b1", Some(10), Some(11)),
            moved(DayOf::Session, "Day b2", Some(12), Some(13)),
            moved(DayOf::End, "B", Some(15), Some(16)),
            moved(DayOf::Start, "C", Some(20), Some(21)),
            moved(DayOf::Session, "Day c1", Some(21), Some(22)),
            moved(DayOf::End, "C", Some(21), Some(22)),
        ]
    );
    let gone = year.without("c", TODAY).unwrap();
    assert_eq!(
        moved_days(&year, &gone),
        [
            moved(DayOf::Start, "C", Some(20), None),
            moved(DayOf::Session, "Day c1", Some(21), None),
            moved(DayOf::End, "C", Some(21), None),
        ]
    );
    assert_eq!(moved_days(&gone, &year)[0], moved(DayOf::Start, "C", None, Some(20)));
}

#[test]
fn a_calendar_is_stored_and_a_broken_one_is_not_read() {
    let year = year();
    let stored = serde_json::to_string(&year).unwrap();
    assert_eq!(serde_json::from_str::<YearPlan>(&stored).unwrap(), year);
    let broken = stored.replace("\"start\":20010", "\"start\":19990");
    assert_ne!(broken, stored);
    let error = serde_json::from_str::<YearPlan>(&broken).unwrap_err().to_string();
    assert!(error.contains("overlap"), "{error}");
}
