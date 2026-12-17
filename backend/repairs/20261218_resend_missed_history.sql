-- One-time repair, run by hand AFTER migration 000005 and after a backup.
--
-- Migration 000005 stops new losses. It cannot know which older rows a device has
-- already missed, so this sends workouts and body metrics to every device again.
-- Clients keep their own newer or unsent edits (they compare versions), so the only
-- cost is one full download of the history per device.
--
-- Only the newest row per user gets the current time. The others are placed just
-- before it: clients re-read the last 2 seconds on every sync, and one shared
-- timestamp would make them download the whole history every time.
--
-- progress_photos is left out on purpose. 1.x stops syncing completely when a photo
-- file is missing on the server, so resending photo rows could do harm.
begin;
set local fittin.keep_updated_at = 'on';

update workout_logs as target
   set updated_at = case when ranked.position = 1 then now() else now() - interval '10 seconds' end
  from (select id, row_number() over (partition by user_id order by completed_at desc, id desc) as position
          from workout_logs) as ranked
 where target.id = ranked.id;

update body_metrics as target
   set updated_at = case when ranked.position = 1 then now() else now() - interval '10 seconds' end
  from (select id, row_number() over (partition by user_id order by "timestamp" desc, id desc) as position
          from body_metrics) as ranked
 where target.id = ranked.id;

commit;
