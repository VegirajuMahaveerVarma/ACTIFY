-- ACTIFY: secure user-scoped persistence foundation.
-- Apply after database/schema.sql in the Supabase SQL editor.
-- This migration prepares the schema; the current FastAPI task API remains in-memory
-- until authentication and the user-scoped repository are integrated.

alter table public.profiles
  add constraint profiles_id_auth_user_fkey
  foreign key (id) references auth.users(id) on delete cascade;

alter table public.tasks
  add column if not exists importance smallint not null default 50,
  add column if not exists progress smallint not null default 0,
  add column if not exists dependency_count integer not null default 0,
  add column if not exists priority_reason text,
  add column if not exists updated_at timestamptz not null default now();

alter table public.tasks
  add constraint tasks_status_check
    check (status in ('pending', 'in_progress', 'completed')),
  add constraint tasks_priority_check
    check (priority in ('low', 'medium', 'high')),
  add constraint tasks_importance_check
    check (importance between 0 and 100),
  add constraint tasks_progress_check
    check (progress between 0 and 100),
  add constraint tasks_completion_progress_check
    check ((status = 'completed') = (progress = 100)),
  add constraint tasks_dependency_count_check
    check (dependency_count >= 0),
  add constraint tasks_estimated_minutes_check
    check (estimated_minutes between 1 and 1440),
  add constraint tasks_user_id_auth_user_fkey
    foreign key (user_id) references auth.users(id) on delete cascade;

alter table public.schedule_items
  add constraint schedule_items_user_id_auth_user_fkey
    foreign key (user_id) references auth.users(id) on delete cascade,
  add constraint schedule_items_time_range_check
    check (end_time > start_time);

alter table public.activities
  add constraint activities_user_id_auth_user_fkey
    foreign key (user_id) references auth.users(id) on delete cascade;

create index if not exists tasks_user_status_idx
  on public.tasks (user_id, status);
create index if not exists tasks_user_deadline_idx
  on public.tasks (user_id, deadline);
create index if not exists tasks_user_priority_idx
  on public.tasks (user_id, priority);
create index if not exists schedule_items_user_start_idx
  on public.schedule_items (user_id, start_time);
create index if not exists activities_user_created_idx
  on public.activities (user_id, created_at desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists tasks_set_updated_at on public.tasks;
create trigger tasks_set_updated_at
before update on public.tasks
for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;
alter table public.tasks enable row level security;
alter table public.schedule_items enable row level security;
alter table public.activities enable row level security;

drop policy if exists "Users can read their profile" on public.profiles;
create policy "Users can read their profile"
on public.profiles for select to authenticated
using (id = (select auth.uid()));

drop policy if exists "Users can create their profile" on public.profiles;
create policy "Users can create their profile"
on public.profiles for insert to authenticated
with check (id = (select auth.uid()));

drop policy if exists "Users can update their profile" on public.profiles;
create policy "Users can update their profile"
on public.profiles for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

drop policy if exists "Users can manage their tasks" on public.tasks;
create policy "Users can manage their tasks"
on public.tasks for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

drop policy if exists "Users can read their schedule items" on public.schedule_items;
create policy "Users can read their schedule items"
on public.schedule_items for select to authenticated
using (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.tasks
    where tasks.id = schedule_items.task_id
      and tasks.user_id = (select auth.uid())
  )
);

drop policy if exists "Users can create their schedule items" on public.schedule_items;
create policy "Users can create their schedule items"
on public.schedule_items for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.tasks
    where tasks.id = schedule_items.task_id
      and tasks.user_id = (select auth.uid())
  )
);

drop policy if exists "Users can update their schedule items" on public.schedule_items;
create policy "Users can update their schedule items"
on public.schedule_items for update to authenticated
using (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.tasks
    where tasks.id = schedule_items.task_id
      and tasks.user_id = (select auth.uid())
  )
)
with check (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.tasks
    where tasks.id = schedule_items.task_id
      and tasks.user_id = (select auth.uid())
  )
);

drop policy if exists "Users can delete their schedule items" on public.schedule_items;
create policy "Users can delete their schedule items"
on public.schedule_items for delete to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "Users can manage their activities" on public.activities;
create policy "Users can manage their activities"
on public.activities for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

grant select, insert, update, delete
  on public.profiles, public.tasks, public.schedule_items, public.activities
  to authenticated;

revoke all
  on public.profiles, public.tasks, public.schedule_items, public.activities
  from anon;
