//! The activities: what each is called, what it asks for and whether it has a route. The
//! built-in ones are those of 1.x, with the same ids.

use serde::{Deserialize, Serialize};

use crate::metric::Metric;

pub const MAX_NAME: usize = 80;
/// What a record is of when nothing says more.
pub const OTHER: &str = "cardio:generic";

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Icon {
    Run,
    Incline,
    Bike,
    Row,
    Stairs,
    Swim,
    Elliptical,
    Generic,
}

/// How someone moves outdoors. An activity with one has a route.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Sport {
    Running,
    Walking,
    Cycling,
    Hiking,
}

impl Sport {
    /// In metres per second. A position that is further away than this allows is a mistake
    /// of the receiver.
    pub const fn fastest(self) -> f64 {
        match self {
            Self::Running => 12.0,
            Self::Walking => 5.0,
            Self::Cycling => 35.0,
            Self::Hiking => 7.0,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct Names {
    #[serde(default)]
    pub en: String,
    #[serde(default)]
    pub zh: String,
}

impl Names {
    pub fn new(en: &str, zh: &str) -> Self {
        Self { en: en.to_string(), zh: zh.to_string() }
    }

    /// The name in `en` or `zh`; the other one when it has none.
    pub fn in_language(&self, language: &str) -> &str {
        let (wanted, other) =
            if language == "zh" { (&self.zh, &self.en) } else { (&self.en, &self.zh) };
        if wanted.is_empty() { other } else { wanted }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Activity {
    pub id: String,
    pub names: Names,
    pub icon: Icon,
    /// `None`: it has no route, and a clock is all there is to record.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub sport: Option<Sport>,
    /// A record without them is not saved. The time is always one of them.
    pub required: Vec<Metric>,
    pub optional: Vec<Metric>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum ActivityWrong {
    #[error("an activity needs a name")]
    NoName,
    #[error("a name has at most {MAX_NAME} characters, on one line")]
    Name,
}

/// How it is said how fast an activity is.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Tempo {
    Speed,
    /// The time for so many metres.
    Pace(u32),
}

impl Activity {
    /// As the people who do it say it: cyclists in kilometres an hour, rowers by 500 metres,
    /// swimmers by 100, everyone else by the kilometre.
    pub fn tempo(&self) -> Tempo {
        match self.icon {
            Icon::Bike => Tempo::Speed,
            Icon::Row => Tempo::Pace(500),
            Icon::Swim => Tempo::Pace(100),
            _ => Tempo::Pace(1000),
        }
    }

    pub fn allows(&self, metric: Metric) -> bool {
        self.required.contains(&metric) || self.optional.contains(&metric)
    }

    /// The activity as it is kept: names without spaces around them, the time always
    /// required, every metric once and in the usual order. Or everything that is wrong.
    pub fn check(mut self) -> Result<Self, Vec<ActivityWrong>> {
        self.names = Names::new(self.names.en.trim(), self.names.zh.trim());
        let required =
            |metric: &Metric| *metric == Metric::Duration || self.required.contains(metric);
        let optional = |metric: &Metric| !required(metric) && self.optional.contains(metric);
        let (required, optional) = (
            Metric::ALL.into_iter().filter(required).collect(),
            Metric::ALL.into_iter().filter(optional).collect(),
        );
        (self.required, self.optional) = (required, optional);

        let names = [&self.names.en, &self.names.zh];
        let mut wrong = Vec::new();
        if names.iter().all(|name| name.is_empty()) {
            wrong.push(ActivityWrong::NoName);
        }
        let fits = |name: &&String| {
            name.chars().count() <= MAX_NAME && !name.chars().any(char::is_control)
        };
        if !names.iter().all(fits) {
            wrong.push(ActivityWrong::Name);
        }
        if wrong.is_empty() { Ok(self) } else { Err(wrong) }
    }

    /// What a form asks for: whether each is required. The speed and the pace are left out
    /// when the distance is asked for, as they follow from it, unless they are required.
    pub fn fields(&self) -> Vec<(Metric, bool)> {
        let follows = |metric: Metric| metric.is_calculated() && self.allows(Metric::Distance);
        let asked = Metric::ALL.into_iter().filter_map(|metric| {
            let required = self.required.contains(&metric);
            (required || self.optional.contains(&metric) && !follows(metric))
                .then_some((metric, required))
        });
        asked.collect()
    }
}

/// The activities that come with the app, in the order of 1.x.
pub fn built_in() -> Vec<Activity> {
    use Icon::{Bike, Elliptical, Generic, Incline as Slope, Row, Run, Stairs, Swim};
    use Metric::{
        Ascent, Cadence, Calories, Distance, Duration, HeartRate, Incline, MaxHeartRate, Pace,
        PoolLength, Power, Resistance, Speed, Steps, Strokes,
    };
    use Sport::{Cycling, Hiking, Running, Walking};

    let activity = |id: &str, en, zh, icon, sport, required: &[Metric], optional: &[Metric]| {
        let required = [&[Duration], required].concat();
        let id = format!("cardio:{id}");
        Activity { id, names: Names::new(en, zh), icon, sport, required, optional: optional.into() }
    };
    /// What every machine and class can say.
    const EFFORT: [Metric; 3] = [HeartRate, MaxHeartRate, Calories];
    let with = |more: &[Metric]| [more, &EFFORT].concat();
    let everything = &Metric::ALL[1..];

    let run = Some(Running);
    vec![
        activity(
            "running",
            "Running",
            "跑步",
            Run,
            run,
            &[Distance],
            &[Speed, Pace, HeartRate, MaxHeartRate, Cadence, Ascent, Calories],
        ),
        activity(
            "incline-walking",
            "Incline walking",
            "爬坡走",
            Slope,
            None,
            &[Speed, Incline],
            &[Distance, HeartRate, Calories, Steps],
        ),
        activity(
            "cycling",
            "Cycling",
            "骑行",
            Bike,
            Some(Cycling),
            &[],
            &[Distance, Speed, HeartRate, Cadence, Ascent, Power, Calories],
        ),
        activity(
            "rowing",
            "Rowing",
            "划船机",
            Row,
            None,
            &[],
            &[Distance, Pace, Strokes, Power, Resistance, HeartRate, Calories],
        ),
        activity(
            "stairs",
            "Stair climbing",
            "爬楼",
            Stairs,
            None,
            &[],
            &[Steps, HeartRate, Calories],
        ),
        activity(
            "swimming",
            "Swimming",
            "游泳",
            Swim,
            None,
            &[Distance],
            &[Pace, PoolLength, HeartRate, Calories],
        ),
        activity(
            "elliptical",
            "Elliptical",
            "椭圆机",
            Elliptical,
            None,
            &[],
            &[Distance, Resistance, HeartRate, Cadence, Calories],
        ),
        activity(
            "treadmill-running",
            "Treadmill run",
            "跑步机跑步",
            Run,
            None,
            &[],
            &with(&[Distance, Speed, Pace, Incline, Cadence]),
        ),
        activity(
            "outdoor-walking",
            "Outdoor walking",
            "户外步行",
            Slope,
            Some(Walking),
            &[],
            &with(&[Distance, Speed, Steps, Ascent]),
        ),
        activity(
            "hiking",
            "Hiking",
            "徒步登山",
            Slope,
            Some(Hiking),
            &[],
            &with(&[Distance, Ascent, Steps]),
        ),
        activity(
            "trail-running",
            "Trail running",
            "越野跑",
            Run,
            run,
            &[],
            &with(&[Distance, Pace, Ascent, Cadence]),
        ),
        activity(
            "indoor-cycling",
            "Indoor cycling",
            "动感单车",
            Bike,
            None,
            &[],
            &with(&[Distance, Cadence, Resistance, Power]),
        ),
        activity(
            "air-bike",
            "Air bike",
            "风阻单车",
            Bike,
            None,
            &[],
            &with(&[Distance, Cadence, Power]),
        ),
        activity(
            "recumbent-bike",
            "Recumbent bike",
            "卧式健身车",
            Bike,
            None,
            &[],
            &with(&[Distance, Cadence, Resistance, Power]),
        ),
        activity(
            "ski-erg",
            "Ski erg",
            "滑雪机",
            Row,
            None,
            &[],
            &with(&[Distance, Strokes, Power, Resistance]),
        ),
        activity(
            "stair-machine",
            "Stair machine",
            "登阶机",
            Stairs,
            None,
            &[],
            &with(&[Steps, Cadence, Resistance]),
        ),
        activity("jump-rope", "Jump rope", "跳绳", Generic, None, &[], &with(&[Steps, Cadence])),
        activity("battle-ropes", "Battle ropes", "战绳", Generic, None, &[], &EFFORT),
        activity("boxing", "Boxing", "拳击体能", Generic, None, &[], &EFFORT),
        activity("aerobics", "Aerobics", "健身操", Generic, None, &[], &EFFORT),
        activity("dance", "Dance", "健身舞蹈", Generic, None, &[], &EFFORT),
        activity("circuit-training", "Circuit", "体能循环训练", Generic, None, &[], &EFFORT),
        activity("sled-conditioning", "Sled", "雪橇体能", Generic, None, &[], &with(&[Distance])),
        activity("step-aerobics", "Step aerobics", "踏板操", Stairs, None, &[], &with(&[Steps])),
        activity(
            "cross-country-skiing",
            "Cross-country skiing",
            "越野滑雪",
            Generic,
            None,
            &[],
            &with(&[Distance, Ascent, Speed]),
        ),
        activity("generic", "Other cardio", "其它有氧", Generic, None, &[], everything),
    ]
}

#[cfg(test)]
mod tests {
    use super::*;

    fn find(id: &str) -> Activity {
        built_in().into_iter().find(|activity| activity.id == id).unwrap()
    }

    #[test]
    fn there_are_26_and_five_have_a_route() {
        let all = built_in();
        assert_eq!(all.len(), 26);
        let outdoors: Vec<_> =
            all.iter().filter_map(|a| a.sport.map(|sport| (a.id.as_str(), sport))).collect();
        let expected = [
            ("cardio:running", Sport::Running),
            ("cardio:cycling", Sport::Cycling),
            ("cardio:outdoor-walking", Sport::Walking),
            ("cardio:hiking", Sport::Hiking),
            ("cardio:trail-running", Sport::Running),
        ];
        assert_eq!(outdoors, expected);
        for activity in &all {
            assert!(!activity.names.en.is_empty() && !activity.names.zh.is_empty());
            assert_eq!(activity.required[0], Metric::Duration, "{}", activity.id);
            assert!(activity.optional.iter().all(|metric| !activity.required.contains(metric)));
        }
        let ids: std::collections::BTreeSet<_> = all.iter().map(|a| &a.id).collect();
        assert_eq!(ids.len(), 26);
        assert!(ids.contains(&OTHER.to_string()));
    }

    #[test]
    fn a_form_asks_for_what_the_activity_needs() {
        use Metric::*;
        let required = |id| -> Vec<Metric> {
            find(id).fields().iter().filter(|(_, required)| *required).map(|(m, _)| *m).collect()
        };
        assert_eq!(required("cardio:running"), [Duration, Distance]);
        assert_eq!(required("cardio:incline-walking"), [Duration, Speed, Incline]);
        assert_eq!(required("cardio:boxing"), [Duration]);
        // The pace of a run follows from the rest; that of a class is not asked for.
        let run: Vec<Metric> = find("cardio:running").fields().iter().map(|(m, _)| *m).collect();
        assert_eq!(run, [Duration, Distance, HeartRate, MaxHeartRate, Cadence, Ascent, Calories]);
        let other = find(OTHER).fields();
        assert_eq!(other.len(), 13, "everything but the speed and the pace");
        let no_distance = Activity { optional: vec![Pace], ..find("cardio:boxing") };
        assert_eq!(no_distance.fields(), [(Duration, true), (Pace, false)]);
    }

    #[test]
    fn everyone_says_it_in_their_own_way() {
        assert_eq!(find("cardio:air-bike").tempo(), Tempo::Speed);
        assert_eq!(find("cardio:ski-erg").tempo(), Tempo::Pace(500));
        assert_eq!(find("cardio:swimming").tempo(), Tempo::Pace(100));
        assert_eq!(find("cardio:hiking").tempo(), Tempo::Pace(1000));
    }

    #[test]
    fn an_activity_is_tidied_when_it_is_kept() {
        let own = Activity {
            id: "own".into(),
            names: Names::new("  Rucking ", " "),
            icon: Icon::Incline,
            sport: Some(Sport::Hiking),
            required: vec![Metric::Distance, Metric::Distance],
            optional: vec![Metric::Calories, Metric::Distance, Metric::Duration],
        };
        let kept = own.clone().check().unwrap();
        assert_eq!(kept.names, Names::new("Rucking", ""));
        assert_eq!(kept.required, [Metric::Duration, Metric::Distance]);
        assert_eq!(kept.optional, [Metric::Calories]);
        assert_eq!(kept.names.in_language("zh"), "Rucking");
        let names = |en: &str, zh: &str| {
            Activity { names: Names::new(en, zh), ..own.clone() }.check().err().unwrap_or_default()
        };
        assert_eq!(names("", "  "), [ActivityWrong::NoName]);
        assert_eq!(names(&"x".repeat(80), &"字".repeat(80)), []);
        assert_eq!(names("Ruck", &"字".repeat(81)), [ActivityWrong::Name]);
        assert_eq!(names("Ruck\nmarch", ""), [ActivityWrong::Name]);
    }

    #[test]
    fn a_name_is_in_the_language_of_the_app() {
        let names = Names::new("Running", "跑步");
        assert_eq!((names.in_language("en"), names.in_language("zh")), ("Running", "跑步"));
        assert_eq!(Names::new("", "快走").in_language("en"), "快走");
    }

    #[test]
    fn what_is_kept_can_be_read_again() {
        for activity in built_in() {
            let json = serde_json::to_string(&activity).unwrap();
            assert_eq!(serde_json::from_str::<Activity>(&json).unwrap(), activity);
        }
        let json = serde_json::to_string(&find("cardio:boxing")).unwrap();
        assert!(json.contains(r#""icon":"generic""#) && !json.contains("sport"), "{json}");
    }
}
