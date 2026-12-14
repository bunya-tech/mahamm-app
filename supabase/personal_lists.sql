-- قائمة شخصية لكل مستخدم: خاصة به فقط، حتى الأدمن مايشوفهاش.

alter table public.task_lists alter column project_id drop not null;
alter table public.task_lists add column if not exists is_personal boolean not null default false;
alter table public.task_lists add column if not exists owner_id uuid references public.profiles(id) on delete cascade;

create or replace function public.can_view_list(p_list uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select case
      -- القائمة الشخصية: صاحبها بس، وده قبل أي استثناء تاني (حتى الأدمن)
      when l.is_personal then l.owner_id = auth.uid()
      when auth.uid() is null then false
      when not public.is_active_user() then false
      when public.is_admin() then true
      when l.owner_id = auth.uid() then true
      when l.created_by = auth.uid() then true
      when l.project_id is null then false
      when public.can_manage_project(l.project_id) then true
      when not public.is_project_member(l.project_id) then false
      when l.is_private then exists (
        select 1 from public.list_visibility v
        where v.list_id = l.id and v.user_id = auth.uid() and v.can_view
      )
      else true
    end
    from public.task_lists l where l.id = p_list
  ), false);
$$;

create or replace function public.ensure_personal_list() returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_name text;
begin
  if auth.uid() is null then raise exception 'not authenticated'; end if;
  select id into v_id from public.task_lists
   where is_personal and owner_id = auth.uid() and deleted_at is null limit 1;
  if v_id is not null then return v_id; end if;
  select full_name into v_name from public.profiles where id = auth.uid();
  insert into public.task_lists (title, is_personal, owner_id, created_by, project_id)
  values ('قائمتي', true, auth.uid(), auth.uid(), null)
  returning id into v_id;
  return v_id;
end $$;

grant execute on function public.ensure_personal_list() to authenticated;

-- كل مستخدم جديد ياخد قائمته أوتوماتيك
create or replace function public.personal_list_on_profile() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.task_lists (title, is_personal, owner_id, created_by, project_id)
  select 'قائمتي', true, new.id, new.id, null
  where not exists (select 1 from public.task_lists l where l.is_personal and l.owner_id = new.id);
  return new;
end $$;

drop trigger if exists trg_personal_list on public.profiles;
create trigger trg_personal_list after insert on public.profiles
  for each row execute function public.personal_list_on_profile();

-- وللموجودين دلوقتي
insert into public.task_lists (title, is_personal, owner_id, created_by, project_id)
select 'قائمتي', true, p.id, p.id, null
from public.profiles p
where not exists (select 1 from public.task_lists l where l.is_personal and l.owner_id = p.id);
