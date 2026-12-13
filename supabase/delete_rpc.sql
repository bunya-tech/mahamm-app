create or replace function public.delete_task(p_task_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_project uuid; v_creator uuid;
begin
  select project_id, created_by into v_project, v_creator from public.tasks where id = p_task_id;
  if v_project is null then raise exception 'task not found'; end if;
  if not (public.is_admin() or v_creator = auth.uid() or public.can_manage_project(v_project)) then
    raise exception 'not allowed';
  end if;
  update public.tasks set deleted_at = now() where id = p_task_id;
  update public.task_notes set deleted_at = now() where task_id = p_task_id and deleted_at is null;
end $$;

create or replace function public.restore_task(p_task_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_project uuid; v_creator uuid;
begin
  select project_id, created_by into v_project, v_creator from public.tasks where id = p_task_id;
  if v_project is null then raise exception 'task not found'; end if;
  if not (public.is_admin() or v_creator = auth.uid() or public.can_manage_project(v_project)) then
    raise exception 'not allowed';
  end if;
  update public.tasks set deleted_at = null where id = p_task_id;
  update public.task_notes set deleted_at = null where task_id = p_task_id and deleted_at is not null;
end $$;

create or replace function public.delete_list(p_list_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_project uuid; v_creator uuid;
begin
  select project_id, created_by into v_project, v_creator from public.task_lists where id = p_list_id;
  if v_project is null then raise exception 'list not found'; end if;
  if not (public.is_admin() or v_creator = auth.uid() or public.can_manage_project(v_project)) then
    raise exception 'not allowed';
  end if;
  update public.task_lists set deleted_at = now() where id = p_list_id;
  update public.tasks set deleted_at = now() where list_id = p_list_id and deleted_at is null;
  update public.task_notes set deleted_at = now()
    where deleted_at is null and task_id in (select id from public.tasks where list_id = p_list_id);
end $$;

create or replace function public.restore_list(p_list_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_project uuid; v_creator uuid;
begin
  select project_id, created_by into v_project, v_creator from public.task_lists where id = p_list_id;
  if v_project is null then raise exception 'list not found'; end if;
  if not (public.is_admin() or v_creator = auth.uid() or public.can_manage_project(v_project)) then
    raise exception 'not allowed';
  end if;
  update public.task_lists set deleted_at = null where id = p_list_id;
  update public.tasks set deleted_at = null where list_id = p_list_id and deleted_at is not null;
  update public.task_notes set deleted_at = null
    where deleted_at is not null and task_id in (select id from public.tasks where list_id = p_list_id);
end $$;

grant execute on function public.delete_task(uuid) to authenticated;
grant execute on function public.restore_task(uuid) to authenticated;
grant execute on function public.delete_list(uuid) to authenticated;
grant execute on function public.restore_list(uuid) to authenticated;
