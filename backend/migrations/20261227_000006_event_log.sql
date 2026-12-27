-- The account of Fittin 2.0: a list of events that only grows, beside the tables of 1.x,
-- which stay as they are. How devices use it is written in next/crates/sync-protocol.
begin;

-- The number of the last event of each account. Its row is locked while a device syncs, so
-- the numbers have no holes and nobody reads past an event that is not there yet.
create table if not exists sync_heads (
  user_id text primary key references users(id) on delete cascade,
  last_seq bigint not null default 0,
  bytes bigint not null default 0
);

create table if not exists sync_events (
  user_id text not null references users(id) on delete cascade,
  seq bigint not null,
  -- Made by the device. The same event sent twice is one.
  id text not null,
  -- As the device wrote it. json and not jsonb: numbers and names stay as they are.
  event json not null,
  arrived_at timestamptz not null default now(),
  primary key (user_id, seq),
  unique (user_id, id)
);

create table if not exists sync_devices (
  user_id text not null references users(id) on delete cascade,
  id text not null,
  name text not null,
  seen_at timestamptz not null default now(),
  primary key (user_id, id)
);

commit;
