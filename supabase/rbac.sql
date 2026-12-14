-- نظام صلاحيات كامل: كتالوج صلاحيات + رولز مخصصة + تطبيقها في RLS
-- الأدمن (role=admin في profiles) بيعمل رولز ويوزّعها؛ الأدوار الأربعة الأساسية
-- بتفضل موجودة كـpresets، ودور المالك غير قابل للتعديل أو الإزالة.

create table if not exists public.app_permissions (
  key text primary key,
  label text not null,
  grp text not null default 'general',
  position int not null default 0
);

insert into public.app_permissions (key, label, grp, position) values
  ('view_project',    'يشوف المشروع',            'project', 10),
  ('edit_project',    'يعدّل المشروع',           'project', 20),
  ('delete_project',  'يحذف المشروع',            'project', 30),
  ('create_list',     'ينشئ ليستة',              'list',    40),
  ('edit_list',       'يعدّل ليستة',             'list',    50),
  ('delete_list',     'يحذف ليستة',              'list',    60),
  ('create_task',     'ينشئ تاسك',               'task',    70),
  ('edit_task',       'يعدّل تاسك',              'task',    80),
  ('delete_task',     'يحذف تاسك',               'task',    90),
  ('change_status',   'يغيّر الحالة',            'task',   100),
  ('assign_task',     'يسند تاسك',               'task',   110),
  ('comment_task',    'يعلّق/يضيف ملاحظة',       'task',   120),
  ('invite_member',   'يضيف عضو',                'members',130),
  ('remove_member',   'يشيل عضو',                'members',140),
  ('change_member_role','يغيّر دور عضو',         'members',150),
  ('view_reports',    'يشوف التقارير',           'reports',160),
  ('export',          'يصدّر',                   'reports',170)
on conflict (key) do update set label = excluded.label, grp = excluded.grp, position = excluded.position;

create table if not exists public.app_roles (
  id uuid primary key default gen_random_uuid(),
  key text unique,
  name text not null,
  is_builtin boolean not null default false,
  is_owner boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.role_permissions (
  role_id uuid not null references public.app_roles(id) on delete cascade,
  permission_key text not null references public.app_permissions(key) on delete cascade,
  primary key (role_id, permission_key)
);

-- الأدوار الأساسية (presets)
insert into public.app_roles (key, name, is_builtin, is_owner) values
  ('owner',   'المالك',   true, true),
  ('manager', 'مدير',     true, false),
  ('member',  'عضو',      true, false),
  ('viewer',  'مشاهد',    true, false)
on conflict (key) do nothing;

insert into public.role_permissions (role_id, permission_key)
select r.id, p.key from public.app_roles r, public.app_permissions p where r.key = 'owner'
on conflict do nothing;

insert into public.role_permissions (role_id, permission_key)
select r.id, p.key from public.app_roles r, public.app_permissions p
where r.key = 'manager' and p.key not in ('delete_project')
on conflict do nothing;

insert into public.role_permissions (role_id, permission_key)
select r.id, p.key from public.app_roles r, public.app_permissions p
where r.key = 'member' and p.key in ('view_project','create_list','edit_list','create_task','edit_task','change_status','comment_task','view_reports')
on conflict do nothing;

insert into public.role_permissions (role_id, permission_key)
select r.id, p.key from public.app_roles r, public.app_permissions p
where r.key = 'viewer' and p.key in ('view_project','view_reports')
on conflict do nothing;

-- ربط العضويات بالأدوار
alter table public.project_members add column if not exists role_id uuid references public.app_roles(id);

update public.project_members pm
   set role_id = r.id
  from public.app_roles r
 where pm.role_id is null and r.key = pm.role::text;

update public.project_members pm
   set role_id = r.id
  from public.projects p, public.app_roles r
 where r.key = 'owner' and pm.project_id = p.id and pm.user_id = p.owner_id and pm.role_id is distinct from r.id;

-- دالة الصلاحية المركزية
create or replace function public.has_permission(p_project uuid, p_perm text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select case
      when auth.uid() is null then false
      when not public.is_active_user() then false
      when public.is_admin() then true
      -- مالك المشروع دايمًا بكل الصلاحيات
      when exists (select 1 from public.projects pr where pr.id = p_project and pr.owner_id = auth.uid()) then true
      else exists (
        select 1
        from public.project_members pm
        join public.role_permissions rp on rp.role_id = pm.role_id
        where pm.project_id = p_project and pm.user_id = auth.uid() and rp.permission_key = p_perm
      )
    end
  ), false);
$$;

create or replace function public.my_role_in(p_project uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce((
    select case
      when exists (select 1 from public.projects pr where pr.id = p_project and pr.owner_id = auth.uid()) then 'owner'
      when public.is_admin() then 'admin'
      else (select r.key from public.project_members pm join public.app_roles r on r.id = pm.role_id
             where pm.project_id = p_project and pm.user_id = auth.uid() limit 1)
    end
  ), 'none');
$$;

-- المالك مايتشالش ولا يتغيّر دوره
create or replace function public.guard_owner_membership() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_owner uuid;
begin
  select owner_id into v_owner from public.projects where id = coalesce(old.project_id, new.project_id);
  if v_owner is not null and coalesce(old.user_id, new.user_id) = v_owner then
    if tg_op = 'DELETE' then raise exception 'owner cannot be removed'; end if;
    if new.role_id is distinct from old.role_id then raise exception 'owner role cannot be changed'; end if;
  end if;
  return coalesce(new, old);
end $$;

drop trigger if exists trg_guard_owner on public.project_members;
create trigger trg_guard_owner before update or delete on public.project_members
  for each row execute function public.guard_owner_membership();

-- ---------- RLS ----------
drop policy if exists projects_select on public.projects;
create policy projects_select on public.projects for select to authenticated
  using (owner_id = auth.uid() or public.has_permission(id, 'view_project'));

drop policy if exists projects_update on public.projects;
create policy projects_update on public.projects for update to authenticated
  using (public.has_permission(id, 'edit_project')) with check (public.has_permission(id, 'edit_project'));

drop policy if exists projects_delete on public.projects;
create policy projects_delete on public.projects for delete to authenticated
  using (public.has_permission(id, 'delete_project'));

drop policy if exists lists_insert on public.task_lists;
create policy lists_insert on public.task_lists for insert to authenticated
  with check (
    (is_personal and owner_id = auth.uid())
    or (project_id is not null and public.has_permission(project_id, 'create_list'))
  );

drop policy if exists lists_update on public.task_lists;
create policy lists_update on public.task_lists for update to authenticated
  using ((is_personal and owner_id = auth.uid()) or (project_id is not null and public.has_permission(project_id, 'edit_list')))
  with check ((is_personal and owner_id = auth.uid()) or (project_id is not null and public.has_permission(project_id, 'edit_list')));

drop policy if exists lists_delete on public.task_lists;
create policy lists_delete on public.task_lists for delete to authenticated
  using ((is_personal and owner_id = auth.uid()) or (project_id is not null and public.has_permission(project_id, 'delete_list')));

drop policy if exists tasks_insert on public.tasks;
create policy tasks_insert on public.tasks for insert to authenticated
  with check (
    public.can_view_list(list_id)
    and (project_id is null or public.has_permission(project_id, 'create_task'))
  );

drop policy if exists tasks_update on public.tasks;
create policy tasks_update on public.tasks for update to authenticated
  using (
    public.can_view_task(id)
    and (project_id is null or public.has_permission(project_id, 'edit_task'))
  )
  with check (public.can_view_task(id));

drop policy if exists tasks_delete on public.tasks;
create policy tasks_delete on public.tasks for delete to authenticated
  using ((project_id is null and created_by = auth.uid()) or (project_id is not null and public.has_permission(project_id, 'delete_task')));

drop policy if exists pm_write on public.project_members;
create policy pm_insert on public.project_members for insert to authenticated
  with check (public.has_permission(project_id, 'invite_member') or (select owner_id from public.projects where id = project_id) = auth.uid());
create policy pm_update on public.project_members for update to authenticated
  using (public.has_permission(project_id, 'change_member_role'))
  with check (public.has_permission(project_id, 'change_member_role'));
create policy pm_delete on public.project_members for delete to authenticated
  using (public.has_permission(project_id, 'remove_member'));

-- إدارة الأدوار: الأدمن بس، والأدوار الأساسية مقفولة
alter table public.app_roles enable row level security;
alter table public.app_permissions enable row level security;
alter table public.role_permissions enable row level security;

drop policy if exists roles_select on public.app_roles;
create policy roles_select on public.app_roles for select to authenticated using (true);
drop policy if exists roles_write on public.app_roles;
create policy roles_insert on public.app_roles for insert to authenticated with check (public.is_admin());
create policy roles_update on public.app_roles for update to authenticated using (public.is_admin() and not is_builtin) with check (public.is_admin() and not is_builtin);
create policy roles_delete on public.app_roles for delete to authenticated using (public.is_admin() and not is_builtin);

drop policy if exists perms_select on public.app_permissions;
create policy perms_select on public.app_permissions for select to authenticated using (true);

drop policy if exists rp_select on public.role_permissions;
create policy rp_select on public.role_permissions for select to authenticated using (true);
drop policy if exists rp_write on public.role_permissions;
create policy rp_write on public.role_permissions for all to authenticated
  using (public.is_admin() and exists (select 1 from public.app_roles r where r.id = role_id and not r.is_builtin))
  with check (public.is_admin() and exists (select 1 from public.app_roles r where r.id = role_id and not r.is_builtin));

-- مزامنة role_id مع الدور الأساسي عند الإضافة أو التغيير (كان بيخلي role_id فاضي
-- فالعضو الجديد مكنش بياخد أي صلاحية).
create or replace function public.sync_member_role() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.role_id is null then
    select id into new.role_id from public.app_roles where key = new.role::text;
  end if;
  return new;
end $$;

drop trigger if exists trg_sync_member_role on public.project_members;
create trigger trg_sync_member_role before insert or update on public.project_members
  for each row execute function public.sync_member_role();

update public.project_members pm
   set role_id = r.id
  from public.app_roles r
 where pm.role_id is null and r.key = pm.role::text;
