-- مهامّ (Mahamm) — Projects & Tasks backend schema
create extension if not exists "pgcrypto";

do $$ begin create type app_role as enum ('admin','manager','member','viewer'); exception when duplicate_object then null; end $$;
do $$ begin create type task_status as enum ('todo','done','issue'); exception when duplicate_object then null; end $$;
do $$ begin create type note_kind as enum ('text','image','audio'); exception when duplicate_object then null; end $$;
do $$ begin create type notif_kind as enum ('assigned','status_changed','note_added','system'); exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text not null default '',
  role app_role not null default 'member',
  is_active boolean not null default true,
  avatar_color int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text default '',
  color text default '#7C5CFF',
  owner_id uuid references public.profiles(id) on delete set null,
  created_by uuid references public.profiles(id) on delete set null,
  is_archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.project_members (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role app_role not null default 'member',
  created_at timestamptz not null default now(),
  unique (project_id, user_id)
);

create table if not exists public.task_lists (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  title text not null,
  description text default '',
  position int not null default 0,
  is_private boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.list_visibility (
  id uuid primary key default gen_random_uuid(),
  list_id uuid not null references public.task_lists(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  can_view boolean not null default true,
  unique (list_id, user_id)
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  list_id uuid not null references public.task_lists(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  title text not null,
  description text default '',
  status task_status not null default 'todo',
  assignee_id uuid references public.profiles(id) on delete set null,
  due_date date,
  position int not null default 0,
  is_private boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists tasks_list_idx on public.tasks(list_id);
create index if not exists tasks_assignee_idx on public.tasks(assignee_id);
create index if not exists tasks_project_idx on public.tasks(project_id);

create table if not exists public.task_assignments (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  assigned_by uuid references public.profiles(id) on delete set null,
  is_active boolean not null default true,
  assigned_at timestamptz not null default now(),
  unique (task_id, user_id)
);

create table if not exists public.task_visibility (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  can_view boolean not null default true,
  unique (task_id, user_id)
);

create table if not exists public.task_notes (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  author_id uuid references public.profiles(id) on delete set null,
  kind note_kind not null default 'text',
  body text default '',
  media_path text,
  duration_seconds int,
  created_at timestamptz not null default now()
);
create index if not exists task_notes_task_idx on public.task_notes(task_id);

create table if not exists public.task_status_log (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  from_status task_status,
  to_status task_status not null,
  changed_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind notif_kind not null default 'system',
  title text not null,
  body text default '',
  task_id uuid references public.tasks(id) on delete cascade,
  project_id uuid references public.projects(id) on delete cascade,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on public.notifications(user_id, is_read);

create or replace function public.current_role() returns app_role
language sql stable security definer set search_path = public as $$
  select coalesce((select role from public.profiles where id = auth.uid()), 'viewer'::app_role);
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin' and is_active);
$$;

create or replace function public.is_active_user() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and is_active);
$$;

create or replace function public.can_manage_project(p_project uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_admin() or exists (
    select 1 from public.project_members pm
    where pm.project_id = p_project and pm.user_id = auth.uid() and pm.role in ('manager','admin')
  ) or exists (select 1 from public.projects p where p.id = p_project and p.created_by = auth.uid());
$$;

create or replace function public.is_project_member(p_project uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_admin() or exists (
    select 1 from public.project_members pm where pm.project_id = p_project and pm.user_id = auth.uid()
  ) or exists (select 1 from public.projects p where p.id = p_project and p.created_by = auth.uid());
$$;

create or replace function public.can_view_list(p_list uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select case
    when auth.uid() is null then false
    when public.is_admin() then true
    when not public.is_active_user() then false
    else (
      select case
        when l.created_by = auth.uid() then true
        when public.can_manage_project(l.project_id) then true
        when not public.is_project_member(l.project_id) then false
        when l.is_private then exists (
          select 1 from public.list_visibility v
          where v.list_id = l.id and v.user_id = auth.uid() and v.can_view
        )
        else true
      end
      from public.task_lists l where l.id = p_list
    )
  end;
$$;

create or replace function public.can_view_task(p_task uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select case
    when auth.uid() is null then false
    when public.is_admin() then true
    when not public.is_active_user() then false
    else (
      select case
        when t.created_by = auth.uid() then true
        when t.assignee_id = auth.uid() then true
        when public.can_manage_project(t.project_id) then true
        when public.can_view_list(t.list_id) is not true then false
        when t.is_private then exists (
          select 1 from public.task_visibility v
          where v.task_id = t.id and v.user_id = auth.uid() and v.can_view
        )
        else true
      end
      from public.tasks t where t.id = p_task
    )
  end;
$$;

create or replace view public.list_progress as
select l.id as list_id, l.project_id,
       count(t.id) as total_tasks,
       count(t.id) filter (where t.status <> 'todo') as done_tasks,
       coalesce(round(100.0 * count(t.id) filter (where t.status <> 'todo') / nullif(count(t.id),0)), 0) as percent
from public.task_lists l
left join public.tasks t on t.list_id = l.id
group by l.id, l.project_id;

create or replace view public.project_progress as
select p.id as project_id,
       count(t.id) as total_tasks,
       count(t.id) filter (where t.status <> 'todo') as done_tasks,
       coalesce(round(100.0 * count(t.id) filter (where t.status <> 'todo') / nullif(count(t.id),0)), 0) as percent
from public.projects p
left join public.tasks t on t.project_id = p.id
group by p.id;

create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at = now(); return new; end $$;

drop trigger if exists trg_touch_projects on public.projects;
create trigger trg_touch_projects before update on public.projects for each row execute function public.touch_updated_at();
drop trigger if exists trg_touch_lists on public.task_lists;
create trigger trg_touch_lists before update on public.task_lists for each row execute function public.touch_updated_at();
drop trigger if exists trg_touch_tasks on public.tasks;
create trigger trg_touch_tasks before update on public.tasks for each row execute function public.touch_updated_at();

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email,'@',1)), coalesce(new.email,''), 'member')
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.log_status_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (new.status is distinct from old.status) then
    insert into public.task_status_log(task_id, from_status, to_status, changed_by)
    values (new.id, old.status, new.status, auth.uid());
    if new.assignee_id is not null and new.assignee_id <> coalesce(auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid) then
      insert into public.notifications(user_id, kind, title, body, task_id, project_id)
      values (new.assignee_id, 'status_changed', 'تغيّرت حالة تاسك', new.title, new.id, new.project_id);
    end if;
  end if;
  if (new.assignee_id is distinct from old.assignee_id and new.assignee_id is not null) then
    insert into public.task_assignments(task_id, user_id, assigned_by, is_active)
    values (new.id, new.assignee_id, auth.uid(), true)
    on conflict (task_id, user_id) do update set is_active = true, assigned_by = auth.uid();
    insert into public.notifications(user_id, kind, title, body, task_id, project_id)
    values (new.assignee_id, 'assigned', 'تاسك جديدة مسندة لك', new.title, new.id, new.project_id);
  end if;
  return new;
end $$;

drop trigger if exists trg_log_status on public.tasks;
create trigger trg_log_status after update on public.tasks for each row execute function public.log_status_change();

create or replace function public.notify_new_task() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.task_status_log(task_id, from_status, to_status, changed_by)
  values (new.id, null, new.status, auth.uid());
  if new.assignee_id is not null then
    insert into public.task_assignments(task_id, user_id, assigned_by, is_active)
    values (new.id, new.assignee_id, auth.uid(), true)
    on conflict (task_id, user_id) do nothing;
    insert into public.notifications(user_id, kind, title, body, task_id, project_id)
    values (new.assignee_id, 'assigned', 'تاسك جديدة مسندة لك', new.title, new.id, new.project_id);
  end if;
  return new;
end $$;

drop trigger if exists trg_notify_new_task on public.tasks;
create trigger trg_notify_new_task after insert on public.tasks for each row execute function public.notify_new_task();

alter table public.profiles enable row level security;
alter table public.projects enable row level security;
alter table public.project_members enable row level security;
alter table public.task_lists enable row level security;
alter table public.list_visibility enable row level security;
alter table public.tasks enable row level security;
alter table public.task_assignments enable row level security;
alter table public.task_visibility enable row level security;
alter table public.task_notes enable row level security;
alter table public.task_status_log enable row level security;
alter table public.notifications enable row level security;

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin() or public.is_active_user());
drop policy if exists profiles_insert_admin on public.profiles;
create policy profiles_insert_admin on public.profiles for insert to authenticated
  with check (public.is_admin() or id = auth.uid());
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (public.is_admin() or id = auth.uid()) with check (public.is_admin() or id = auth.uid());

drop policy if exists projects_select on public.projects;
create policy projects_select on public.projects for select to authenticated
  using (public.is_admin() or public.is_project_member(id) or owner_id = auth.uid());
drop policy if exists projects_insert on public.projects;
create policy projects_insert on public.projects for insert to authenticated
  with check (public.is_admin() or public.current_role() in ('manager','member'));
drop policy if exists projects_update on public.projects;
create policy projects_update on public.projects for update to authenticated
  using (public.can_manage_project(id)) with check (public.can_manage_project(id));
drop policy if exists projects_delete on public.projects;
create policy projects_delete on public.projects for delete to authenticated
  using (public.is_admin() or created_by = auth.uid());

drop policy if exists pm_select on public.project_members;
create policy pm_select on public.project_members for select to authenticated
  using (public.is_admin() or user_id = auth.uid() or public.can_manage_project(project_id));
drop policy if exists pm_write on public.project_members;
create policy pm_write on public.project_members for all to authenticated
  using (public.can_manage_project(project_id)) with check (public.can_manage_project(project_id));

drop policy if exists lists_select on public.task_lists;
create policy lists_select on public.task_lists for select to authenticated using (public.can_view_list(id) or created_by = auth.uid());
drop policy if exists lists_insert on public.task_lists;
create policy lists_insert on public.task_lists for insert to authenticated
  with check (public.is_project_member(project_id) and public.current_role() <> 'viewer');
drop policy if exists lists_update on public.task_lists;
create policy lists_update on public.task_lists for update to authenticated
  using (public.can_manage_project(project_id) or created_by = auth.uid())
  with check (public.can_manage_project(project_id) or created_by = auth.uid());
drop policy if exists lists_delete on public.task_lists;
create policy lists_delete on public.task_lists for delete to authenticated
  using (public.can_manage_project(project_id) or created_by = auth.uid());

drop policy if exists lv_select on public.list_visibility;
create policy lv_select on public.list_visibility for select to authenticated
  using (public.is_admin() or user_id = auth.uid() or exists (
    select 1 from public.task_lists l where l.id = list_id and public.can_manage_project(l.project_id)));
drop policy if exists lv_write on public.list_visibility;
create policy lv_write on public.list_visibility for all to authenticated
  using (exists (select 1 from public.task_lists l where l.id = list_id and public.can_manage_project(l.project_id)))
  with check (exists (select 1 from public.task_lists l where l.id = list_id and public.can_manage_project(l.project_id)));

drop policy if exists tasks_select on public.tasks;
create policy tasks_select on public.tasks for select to authenticated using (public.can_view_task(id) or created_by = auth.uid());
drop policy if exists tasks_insert on public.tasks;
create policy tasks_insert on public.tasks for insert to authenticated
  with check (public.can_view_list(list_id) and public.current_role() <> 'viewer');
drop policy if exists tasks_update on public.tasks;
create policy tasks_update on public.tasks for update to authenticated
  using (public.can_view_task(id) and public.current_role() <> 'viewer')
  with check (public.can_view_task(id));
drop policy if exists tasks_delete on public.tasks;
create policy tasks_delete on public.tasks for delete to authenticated
  using (public.can_manage_project(project_id) or created_by = auth.uid());

drop policy if exists ta_select on public.task_assignments;
create policy ta_select on public.task_assignments for select to authenticated using (public.can_view_task(task_id));
drop policy if exists ta_write on public.task_assignments;
create policy ta_write on public.task_assignments for all to authenticated
  using (public.can_view_task(task_id)) with check (public.can_view_task(task_id));

drop policy if exists tv_select on public.task_visibility;
create policy tv_select on public.task_visibility for select to authenticated
  using (public.is_admin() or user_id = auth.uid() or exists (
    select 1 from public.tasks t where t.id = task_id and public.can_manage_project(t.project_id)));
drop policy if exists tv_write on public.task_visibility;
create policy tv_write on public.task_visibility for all to authenticated
  using (exists (select 1 from public.tasks t where t.id = task_id and public.can_manage_project(t.project_id)))
  with check (exists (select 1 from public.tasks t where t.id = task_id and public.can_manage_project(t.project_id)));

drop policy if exists notes_select on public.task_notes;
create policy notes_select on public.task_notes for select to authenticated using (public.can_view_task(task_id));
drop policy if exists notes_insert on public.task_notes;
create policy notes_insert on public.task_notes for insert to authenticated
  with check (public.can_view_task(task_id) and author_id = auth.uid());
drop policy if exists notes_delete on public.task_notes;
create policy notes_delete on public.task_notes for delete to authenticated
  using (author_id = auth.uid() or public.is_admin());

drop policy if exists tsl_select on public.task_status_log;
create policy tsl_select on public.task_status_log for select to authenticated using (public.can_view_task(task_id));

drop policy if exists notif_select on public.notifications;
create policy notif_select on public.notifications for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
drop policy if exists notif_update on public.notifications;
create policy notif_update on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

insert into storage.buckets (id, name, public) values ('task-media','task-media',false) on conflict (id) do nothing;

drop policy if exists task_media_read on storage.objects;
create policy task_media_read on storage.objects for select to authenticated using (bucket_id = 'task-media');
drop policy if exists task_media_write on storage.objects;
create policy task_media_write on storage.objects for insert to authenticated
  with check (bucket_id = 'task-media' and public.current_role() <> 'viewer');
drop policy if exists task_media_delete on storage.objects;
create policy task_media_delete on storage.objects for delete to authenticated
  using (bucket_id = 'task-media' and owner = auth.uid());

alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.tasks;

-- today's focus ("هشتغل عليه النهاردة")
create table if not exists public.task_focus (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  focus_date date not null default current_date,
  created_at timestamptz not null default now(),
  unique (task_id, user_id, focus_date)
);
alter table public.task_focus enable row level security;
drop policy if exists focus_all on public.task_focus;
create policy focus_all on public.task_focus for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
