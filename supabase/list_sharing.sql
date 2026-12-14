-- مشاركة الليستات والتاسكات: تحكم حقيقي على السيرفر
-- المشكلة قبل كده: list_visibility/task_visibility كانت بتتكتب، لكن is_private
-- ماكانش بيتفعّل، فـ can_view_list() كانت بترجّع true لكل أعضاء المشروع.

-- 1) RPC واحدة بتحفظ الاختيار وتفعّل/تقفل الخصوصية
create or replace function public.set_list_visibility(p_list uuid, p_map jsonb)
returns void
language plpgsql security definer set search_path = public as $$
declare v_project uuid;
begin
  select project_id into v_project from public.task_lists where id = p_list;
  if v_project is null then raise exception 'list not found'; end if;
  if not (public.is_admin() or public.can_manage_project(v_project)
          or (select created_by from public.task_lists where id = p_list) = auth.uid()) then
    raise exception 'not allowed';
  end if;

  delete from public.list_visibility where list_id = p_list;
  insert into public.list_visibility (list_id, user_id, can_view)
  select p_list, (e->>'user_id')::uuid, coalesce((e->>'can_view')::boolean, true)
  from jsonb_array_elements(coalesce(p_map, '[]'::jsonb)) e;

  update public.task_lists
     set is_private = exists (
       select 1 from public.list_visibility v
       where v.list_id = p_list and v.can_view = false
     )
   where id = p_list;
end $$;

create or replace function public.set_task_visibility(p_task uuid, p_map jsonb)
returns void
language plpgsql security definer set search_path = public as $$
declare v_project uuid;
begin
  select project_id into v_project from public.tasks where id = p_task;
  if v_project is null then raise exception 'task not found'; end if;
  if not (public.is_admin() or public.can_manage_project(v_project)
          or (select created_by from public.tasks where id = p_task) = auth.uid()) then
    raise exception 'not allowed';
  end if;

  delete from public.task_visibility where task_id = p_task;
  insert into public.task_visibility (task_id, user_id, can_view)
  select p_task, (e->>'user_id')::uuid, coalesce((e->>'can_view')::boolean, true)
  from jsonb_array_elements(coalesce(p_map, '[]'::jsonb)) e;

  update public.tasks
     set is_private = exists (
       select 1 from public.task_visibility v
       where v.task_id = p_task and v.can_view = false
     )
   where id = p_task;
end $$;

-- 2) البروجرس والعدّادات: تتقفل على اللي المشاهد شايفه، متحسبش المحذوف،
--    و«خلص» = status = 'done' بس (مش أي حاجة غير todo).
drop view if exists public.list_progress;
create view public.list_progress with (security_invoker = true) as
select l.id as list_id,
       l.project_id,
       count(t.id) as total_tasks,
       count(t.id) filter (where t.status = 'done') as done_tasks,
       coalesce(round(100.0 * count(t.id) filter (where t.status = 'done') / nullif(count(t.id), 0)), 0) as percent
from public.task_lists l
left join public.tasks t on t.list_id = l.id and t.deleted_at is null
where l.deleted_at is null
group by l.id, l.project_id;

drop view if exists public.project_progress;
create view public.project_progress with (security_invoker = true) as
select p.id as project_id,
       count(t.id) as total_tasks,
       count(t.id) filter (where t.status = 'done') as done_tasks,
       coalesce(round(100.0 * count(t.id) filter (where t.status = 'done') / nullif(count(t.id), 0)), 0) as percent
from public.projects p
left join public.tasks t on t.project_id = p.id and t.deleted_at is null
group by p.id;
