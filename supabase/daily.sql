-- Run once in the Supabase SQL Editor, after flashcards.sql

-- The user's local day, so late-night practice counts for the right day
alter table public.answers add column day date not null default (now() at time zone 'utc')::date;
update public.answers set day = (created_at at time zone 'utc')::date;

create or replace view public.progress with (security_invoker = true) as
  select day,
         op,
         count(*)::integer as total,
         (count(*) filter (where is_correct))::integer as correct,
         count(ms)::integer as timed,
         coalesce(sum(ms), 0)::bigint as ms_total
  from public.answers
  group by day, op;

-- How often each question was missed
create view public.mistakes with (security_invoker = true) as
  select op, a, b,
         count(*)::integer as total,
         (count(*) filter (where not is_correct))::integer as wrong
  from public.answers
  group by op, a, b
  having count(*) filter (where not is_correct) > 0;

revoke all on table public.mistakes from anon, authenticated;
grant select on table public.mistakes to authenticated;
