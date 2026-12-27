//! A cardio route on its way to the account, and one that came from it. Only the app sends
//! something, and only when the lifter asked for it.

use fittin_cardio::account::{self, Arrived};
use fittin_cardio::{Metric, Metrics, Record, Source, Sport};

use crate::Core;
use crate::cardio::Activities;
use crate::wire::{Failure, RouteHere, RoutePart, RouteToSend, TakenRoute};

fn of_sport(sport: Sport) -> &'static str {
    match sport {
        Sport::Running => "cardio:running",
        Sport::Walking => "cardio:outdoor-walking",
        Sport::Cycling => "cardio:cycling",
        Sport::Hiking => "cardio:hiking",
    }
}

/// The record of a route that has none here. `None` when its numbers cannot be right.
fn record(activities: &Activities, id: &str, arrived: &Arrived, now: i64) -> Option<Record> {
    let known = |id: &str| activities.find(id).is_some();
    let activity = match arrived.sport {
        Some(sport) if !known(&arrived.activity) => of_sport(sport).to_string(),
        _ => arrived.activity.clone(),
    };
    let mut metrics = Metrics::from([(Metric::Duration, arrived.active as f64 / 1000.0)]);
    if arrived.metres > 0.0 {
        metrics.insert(Metric::Distance, arrived.metres);
    }
    let record = Record {
        id: id.to_string(),
        activity,
        name: arrived.name.clone(),
        at: arrived.at,
        metrics,
        elapsed: (arrived.elapsed > arrived.active).then(|| arrived.elapsed as f64 / 1000.0),
        note: String::new(),
        source: Source::Device,
        file: None,
    };
    let mut activity = activities.of(&record);
    // A route does not say everything the form asks for.
    activity.optional.append(&mut activity.required);
    record.check(&activity, now).ok()
}

impl Core {
    pub(crate) fn routes_here(&self) -> Result<Vec<RouteHere>, Failure> {
        let gone: Vec<String> = self
            .store
            .cardio_records()?
            .into_iter()
            .filter(|kept| kept.deleted)
            .map(|kept| kept.doc.id)
            .collect();
        let rows = self.store.cardio_routes()?.into_iter();
        Ok(rows
            .filter(|row| !gone.contains(&row.record))
            .map(|row| RouteHere { id: account::route_id(&row.record), record: row.record })
            .collect())
    }

    pub(crate) fn route_to_send(&self, id: &str) -> Result<Option<RouteToSend>, Failure> {
        let record = self.kept_record(id)?.doc;
        let route = self.route_of(id)?;
        let activities = self.activities()?;
        let activity = activities.of(&record);
        let parcel = account::pack(&record, activities.name(&activity), activity.sport, &route);
        Ok(parcel.map(|parcel| RouteToSend {
            id: parcel.id,
            session: parcel.session,
            parts: parcel
                .parts
                .into_iter()
                .map(|part| RoutePart { hash: part.hash, body: part.body })
                .collect(),
        }))
    }

    pub(crate) fn take_route(
        &mut self,
        id: &str,
        manifest: &str,
        parts: &[String],
    ) -> Result<TakenRoute, Failure> {
        let Ok(arrived) = account::unpack(id, manifest, parts) else {
            return Ok(TakenRoute::Damaged);
        };
        let now = self.now_ms();
        let records = self.store.cardio_records()?;
        let known = records.into_iter().find(|kept| account::route_id(&kept.doc.id) == id);
        if let Some(kept) = known {
            let record = kept.doc.id;
            // One that was deleted comes back: the lifter asked for it.
            self.store.delete_cardio_record(&record, false, now)?;
            if self.store.cardio_route(&record)?.is_some_and(|route| !route.is_empty()) {
                return Ok(TakenRoute::Here { record });
            }
            self.store.save_cardio_route(&record, &arrived.route)?;
            return Ok(TakenRoute::Added { record });
        }
        let Some(record) = record(&self.activities()?, id, &arrived, now) else {
            return Ok(TakenRoute::Damaged);
        };
        self.store.import_cardio(&[(record, arrived.route)], now)?;
        Ok(TakenRoute::Made { record: id.to_string() })
    }
}
