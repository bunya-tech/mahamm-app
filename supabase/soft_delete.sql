-- ============ soft delete + audit ============
alter table public.tasks        add column if not exists deleted_at timestamptz;
alter table public.task_lists   add column if not exists deleted_at timestamptz;
alter table public.task_notes   add column if not exists deleted_at timestamptz;

create index if not exists tasks_live_idx      on public.tasks (list_id) where deleted_at is null;
create index if not exists lists_live_idx      on public.task_lists (project_id) where deleted_at is null;
create index if not exists notes_live_idx      on public.task_notes (task_id) where deleted_at is null;

-- سجل إجراءات الإدارة (حذف يوزر مثلًا)
create table if not exists public.admin_audit (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  target_id uuid,
  details jsonb default '{}'::jsonb,
  created_at timestamptz default now()
);
alter table public.admin_audit enable row level security;
drop policy if exists admin_audit_read on public.admin_audit;
create policy admin_audit_read on public.admin_audit for select
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin'));
drop policy if exists admin_audit_insert on public.admin_audit;
create policy admin_audit_insert on public.admin_audit for insert
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin'));

-- منع إسناد تاسك ليوزر محذوف: on delete set null على assignee_id
do $$
begin
  if exists (select 1 from information_schema.columns
             where table_schema='public' and table_name='tasks' and column_name='assignee_id') then
    begin
      alter table public.tasks drop constraint if exists tasks_assignee_id_fkey;
      alter table public.tasks add constraint tasks_assignee_id_fkey
        foreign key (assignee_id) references public.profiles(id) on delete set null;
    exception when others then null;
    end;
  end if;
end $$;

-- الملاحظات تفضل لكن مؤلفها يتحول لمستخدم محذوف
do $$
begin
  begin
    alter table public.task_notes drop constraint if exists task_notes_author_id_fkey;
    alter table public.task_notes add constraint task_notes_author_id_fkey
      foreign key (author_id) references public.profiles(id) on delete set null;
  exception when others then null;
  end;
end $$;
