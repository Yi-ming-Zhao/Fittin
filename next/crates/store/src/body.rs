//! Measurements of the body, and what is known about progress photos.

use fittin_body::{Measurement, Photo};

use crate::documents::{self, Kept};
use crate::{Result, Store};

const MEASUREMENTS: &str = "measurements";
const PHOTOS: &str = "photos";

impl Store {
    pub fn save_measurement(&mut self, measurement: &Measurement, now_ms: i64) -> Result<()> {
        let key = (measurement.id.as_str(), measurement.at);
        documents::save(&self.conn, MEASUREMENTS, key, measurement, now_ms)
    }

    /// Deletes a measurement, or takes that back. `false` when nothing changed.
    pub fn delete_measurement(&mut self, id: &str, deleted: bool, now_ms: i64) -> Result<bool> {
        documents::set_deleted(&self.conn, MEASUREMENTS, id, deleted, now_ms)
    }

    pub fn measurement(&self, id: &str) -> Result<Option<Kept<Measurement>>> {
        documents::find(&self.conn, MEASUREMENTS, id)
    }

    /// Newest first.
    pub fn measurements(&self) -> Result<Vec<Measurement>> {
        documents::there(&self.conn, MEASUREMENTS)
    }

    pub fn save_photo(&mut self, photo: &Photo, now_ms: i64) -> Result<()> {
        documents::save(&self.conn, PHOTOS, (&photo.id, photo.at), photo, now_ms)
    }

    /// `false` when there is no such photo.
    pub fn delete_photo(&mut self, id: &str, now_ms: i64) -> Result<bool> {
        documents::set_deleted(&self.conn, PHOTOS, id, true, now_ms)
    }

    /// Newest first.
    pub fn photos(&self) -> Result<Vec<Photo>> {
        documents::there(&self.conn, PHOTOS)
    }
}
