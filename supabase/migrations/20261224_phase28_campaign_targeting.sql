-- Phase 28 — استهداف الحملات الإعلانية الاحترافي
-- يُطبَّق على مشروع Supabase الحيّ.
--
-- يضيف: شكل الإعلان، صورة الإعلان، المنطقة، الفئة، الأعمار، الجنس، الاهتمامات.
-- ويحدّث دوال relations_create_ad / relations_update_campaign / relations_campaigns
-- مع الحفاظ على فحص الصلاحيات وتقييد المحافظة.

-- ─── ١) أعمدة الاستهداف على جدول الإعلانات ────────────────────────────────────
alter table public.ads add column if not exists ad_format        text   default 'banner';
alter table public.ads add column if not exists target_interests text[] default '{}';
alter table public.ads add column if not exists target_areas     text[] default '{}';
alter table public.ads add column if not exists target_gender    text   default 'all';
alter table public.ads add column if not exists target_min_age   integer;
alter table public.ads add column if not exists target_max_age   integer;
alter table public.ads add column if not exists category_id      uuid;
alter table public.ads add column if not exists governorate_id   uuid;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'ads_target_gender_chk') then
    alter table public.ads add constraint ads_target_gender_chk
      check (target_gender is null or target_gender in ('all','male','female'));
  end if;
end $$;

-- ─── ٢) أعمدة الملف الشخصي: تاريخ الميلاد والجنس ──────────────────────────────
alter table public.profiles add column if not exists birth_date date;
alter table public.profiles add column if not exists gender     text;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'profiles_gender_chk') then
    alter table public.profiles add constraint profiles_gender_chk
      check (gender is null or gender in ('male','female'));
  end if;
end $$;

-- ─── ٣) إنشاء إعلان مع الاستهداف الكامل ───────────────────────────────────────
create or replace function public.relations_create_ad(
  p_store_id         uuid,
  p_title            text,
  p_subtitle         text        default null,
  p_image_url        text        default null,
  p_target_url       text        default null,
  p_starts_at        timestamptz default null,
  p_ends_at          timestamptz default null,
  p_budget_total     numeric     default null,
  p_ad_format        text        default 'banner',
  p_category_id      uuid        default null,
  p_target_areas     text[]      default '{}',
  p_target_gender    text        default 'all',
  p_target_min_age   integer     default null,
  p_target_max_age   integer     default null,
  p_target_interests text[]      default '{}'
)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_id  uuid;
  v_gov uuid;
begin
  if not public.has_any_role(array['relations_officer','admin','staff_manager']) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if public.is_relations_officer() and not public.in_my_governorate(p_store_id) then
    raise exception 'out_of_governorate' using errcode = '42501';
  end if;
  if p_title is null or length(trim(p_title)) = 0 then
    raise exception 'عنوان الإعلان مطلوب' using errcode = '22023';
  end if;
  if p_target_min_age is not null and p_target_max_age is not null
     and p_target_min_age > p_target_max_age then
    raise exception 'نطاق الأعمار غير صحيح' using errcode = '22023';
  end if;

  select governorate_id into v_gov from stores where id = p_store_id;

  insert into ads(
    store_id, title, subtitle, image_url, target_url,
    governorate_id, starts_at, ends_at, budget_total,
    is_active, status, approval_status, advertiser_id,
    ad_format, category_id, target_areas, target_gender,
    target_min_age, target_max_age, target_interests
  )
  values (
    p_store_id, trim(p_title), p_subtitle, p_image_url, p_target_url,
    v_gov, coalesce(p_starts_at, now()), p_ends_at, p_budget_total,
    true, 'active', 'approved', auth.uid(),
    coalesce(nullif(trim(p_ad_format), ''), 'banner'),
    p_category_id,
    coalesce(p_target_areas, '{}'),
    coalesce(nullif(trim(p_target_gender), ''), 'all'),
    p_target_min_age, p_target_max_age,
    coalesce(p_target_interests, '{}')
  )
  returning id into v_id;

  return v_id;
end $$;

-- ─── ٤) تعديل حملة — يدعم حقول الاستهداف ─────────────────────────────────────
drop function if exists public.relations_update_campaign(uuid, text, jsonb);

create or replace function public.relations_update_campaign(
  p_id      uuid,
  p_kind    text,
  p_payload jsonb
)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_store uuid;
begin
  if not public.has_any_role(array['relations_officer','admin','staff_manager']) then
    raise exception 'forbidden' using errcode = '42501';
  end if;

  if p_kind = 'ad' then
    select store_id into v_store from ads where id = p_id;
    if v_store is null then
      raise exception 'not_found' using errcode = '22023';
    end if;
    if public.is_relations_officer() and not public.in_my_governorate(v_store) then
      raise exception 'out_of_governorate' using errcode = '42501';
    end if;

    update ads set
      title            = coalesce(nullif(trim(p_payload->>'title'), ''), title),
      subtitle         = coalesce(p_payload->>'subtitle', subtitle),
      image_url        = coalesce(p_payload->>'image_url', image_url),
      target_url       = coalesce(p_payload->>'target_url', target_url),
      budget_total     = coalesce((p_payload->>'budget_total')::numeric, budget_total),
      starts_at        = coalesce((p_payload->>'starts_at')::timestamptz, starts_at),
      ends_at          = coalesce((p_payload->>'ends_at')::timestamptz, ends_at),
      ad_format        = coalesce(nullif(trim(p_payload->>'ad_format'), ''), ad_format),
      category_id      = coalesce((p_payload->>'category_id')::uuid, category_id),
      target_gender    = coalesce(nullif(trim(p_payload->>'target_gender'), ''), target_gender),
      target_min_age   = coalesce((p_payload->>'target_min_age')::int, target_min_age),
      target_max_age   = coalesce((p_payload->>'target_max_age')::int, target_max_age),
      target_areas     = case when p_payload ? 'target_areas'
                              then (select coalesce(array_agg(x), '{}')
                                      from jsonb_array_elements_text(p_payload->'target_areas') x)
                              else target_areas end,
      target_interests = case when p_payload ? 'target_interests'
                              then (select coalesce(array_agg(x), '{}')
                                      from jsonb_array_elements_text(p_payload->'target_interests') x)
                              else target_interests end,
      updated_at       = now()
    where id = p_id;

  elsif p_kind = 'offer' then
    select store_id into v_store from offers where id = p_id;
    if v_store is null then
      raise exception 'not_found' using errcode = '22023';
    end if;
    if public.is_relations_officer() and not public.in_my_governorate(v_store) then
      raise exception 'out_of_governorate' using errcode = '42501';
    end if;

    update offers set
      title            = coalesce(nullif(trim(p_payload->>'title'), ''), title),
      description      = coalesce(p_payload->>'description', description),
      image_url        = coalesce(p_payload->>'image_url', image_url),
      cashback_percent = coalesce((p_payload->>'cashback_percent')::numeric, cashback_percent),
      starts_at        = coalesce((p_payload->>'starts_at')::timestamptz, starts_at),
      ends_at          = coalesce((p_payload->>'ends_at')::timestamptz, ends_at),
      cash_only        = coalesce((p_payload->>'cash_only')::boolean, cash_only)
    where id = p_id;
  else
    raise exception 'bad_kind' using errcode = '22023';
  end if;
end $$;

-- ─── ٥) قائمة الحملات — تُرجع حقول الاستهداف ─────────────────────────────────
drop function if exists public.relations_campaigns(text, boolean);

create or replace function public.relations_campaigns(
  p_kind        text    default 'all',
  p_only_active boolean default false
)
returns table(
  id uuid, kind text, title text, subtitle text, image_url text,
  store_id uuid, store_name text, governorate_name text,
  cashback_percent numeric, budget_total numeric,
  starts_at timestamptz, ends_at timestamptz,
  is_active boolean, approval_status text, impressions integer, clicks integer,
  created_at timestamptz, cash_only boolean,
  ad_format text, category_id uuid, category_name text,
  target_areas text[], target_gender text,
  target_min_age integer, target_max_age integer, target_interests text[]
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_gov uuid;
begin
  if not public.has_any_role(array['relations_officer','admin','staff_manager']) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if public.is_relations_officer() then
    v_gov := public.my_governorate_id();
    if v_gov is null then
      raise exception 'no_governorate_assigned' using errcode = '22023';
    end if;
  end if;

  return query
    select a.id, 'ad'::text, a.title, coalesce(a.subtitle, ''), a.image_url,
           a.store_id, coalesce(s.name, ''), coalesce(g.name_ar, ''),
           null::numeric, a.budget_total,
           a.starts_at, a.ends_at, a.is_active,
           coalesce(a.approval_status, 'approved'),
           coalesce(a.impressions, 0), coalesce(a.clicks, 0),
           a.created_at, coalesce(s.cash_only, false),
           coalesce(a.ad_format, 'banner'), a.category_id, coalesce(c.name_ar, ''),
           coalesce(a.target_areas, '{}'), coalesce(a.target_gender, 'all'),
           a.target_min_age, a.target_max_age, coalesce(a.target_interests, '{}')
      from ads a
      left join stores s on s.id = a.store_id
      left join governorates g on g.id = s.governorate_id
      left join categories c on c.id = a.category_id
     where (p_kind in ('all', 'ad'))
       and (v_gov is null or s.governorate_id = v_gov)
       and (not p_only_active or (
              a.is_active
              and (a.starts_at is null or a.starts_at <= now())
              and (a.ends_at is null or a.ends_at >= now())
            ))
    union all
    select o.id, 'offer'::text, o.title, coalesce(o.description, ''), o.image_url,
           o.store_id, coalesce(s.name, ''), coalesce(g.name_ar, ''),
           o.cashback_percent, null::numeric,
           o.starts_at, o.ends_at, o.is_active,
           coalesce(o.approval_status, 'approved'),
           0, 0, o.created_at, coalesce(o.cash_only, s.cash_only, false),
           null::text, null::uuid, null::text,
           '{}'::text[], 'all'::text, null::integer, null::integer, '{}'::text[]
      from offers o
      left join stores s on s.id = o.store_id
      left join governorates g on g.id = s.governorate_id
     where (p_kind in ('all', 'offer'))
       and (v_gov is null or s.governorate_id = v_gov)
       and (not p_only_active or (
              o.is_active
              and (o.starts_at is null or o.starts_at <= now())
              and (o.ends_at is null or o.ends_at >= now())
            ))
     order by 17 desc
     limit 300;
end $$;

-- ─── ٦) الفئات المتاحة للاستهداف ─────────────────────────────────────────────
create or replace function public.relations_categories()
returns table(id uuid, name_ar text, slug text)
language sql
stable
security definer
set search_path to 'public'
as $$
  select c.id, coalesce(c.name_ar, c.name_en, ''), coalesce(c.slug, '')
    from categories c
   where coalesce(c.is_active, true) = true
   order by c.sort_order nulls last, c.name_ar;
$$;

-- ─── ٧) مناطق المحافظة المتاحة للاستهداف ─────────────────────────────────────
create or replace function public.relations_areas()
returns table(id uuid, name_ar text, governorate_id uuid)
language sql
stable
security definer
set search_path to 'public'
as $$
  select a.id, coalesce(a.name_ar, ''), a.governorate_id
    from areas a
   where (public.is_relations_officer() is not true)
      or a.governorate_id = public.my_governorate_id()
   order by a.name_ar;
$$;

-- ─── ٨) حفظ تاريخ الميلاد والجنس والمحافظة عند التسجيل ───────────────────────
create or replace function public.save_signup_profile(
  p_birth_date date default null,
  p_gender     text default null,
  p_governorate_id uuid default null
)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  update profiles set
    birth_date     = coalesce(p_birth_date, birth_date),
    gender         = coalesce(nullif(trim(p_gender), ''), gender),
    governorate_id = coalesce(p_governorate_id, governorate_id),
    updated_at     = now()
  where id = auth.uid();
end $$;

grant execute on function public.relations_create_ad(uuid,text,text,text,text,timestamptz,timestamptz,numeric,text,uuid,text[],text,integer,integer,text[]) to authenticated;
grant execute on function public.relations_update_campaign(uuid,text,jsonb) to authenticated;
grant execute on function public.relations_campaigns(text,boolean) to authenticated;
grant execute on function public.relations_categories() to authenticated;
grant execute on function public.relations_areas() to authenticated;
grant execute on function public.save_signup_profile(date,text,uuid) to authenticated;
