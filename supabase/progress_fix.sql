create or replace view public.list_progress as
select l.id as list_id, l.project_id,
       count(t.id) as total_tasks,
       count(t.id) filter (where t.status = 'done') as done_tasks,
       coalesce(round(100.0 * count(t.id) filter (where t.status = 'done') / nullif(count(t.id),0)), 0) as percent
from public.task_lists l
left join public.tasks t on t.list_id = l.id and t.deleted_at is null
group by l.id, l.project_id;

create or replace view public.project_progress as
select p.id as project_id,
       count(t.id) as total_tasks,
       count(t.id) filter (where t.status = 'done') as done_tasks,
       coalesce(round(100.0 * count(t.id) filter (where t.status = 'done') / nullif(count(t.id),0)), 0) as percent
from public.projects p
left join public.tasks t on t.project_id = p.id and t.deleted_at is null
group by p.id;
