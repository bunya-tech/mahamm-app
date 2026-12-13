-- Push (FCM) support: device tokens + trigger that calls the send-push edge function.
-- Run once in the Supabase SQL editor.

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  token text not null,
  platform text not null default 'android',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (token)
);

alter table public.device_tokens enable row level security;

drop policy if exists "device_tokens self read" on public.device_tokens;
create policy "device_tokens self read" on public.device_tokens
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "device_tokens self write" on public.device_tokens;
create policy "device_tokens self write" on public.device_tokens
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "device_tokens self update" on public.device_tokens;
create policy "device_tokens self update" on public.device_tokens
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "device_tokens self delete" on public.device_tokens;
create policy "device_tokens self delete" on public.device_tokens
  for delete to authenticated using (user_id = auth.uid());

grant select, insert, update, delete on public.device_tokens to authenticated;

-- Notify the edge function whenever a notification row is created.
-- The function URL and key are read from vault-free settings so the SQL stays portable:
--   select public.set_push_config('https://<ref>.supabase.co/functions/v1/send-push', '<service_role_key>');
create table if not exists public.push_config (
  id int primary key default 1,
  url text,
  key text,
  constraint push_config_single_row check (id = 1)
);

alter table public.push_config enable row level security;
-- no policies: only the service role can read it

create or replace function public.set_push_config(p_url text, p_key text)
returns void language sql security definer set search_path = public as $$
  insert into public.push_config (id, url, key) values (1, p_url, p_key)
  on conflict (id) do update set url = excluded.url, key = excluded.key;
$$;

create extension if not exists pg_net;

create or replace function public.notify_push()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  cfg record;
begin
  select * into cfg from public.push_config where id = 1;
  if cfg.url is null then
    return new;
  end if;
  perform net.http_post(
    url := cfg.url,
    headers := jsonb_build_object('Content-Type', 'application/json', 'Authorization', 'Bearer ' || cfg.key),
    body := jsonb_build_object('record', jsonb_build_object(
      'id', new.id, 'user_id', new.user_id, 'title', new.title,
      'body', new.body, 'kind', new.kind, 'task_id', new.task_id, 'project_id', new.project_id))
  );
  return new;
end $$;

drop trigger if exists on_notification_push on public.notifications;
create trigger on_notification_push
  after insert on public.notifications
  for each row execute function public.notify_push();
