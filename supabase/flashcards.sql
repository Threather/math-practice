-- Run once in the Supabase SQL Editor, after setup.sql

-- How long each answer took, in milliseconds (empty for older answers)
alter table public.answers add column ms integer check (ms >= 0);

create or replace view public.progress with (security_invoker = true) as
  select (created_at at time zone 'utc')::date as day,
         op,
         count(*)::integer as total,
         (count(*) filter (where is_correct))::integer as correct,
         count(ms)::integer as timed,
         coalesce(sum(ms), 0)::bigint as ms_total
  from public.answers
  group by 1, 2;

-- One row per flashcard a user has seen
create table public.cards (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  op text not null check (op in ('×', '÷')),
  a integer not null,
  b integer not null,
  step integer not null check (step >= 0),
  due_at timestamptz not null,
  created_at timestamptz not null default now(),
  primary key (user_id, op, a, b)
);

-- Each user can only read and change their own cards
alter table public.cards enable row level security;
revoke all on table public.cards from anon, authenticated;
grant select, insert, update on table public.cards to authenticated;

create policy "Users can view their own cards" on public.cards
  for select to authenticated using ((select auth.uid()) = user_id);

create policy "Users can add their own cards" on public.cards
  for insert to authenticated with check ((select auth.uid()) = user_id);

create policy "Users can update their own cards" on public.cards
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
