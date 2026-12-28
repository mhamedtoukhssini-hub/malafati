alter table public.items add column if not exists grade text not null default '', add column if not exists subject text not null default '';
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path='' as
$$ select exists(select 1 from public.admins where user_id = auth.uid()) $$;
create table if not exists public.reads(item_id uuid references public.items on delete cascade, device text, day date default current_date, primary key(item_id,device,day));
create table if not exists public.searches(id bigint generated always as identity primary key, q text not null, at timestamptz default now());
create table if not exists public.reports(id uuid primary key default gen_random_uuid(), title text not null check(length(title)<=200), message text not null check(length(message) between 3 and 500), done boolean not null default false, created_at timestamptz default now());
create table if not exists public.flags(id int primary key default 1 check(id=1), banner text not null default '', hidden text[] not null default '{}', seeded boolean not null default true);
insert into public.flags(id) values(1) on conflict do nothing;
alter table public.reads enable row level security;
alter table public.searches enable row level security;
alter table public.reports enable row level security;
alter table public.flags enable row level security;
grant select on public.flags to anon, authenticated;
grant update on public.flags to authenticated;
grant insert on public.reports to anon, authenticated;
grant select, update, delete on public.reports to authenticated;
drop policy if exists "public flags" on public.flags;
create policy "public flags" on public.flags for select using (true);
drop policy if exists "admin flags" on public.flags;
create policy "admin flags" on public.flags for all to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "send report" on public.reports;
create policy "send report" on public.reports for insert with check (not done);
drop policy if exists "admin reports" on public.reports;
create policy "admin reports" on public.reports for all to authenticated using (public.is_admin()) with check (public.is_admin());
create or replace function public.log_read(p_item uuid, p_device text) returns void language sql security definer set search_path='' as
$$ insert into public.reads(item_id,device) select id, p_device from public.items where id=p_item and published and length(p_device) between 8 and 64 on conflict do nothing $$;
create or replace function public.log_search(p_q text) returns void language sql security definer set search_path='' as
$$ insert into public.searches(q) select lower(trim(p_q)) where length(trim(p_q)) between 3 and 40 $$;
create or replace function public.admin_stats() returns jsonb language plpgsql security definer set search_path='' as $$
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  return jsonb_build_object(
   'published',(select count(*) from public.items where published),
   'drafts',(select count(*) from public.items where not published),
   'files',(select count(*) from public.items where section in ('files','exams','school')),
   'reads',(select count(*) from public.reads),
   'week',(select count(*) from public.reads where day > current_date-7),
   'reports',(select count(*) from public.reports where not done),
   'items',(select coalesce(jsonb_agg(x),'[]') from (select i.title, count(r.item_id) n from public.items i left join public.reads r on r.item_id=i.id group by i.id order by n desc limit 50) x),
   'searches',(select coalesce(jsonb_agg(x),'[]') from (select q title, count(*) n from public.searches group by q order by n desc limit 10) x));
end $$;
revoke execute on function public.admin_stats() from public, anon;
grant execute on function public.admin_stats() to authenticated;
grant execute on function public.log_read(uuid,text), public.log_search(text), public.is_admin() to anon, authenticated;
insert into public.items(section,category,title,body,link,created_at) select 'news','مذكرات','عين يقظة على امتحانات الكفاءة المهنية: إجراءات جديدة ضد الغش','قبل أيام من موعد الاختبارات، صدرت المذكرة رقم 261276 بشأن اليقظة والتتبع خلال امتحانات الكفاءة المهنية لسنة 2026، وحددت 17 دجنبر آخر أجل للتوصل بالمعطيات المطلوبة. الرسالة واضحة: تكافؤ الفرص أولاً.','https://www.mostajadat.com/2026/12/memo-moharabat-ghach-imtihan-kafaa-mihaniya-2026.html','2026-12-15' where not exists (select 1 from public.items where link='https://www.mostajadat.com/2026/12/memo-moharabat-ghach-imtihan-kafaa-mihaniya-2026.html');
insert into public.items(section,category,title,body,link,created_at) select 'news','أخبار','مباريات التعليم تدخل شوطها الثاني: لوائح الاختبارات الشفوية','خطوة جديدة تقرّب المترشحين من حلمهم: أعلنت الوزارة يوم 10 دجنبر نشر لوائح المدعوين لاجتياز الاختبارات الشفوية. إن كنت معنياً، فراجع اسمك ومركز الاختبار.','https://www.akhbarona.com/education','2026-12-10' where not exists (select 1 from public.items where link='https://www.akhbarona.com/education');
insert into public.items(section,category,title,body,link,created_at) select 'news','مذكرات','أستاذ(ة) السنة: حين يصبح التميز داخل القسم قصة تُروى','هل لديك تجربة صنعت فرقاً لدى تلاميذك؟ المذكرة رقم 26-118 بتاريخ 8 دجنبر تخص جائزة أستاذ(ة) السنة للتعليم الابتدائي والثانوي الإعدادي. اطلع على المذكرة لمعرفة الشروط والآجال.','https://www.mostajadat.com/2026/12/blog-post.html','2026-12-08' where not exists (select 1 from public.items where link='https://www.mostajadat.com/2026/12/blog-post.html');
insert into public.items(section,category,title,body,link,created_at) select 'news','مهنية','موعد الترقية: امتحانات الكفاءة المهنية في 19 دجنبر','حددت المذكرة رقم 115×26 يوم السبت 19 دجنبر 2026 موعداً للاختبارات الكتابية، مع ترشيح إلكتروني عبر mihani.men.gov.ma انتهى أجله يوم 14 دجنبر.','https://www.e-tice.com/mihani-inscription-examen-professionnel-2026/','2026-11-27' where not exists (select 1 from public.items where link='https://www.e-tice.com/mihani-inscription-examen-professionnel-2026/');
select count(*) as news from public.items where section='news';
