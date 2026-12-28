alter table public.items add column if not exists publish_at timestamptz not null default now(), add column if not exists source_id text;
create unique index if not exists items_source on public.items(source_id);
drop policy if exists "read published" on public.items;
create policy "read published" on public.items for select using (published and publish_at <= now());
alter table public.flags add column if not exists levels text not null default '', add column if not exists blog text not null default '';
alter table public.searches add column if not exists results int;
grant select on public.searches to authenticated;
drop policy if exists "admin searches" on public.searches;
create policy "admin searches" on public.searches for select to authenticated using (public.is_admin());
drop function if exists public.log_search(text);
create or replace function public.log_search(p_q text, p_n int default null) returns void language sql security definer set search_path='' as
$$ insert into public.searches(q,results) select lower(trim(p_q)), p_n where length(trim(p_q)) between 3 and 40 $$;
grant execute on function public.log_search(text,int) to anon, authenticated;
create table if not exists public.history(id bigint generated always as identity primary key, item_id uuid, action text, data jsonb, who text, at timestamptz default now());
alter table public.history enable row level security;
grant select on public.history to authenticated;
drop policy if exists "admin history" on public.history;
create policy "admin history" on public.history for select to authenticated using (public.is_admin());
create or replace function public.keep_history() returns trigger language plpgsql security definer set search_path='' as $$
begin
  insert into public.history(item_id,action,data,who) values(old.id, tg_op, to_jsonb(old), (select email from auth.users where id=auth.uid()));
  return null;
end $$;
drop trigger if exists items_history on public.items;
create trigger items_history after update or delete on public.items for each row execute function public.keep_history();
select 'ok' as status;
