-- تنظيف إشعارات التيست + منع تكرار الإشعار لنفس التاسك ونفس المستخدم
delete from public.notifications;

create or replace function public.log_status_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (new.status is distinct from old.status) then
    insert into public.task_status_log(task_id, from_status, to_status, changed_by)
    values (new.id, old.status, new.status, auth.uid());
    if new.assignee_id is not null and new.assignee_id <> coalesce(auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid) then
      if not exists (
        select 1 from public.notifications n
        where n.user_id = new.assignee_id and n.task_id = new.id and n.kind = 'status_changed'
          and n.created_at > now() - interval '10 minutes'
      ) then
        insert into public.notifications(user_id, kind, title, body, task_id, project_id)
        values (new.assignee_id, 'status_changed', 'تغيّرت حالة تاسك', new.title, new.id, new.project_id);
      end if;
    end if;
  end if;
  if (new.assignee_id is distinct from old.assignee_id and new.assignee_id is not null) then
    insert into public.task_assignments(task_id, user_id, assigned_by, is_active)
    values (new.id, new.assignee_id, auth.uid(), true)
    on conflict (task_id, user_id) do update set is_active = true, assigned_by = auth.uid();
    if not exists (
      select 1 from public.notifications n
      where n.user_id = new.assignee_id and n.task_id = new.id and n.kind = 'assigned'
        and n.created_at > now() - interval '10 minutes'
    ) then
      insert into public.notifications(user_id, kind, title, body, task_id, project_id)
      values (new.assignee_id, 'assigned', 'تاسك جديدة مسندة لك', new.title, new.id, new.project_id);
    end if;
  end if;
  return new;
end $$;

create or replace function public.notify_new_task() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.task_status_log(task_id, from_status, to_status, changed_by)
  values (new.id, null, new.status, auth.uid());
  if new.assignee_id is not null then
    insert into public.task_assignments(task_id, user_id, assigned_by, is_active)
    values (new.id, new.assignee_id, auth.uid(), true)
    on conflict (task_id, user_id) do nothing;
    if not exists (
      select 1 from public.notifications n
      where n.user_id = new.assignee_id and n.task_id = new.id and n.kind = 'assigned'
        and n.created_at > now() - interval '10 minutes'
    ) then
      insert into public.notifications(user_id, kind, title, body, task_id, project_id)
      values (new.assignee_id, 'assigned', 'تاسك جديدة مسندة لك', new.title, new.id, new.project_id);
    end if;
  end if;
  return new;
end $$;
