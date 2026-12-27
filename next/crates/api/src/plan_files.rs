//! Plans from tables and plans to print, as 1.7.1 has them (`plan_table.dart` and
//! `plan_documents.dart` in `lib/src/domain/` at v1.7.1).

use std::collections::BTreeSet;

use fittin_library::Library;
use fittin_plan::program::{Day, Program, SetGroup, WeekKind, sets};
use fittin_tables::{PlanAmount, PlanDay, PlanRow, read_plan};

use crate::convert::{bad, weight};
use crate::exercises::chosen;
use crate::form::{exercise_text, new_text};
use crate::history_tables::{named, read};
use crate::progress::core_day;
use crate::wire::{
    Date, DayForm, DayPlace, Failure, GroupForm, HistoryTable, LoadForm, PlanTable, Reps, Role,
    SlotForm,
};
use crate::{Core, Shown};

const DAY_MS: i64 = 86_400_000;
/// The most bytes of a line in an iCalendar file.
const LINE: usize = 75;

impl Core {
    pub(crate) fn read_plan_table(&self, table: &HistoryTable) -> Result<PlanTable, Failure> {
        let shown = self.shown()?;
        let (check, days) = read(table, read_plan);
        let rows = days.iter().flat_map(|day| &day.rows);
        let unknown = rows.filter(|row| {
            shown.library.find(&row.exercise_id, [row.exercise.as_str()].into_iter()).is_none()
        });
        let unknown: BTreeSet<String> = unknown.map(|row| row.exercise.clone()).collect();
        Ok(PlanTable {
            check,
            days: days.iter().map(|day| day_form(day, &shown)).collect::<Result<_, _>>()?,
            unknown: unknown.into_iter().collect(),
        })
    }

    pub(crate) fn program_page(&self, id: &str) -> Result<String, Failure> {
        let (program, _) = self.wanted(id)?;
        Ok(page(&program, &self.shown()?))
    }

    pub(crate) fn day_event(&self, id: &str, at: DayPlace, on: Date) -> Result<String, Failure> {
        let (program, _) = self.wanted(id)?;
        let first = core_day(on)?;
        let block = program.blocks.get(at.block as usize);
        let week = block.and_then(|block| block.weeks.get(at.week as usize));
        let day = week.and_then(|week| week.days.get(at.day as usize));
        let day = day.ok_or_else(|| bad(format!("{id} has no day {at:?}")))?;
        let shown = self.shown()?;
        let now = self.now_ms();
        let time = now.rem_euclid(DAY_MS) / 1000;
        let clock = format!("{:02}{:02}{:02}", time / 3600, time / 60 % 60, time % 60);
        let date = |days: i64| {
            let fittin_analytics::Date { year, month, day } = fittin_analytics::Day(days).date();
            format!("{year:04}{month:02}{day:02}")
        };
        let place = format!("{}-{}-{}-{}", at.round, at.block, at.week, at.day);
        let lines = [
            "BEGIN:VCALENDAR".to_string(),
            "VERSION:2.0".to_string(),
            "PRODID:-//Fittin//Fittin 2//EN".to_string(),
            "BEGIN:VEVENT".to_string(),
            // The same for the same day on the same date, so a calendar does not hold it twice.
            format!("UID:{}", in_calendar(&format!("{id}-{place}-{}@fittin", date(first.0)))),
            format!("DTSTAMP:{}T{clock}Z", date(now.div_euclid(DAY_MS))),
            format!("DTSTART;VALUE=DATE:{}", date(first.0)),
            format!("DTEND;VALUE=DATE:{}", date(first.0 + 1)),
            format!("SUMMARY:{}", in_calendar(day.name.in_language(&shown.language))),
            format!("DESCRIPTION:{}", in_calendar(&lines_of(day, &program, &shown).join("\n"))),
            "END:VEVENT".to_string(),
            "END:VCALENDAR".to_string(),
        ];
        Ok(lines.iter().map(|line| folded(line) + "\r\n").collect())
    }
}

// ---- A table ----

fn day_form(day: &PlanDay, shown: &Shown) -> Result<DayForm, Failure> {
    let mut slots: Vec<(SlotForm, &PlanRow)> = Vec::new();
    for row in &day.rows {
        let group = group_form(row);
        match slots.last_mut() {
            // Its next sets. With another rest or note it would lose one of them.
            Some((slot, first)) if goes_on(first, row) => slot.groups.push(group),
            _ => slots.push((slot_form(row, group, &shown.library, shown)?, row)),
        }
    }
    Ok(DayForm {
        name: new_text(&day.name),
        minutes: None,
        slots: slots.into_iter().map(|(slot, _)| slot).collect(),
    })
}

fn goes_on(first: &PlanRow, next: &PlanRow) -> bool {
    let named = |row: &PlanRow| (row.exercise.clone(), row.exercise_id.clone());
    named(first) == named(next)
        && (next.rest_seconds.is_none() || next.rest_seconds == first.rest_seconds)
        && (next.note.is_empty() || next.note == first.note)
}

fn slot_form(
    row: &PlanRow,
    group: GroupForm,
    library: &Library,
    shown: &Shown,
) -> Result<SlotForm, Failure> {
    let exercise = chosen(library, &named(library, &row.exercise_id, &row.exercise))?;
    Ok(SlotForm {
        name: exercise_text(&exercise, shown),
        exercise: exercise.id,
        equipment: None,
        lift: None,
        track: None,
        groups: vec![group],
        rest_seconds: row.rest_seconds,
        note: new_text(&row.note),
        rules: Vec::new(),
        superset: None,
        tier: None,
    })
}

fn group_form(row: &PlanRow) -> GroupForm {
    GroupForm {
        role: if row.warm_up { Role::Warmup } else { Role::Work },
        sets: row.sets,
        until_rpe: false,
        reps: match row.amount {
            PlanAmount::Reps { min, max } if min == max => Reps::Fixed { reps: min },
            PlanAmount::Reps { min, max } => Reps::Range { min, max },
            PlanAmount::AtLeast(min) => Reps::Amrap { min, cap: None },
            PlanAmount::Seconds(seconds) => Reps::Seconds { seconds },
        },
        rpe: row.rpe.map(fittin_core::Rpe::value),
        load: row.weight.map_or(LoadForm::Open, |fixed| LoadForm::Fixed { weight: weight(fixed) }),
        rated: None,
        drops: Vec::new(),
    }
}

// ---- To print ----

/// The exercises of a day with their sets, one on a line. Without sets of its own a slot has
/// those of the first stage of its track.
fn lines_of(day: &Day, program: &Program, shown: &Shown) -> Vec<String> {
    let line = |slot: &fittin_plan::program::Slot| {
        let track = program.tracks.iter().find(|track| Some(&track.id) == slot.track.as_ref());
        let of_track = track.and_then(|track| track.stages.first()).map(|stage| &stage.groups);
        let groups: &[SetGroup] = match of_track {
            Some(groups) if slot.sets.is_empty() => groups,
            _ => &slot.sets,
        };
        let name = shown.title(&slot.exercise);
        if groups.is_empty() { name } else { format!("{name}: {}", sets::print(groups)) }
    };
    day.slots.iter().map(line).collect()
}

const STYLE: &str = "body{font:16px system-ui;max-width:54rem;margin:auto;padding:2rem}\
    h2{border-bottom:1px solid}li{margin:.4rem 0}small{display:block}\
    @media print{h2,h3,h4{break-after:avoid}li{break-inside:avoid}}";

/// A page of its own: it loads nothing and runs nothing.
fn page(program: &Program, shown: &Shown) -> String {
    let language = shown.language.as_str();
    let zh = language == "zh";
    let say = |en: &str, chinese: &str| if zh { chinese.to_string() } else { en.to_string() };
    let numbered = |name: &str, en: &str, chinese: &str, number: usize| match name {
        "" if zh => format!("第 {number} {chinese}"),
        "" => format!("{en} {number}"),
        name => safe(name),
    };
    let name = safe(program.name.in_language(language));
    let mut page = format!(
        "<!doctype html><html lang=\"{}\"><meta charset=\"utf-8\">\
         <meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\
         <meta http-equiv=\"Content-Security-Policy\" \
         content=\"default-src 'none';style-src 'unsafe-inline'\">\
         <style>{STYLE}</style><title>{name}</title><h1>{name}</h1><p>{}</p><p>{}</p>",
        if zh { "zh" } else { "en" },
        safe(program.description.in_language(language)),
        say(
            "wu: warm-up. %: of your max. w: your working weight. -10%: less than the top set. \
             -10%/-12%: less than the top set once it is rated, and after RPE 9 or more. @8: RPE 8. 5+: 5 or more reps.",
            "wu：热身。%：你的极限重量的百分比。w：你的工作重量。-10%：比顶组轻。\
             -10%/-12%：顶组评分后比它轻多少，以及 RPE 9 或更高时。@8：RPE 8。5+：5 次或更多。",
        ),
    );
    for (block, number) in program.blocks.iter().zip(1..) {
        let title = numbered(block.name.in_language(language), "Block", "阶段", number);
        page += &format!("<h2>{title}</h2>");
        for (week, number) in block.weeks.iter().zip(1..) {
            let kind = match week.kind {
                WeekKind::Normal => String::new(),
                WeekKind::Deload => say(" · Deload", " · 减载"),
                WeekKind::Taper => say(" · Taper", " · 赛前减量"),
                WeekKind::Test => say(" · Test", " · 测试"),
            };
            let title = numbered(week.name.in_language(language), "Week", "周", number);
            page += &format!("<h3>{title}{kind}</h3>");
            for (day, number) in week.days.iter().zip(1..) {
                let title = numbered(day.name.in_language(language), "Day", "天", number);
                page += &format!("<h4>{title}</h4><ol>");
                for (slot, line) in day.slots.iter().zip(lines_of(day, program, shown)) {
                    page += &format!("<li>{}", safe(&line));
                    if let Some(rest) = slot.rest_seconds {
                        page += &format!(" · {} {rest} s", say("rest", "休息"));
                    }
                    let note = slot.note.in_language(language);
                    if !note.is_empty() {
                        page += &format!("<small>{}</small>", safe(note));
                    }
                    page += "</li>";
                }
                page += "</ol>";
            }
        }
    }
    page + "</html>"
}

/// A text as HTML shows it.
fn safe(text: &str) -> String {
    let text = text.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;");
    text.replace('"', "&quot;")
}

/// A text as a value of iCalendar.
fn in_calendar(text: &str) -> String {
    let text = text.replace('\\', "\\\\").replace("\r\n", "\n").replace(['\n', '\r'], "\\n");
    text.replace(';', "\\;").replace(',', "\\,")
}

/// Long lines go on in the next one, after a space, and no character is cut in two.
fn folded(line: &str) -> String {
    let mut folded = String::new();
    let mut used = 0;
    for c in line.chars() {
        if used + c.len_utf8() > LINE {
            folded += "\r\n ";
            used = 1;
        }
        folded.push(c);
        used += c.len_utf8();
    }
    folded
}
