-- Run once in the Supabase dashboard: SQL Editor > New query > paste > Run

create table public.answers (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  op text not null check (op in ('+', '−', '×', '÷')),
  a integer not null,
  b integer not null,
  given numeric not null,
  is_correct boolean not null,
  created_at timestamptz not null default now()
);

create index answers_user_created_idx on public.answers (user_id, created_at);

-- Each user can only read and add their own answers
alter table public.answers enable row level security;
revoke all on table public.answers from anon, authenticated;
grant select, insert on table public.answers to authenticated;

create policy "Users can view their own answers" on public.answers
  for select to authenticated using ((select auth.uid()) = user_id);

create policy "Users can add their own answers" on public.answers
  for insert to authenticated with check ((select auth.uid()) = user_id);

-- Totals per day (UTC) and operation; security_invoker keeps the rules above in force
create view public.progress with (security_invoker = true) as
  select (created_at at time zone 'utc')::date as day,
         op,
         count(*)::integer as total,
         (count(*) filter (where is_correct))::integer as correct
  from public.answers
  group by 1, 2;

revoke all on table public.progress from anon, authenticated;
grant select on table public.progress to authenticated;
