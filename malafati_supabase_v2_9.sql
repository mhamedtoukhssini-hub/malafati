-- ترحيل آمن: إضافات فقط، ولا يحذف أي بيانات
alter table public.items add column if not exists file_type text not null default 'PDF', add column if not exists file_size text not null default '';
create table if not exists public.downloads(item_id uuid primary key references public.items on delete cascade, n int not null default 0);
create table if not exists public.download_log(item_id uuid references public.items on delete cascade, device text, day date default current_date, primary key(item_id,device,day));
alter table public.downloads enable row level security;
alter table public.download_log enable row level security;
grant select on public.downloads to anon, authenticated;
drop policy if exists "read downloads" on public.downloads;
create policy "read downloads" on public.downloads for select using (true);
create or replace function public.log_download(p_item uuid, p_device text) returns void language plpgsql security definer set search_path='' as $$
begin
  if length(p_device) not between 8 and 64 or not exists(select 1 from public.items where id=p_item and published) then return; end if;
  insert into public.download_log(item_id,device) values(p_item,p_device) on conflict do nothing;
  if found then
    insert into public.downloads as d (item_id,n) values(p_item,1) on conflict (item_id) do update set n=d.n+1;
  end if;
end $$;
grant execute on function public.log_download(uuid,text) to anon, authenticated;
create or replace view public.library with (security_invoker=true) as
  select i.*, coalesce(d.n,0) as download_count from public.items i left join public.downloads d on d.item_id=i.id;
create or replace view public.library_facets with (security_invoker=true) as
  select section, level, grade, subject, category, file_type, count(*) as n from public.items
  where published and publish_at <= now() group by section, level, grade, subject, category, file_type;
grant select on public.library, public.library_facets to anon, authenticated;
select 'ok' as status;
