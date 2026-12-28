alter table public.flags
  add column if not exists section_order text not null default '',
  add column if not exists popular text not null default '',
  add column if not exists hijri_offset int not null default 0;
select 'ok' as status;
