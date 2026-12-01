-- Indoor treadmill walks. Safe to re-run.
-- Paste this into the Supabase SQL editor if schema.sql was already applied.
-- Until this table exists, Lift Log keeps walks on the phone and the rest of the app still works.
-- Deleting an account removes these rows: user_id references auth.users on delete cascade.
-- segments is a JSON array of objects: {"minutes": number, "speed": number, "incline": number}
-- speed is mph. Estimated miles = sum(speed * minutes / 60).

create table if not exists public.cardio_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null default 'treadmill',
  performed_on date not null default current_date,
  notes text not null default '',
  segments jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint cardio_sessions_kind_check check (kind = 'treadmill'),
  constraint cardio_sessions_notes_len check (char_length(notes) <= 500),
  constraint cardio_sessions_segments_check check (
    jsonb_typeof(segments) = 'array'
    and jsonb_array_length(segments) between 1 and 24
  )
);

comment on table public.cardio_sessions is 'Cardio sessions for the signed-in user. Indoor treadmill walks store each segment in segments.';
comment on column public.cardio_sessions.segments is 'JSON array of {minutes, speed, incline}. speed is mph. Miles = sum(speed * minutes / 60).';

create index if not exists cardio_sessions_user_day_idx
  on public.cardio_sessions (user_id, performed_on desc, created_at desc);

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists cardio_sessions_touch_updated_at on public.cardio_sessions;
create trigger cardio_sessions_touch_updated_at
  before update on public.cardio_sessions
  for each row execute function public.touch_updated_at();

alter table public.cardio_sessions enable row level security;

revoke all on table public.cardio_sessions from anon, public;
grant select, insert, update, delete on table public.cardio_sessions to authenticated;

drop policy if exists cardio_sessions_select_own on public.cardio_sessions;
create policy cardio_sessions_select_own on public.cardio_sessions
  for select using (user_id = auth.uid());

drop policy if exists cardio_sessions_insert_own on public.cardio_sessions;
create policy cardio_sessions_insert_own on public.cardio_sessions
  for insert with check (user_id = auth.uid());

drop policy if exists cardio_sessions_update_own on public.cardio_sessions;
create policy cardio_sessions_update_own on public.cardio_sessions
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists cardio_sessions_delete_own on public.cardio_sessions;
create policy cardio_sessions_delete_own on public.cardio_sessions
  for delete using (user_id = auth.uid());
