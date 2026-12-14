-- Fix: INSERT ... RETURNING (PostgREST `return=representation`, used by the app's
-- `.insert(...).select()`) failed with 42501 for every non-admin user.
-- Cause: the SELECT policy used only can_view_task(id) / can_view_list(id), which are
-- STABLE SECURITY DEFINER functions reading the same table. Inside the inserting
-- statement they cannot see the new row, so the RETURNING row was not visible and
-- PostgreSQL raised "new row violates row-level security policy".
-- Fix: also allow the row's own creator directly, which needs no lookup.

drop policy if exists tasks_select on public.tasks;
create policy tasks_select on public.tasks for select to authenticated
  using (public.can_view_task(id) or created_by = auth.uid());

drop policy if exists lists_select on public.task_lists;
create policy lists_select on public.task_lists for select to authenticated
  using (public.can_view_list(id) or created_by = auth.uid());
