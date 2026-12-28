alter table public.flags
  add column if not exists maintenance text not null default '',
  add column if not exists update_msg text not null default '',
  add column if not exists update_url text not null default '',
  add column if not exists min_build int not null default 0,
  add column if not exists privacy text not null default '';
select 'ok' as status;
