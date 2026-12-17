-- updated_at is the pull cursor of every 1.x client, so it must say when a row
-- ARRIVED here, not when the training happened.
--
-- Clients send updated_at = completed_at for workouts (and the measurement or
-- capture time for body metrics and photos). A workout uploaded late, or edited
-- later, therefore landed behind the cursor of every other device and was never
-- downloaded. Stamping in the database covers the API, deletes and the importer,
-- and needs no client update: clients already take their cursor from the rows.
begin;

create or replace function fittin_stamp_arrival() returns trigger
language plpgsql as $$
begin
  -- Only backend/repairs/*.sql sets this, for its own transaction.
  if coalesce(current_setting('fittin.keep_updated_at', true), '') <> 'on' then
    new.updated_at := clock_timestamp();
  end if;
  return new;
end;
$$;

do $$
declare
  synced text;
begin
  foreach synced in array array[
    'plans', 'plan_instances', 'workout_logs', 'body_metrics',
    'progress_photos', 'user_content'
  ] loop
    execute format('drop trigger if exists stamp_arrival on %I', synced);
    execute format(
      'create trigger stamp_arrival before insert or update on %I
         for each row execute function fittin_stamp_arrival()', synced);
    -- A device clock set ahead left rows in the future. They pushed cursors past
    -- everything uploaded since. The trigger restamps them with the real time.
    execute format('update %I set updated_at = updated_at where updated_at > now()', synced);
  end loop;
end;
$$;

commit;
