-- Short optional notes on a user's exercises. Safe to re-run.
-- Paste this into the Supabase SQL editor if schema.sql was already applied.
-- Until this column exists, Lift Log keeps notes on the phone and the rest of the app still works.

alter table public.exercises add column if not exists notes text;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'exercises_notes_len'
  ) then
    alter table public.exercises
      add constraint exercises_notes_len
      check (notes is null or char_length(notes) <= 300);
  end if;
end $$;
