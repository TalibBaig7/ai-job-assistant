-- AI Job Application Assistant: database schema
-- Safe to re-run: types, tables and indexes are guarded, policies are dropped
-- and recreated. Run in the Supabase SQL editor or via `psql`.

create extension if not exists pgcrypto; -- gen_random_uuid()

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_type where typname = 'application_status') then
    create type public.application_status as enum (
      'saved', 'applied', 'interview', 'offer', 'rejected'
    );
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- profiles: one per user
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null unique references auth.users (id) on delete cascade,
  full_name        text,
  base_resume_text text,
  skills           text[] not null default '{}'
);

-- ---------------------------------------------------------------------------
-- jobs: postings a user has saved
-- ---------------------------------------------------------------------------
create table if not exists public.jobs (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  title       text not null,
  company     text not null,
  url         text,
  description text,
  location    text,
  created_at  timestamptz not null default now()
);

create index if not exists jobs_user_id_created_at_idx
  on public.jobs (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- applications: a user's application to a job (at most one per job)
-- ---------------------------------------------------------------------------
create table if not exists public.applications (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references auth.users (id) on delete cascade,
  job_id          uuid not null references public.jobs (id) on delete cascade,
  status          public.application_status not null default 'saved',
  match_score     smallint check (match_score between 0 and 100),
  tailored_resume text,
  cover_note      text,
  applied_at      timestamptz,
  notes           text,
  constraint applications_user_job_key unique (user_id, job_id)
);

create index if not exists applications_job_id_idx
  on public.applications (job_id);
create index if not exists applications_user_id_status_idx
  on public.applications (user_id, status);

-- ---------------------------------------------------------------------------
-- Row-level security: every row is private to its owner.
-- (select auth.uid()) is evaluated once per statement instead of per row.
-- ---------------------------------------------------------------------------
alter table public.profiles     enable row level security;
alter table public.jobs         enable row level security;
alter table public.applications enable row level security;

-- profiles
drop policy if exists "profiles_select_own" on public.profiles;
drop policy if exists "profiles_insert_own" on public.profiles;
drop policy if exists "profiles_update_own" on public.profiles;
drop policy if exists "profiles_delete_own" on public.profiles;

create policy "profiles_select_own" on public.profiles
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "profiles_delete_own" on public.profiles
  for delete to authenticated using ((select auth.uid()) = user_id);

-- jobs
drop policy if exists "jobs_select_own" on public.jobs;
drop policy if exists "jobs_insert_own" on public.jobs;
drop policy if exists "jobs_update_own" on public.jobs;
drop policy if exists "jobs_delete_own" on public.jobs;

create policy "jobs_select_own" on public.jobs
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "jobs_insert_own" on public.jobs
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "jobs_update_own" on public.jobs
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy "jobs_delete_own" on public.jobs
  for delete to authenticated using ((select auth.uid()) = user_id);

-- applications
-- Insert/update also require the referenced job to belong to the same user,
-- so a user cannot attach an application to someone else's job.
drop policy if exists "applications_select_own" on public.applications;
drop policy if exists "applications_insert_own" on public.applications;
drop policy if exists "applications_update_own" on public.applications;
drop policy if exists "applications_delete_own" on public.applications;

create policy "applications_select_own" on public.applications
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "applications_insert_own" on public.applications
  for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1 from public.jobs j
      where j.id = job_id and j.user_id = (select auth.uid())
    )
  );
create policy "applications_update_own" on public.applications
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1 from public.jobs j
      where j.id = job_id and j.user_id = (select auth.uid())
    )
  );
create policy "applications_delete_own" on public.applications
  for delete to authenticated using ((select auth.uid()) = user_id);
