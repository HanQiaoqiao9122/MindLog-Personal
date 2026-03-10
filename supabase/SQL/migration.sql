-- =========================================================
-- 0) Extensions
-- =========================================================
create extension if not exists "pgcrypto";

-- =========================================================
-- 1) Helpers
-- =========================================================
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at := now();
  return new;
end;
$$ language plpgsql;

create or replace function public.raise_exception(msg text)
returns void
language plpgsql
as $$
begin
  raise exception '%', msg;
end;
$$;

create or replace function public.validate_tags(p_tags text[])
returns boolean
language sql
immutable
as $$
  select
    case
      when p_tags is null then true
      else coalesce(bool_and(trim(t) ~ '^[^\s]{1,20}$'), true)
    end
  from unnest(p_tags) as t;
$$;

create or replace function public.normalize_tags(p_tags text[])
returns text[]
language sql
immutable
as $$
  select
    case
      when p_tags is null then null
      else (
        select array_agg(x order by x)
        from (
          select distinct lower(trim(regexp_replace(t, '^#+', '')))
          from unnest(p_tags) as t
          where trim(regexp_replace(t, '^#+', '')) <> ''
        ) s(x)
      )
    end;
$$;

-- =========================================================
-- 2) user_preferences
-- =========================================================
create table if not exists public.user_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  ai_tone text,
  writing_style text,
  handle_unclear text,
  emphasis text[],
  insight_depth text,
  updated_at timestamptz not null default now(),

  constraint user_preferences_ai_tone_enum
    check (
      ai_tone is null
      or ai_tone in ('neutral','empathetic','analytical','enthusiastic')
    ),

  constraint user_preferences_writing_style_enum
    check (
      writing_style is null
      or writing_style in (
        'like myself',
        'like a better me',
        'like a skilled writer',
        'like a recorder'
      )
    ),

  constraint user_preferences_handle_unclear_enum
    check (
      handle_unclear is null
      or handle_unclear in (
        'use only what i say',
        'lightly fill gaps',
        'polish like a diary'
      )
    ),

  constraint user_preferences_insight_depth_enum
    check (
      insight_depth is null
      or insight_depth in ('summary_only','plus patterns','plus suggestions')
    ),

  constraint user_preferences_emphasis_enum
    check (
      emphasis is null
      or emphasis <@ array['events','emotions','gratitude','tasks']::text[]
    )
);

drop trigger if exists trg_user_prefs_set_updated_at on public.user_preferences;
create trigger trg_user_prefs_set_updated_at
before update on public.user_preferences
for each row execute function public.set_updated_at();

-- =========================================================
-- 3) user_profile
-- =========================================================
create table if not exists public.user_profile (
  user_id uuid primary key references auth.users(id) on delete cascade,
  nickname text,
  avatar_path text,
  updated_at timestamptz not null default now(),

  constraint user_profile_nickname_len
    check (nickname is null or char_length(nickname) <= 30),

  constraint user_profile_avatar_path_len
    check (avatar_path is null or char_length(avatar_path) <= 300)
);

drop trigger if exists trg_user_profile_set_updated_at on public.user_profile;
create trigger trg_user_profile_set_updated_at
before update on public.user_profile
for each row execute function public.set_updated_at();

-- =========================================================
-- 4) diaries
-- =========================================================
create table if not exists public.diaries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  entry_date date not null,

  origin text not null default 'offline',
  status text not null default 'raw_draft',

  -- raw user input
  content text not null,
  emoji text not null,
  tags text[],

  -- AI / final content
  title text,
  generated_body text,
  final_body text,

  -- snapshot of preference used by AI
  used_preference jsonb,

  -- structured fields extracted/merged
  structured_data jsonb,

  -- total AI generations used
  ai_count int not null default 0,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint diaries_origin_enum
    check (origin in ('offline','online')),

  constraint diaries_status_enum
    check (status in ('raw_draft','need_review','need_regenerate','final')),

  constraint diaries_content_len
    check (char_length(content) <= 2000),

  constraint diaries_content_not_blank
    check (char_length(trim(content)) > 0),

  constraint diaries_emoji_not_blank
    check (char_length(trim(emoji)) > 0),

  constraint diaries_title_len
    check (title is null or char_length(title) <= 100),

  constraint diaries_generated_body_len
    check (generated_body is null or char_length(generated_body) <= 4000),

  constraint diaries_final_body_len
    check (final_body is null or char_length(final_body) <= 4000),

  constraint diaries_ai_count_range
    check (ai_count >= 0 and ai_count <= 3),

  constraint diaries_tags_valid
    check (public.validate_tags(tags)),

  constraint diaries_state_requirements
    check (
      (status = 'raw_draft')
      or
      (status = 'need_regenerate')
      or
      (status = 'need_review' and title is not null and generated_body is not null)
      or
      (status = 'final' and title is not null and final_body is not null)
    )
);

create unique index if not exists diaries_user_date_unique
on public.diaries(user_id, entry_date);

create index if not exists diaries_user_date_idx
on public.diaries(user_id, entry_date desc);

create index if not exists diaries_user_status_idx
on public.diaries(user_id, status, updated_at desc);

drop trigger if exists trg_diaries_set_updated_at on public.diaries;
create trigger trg_diaries_set_updated_at
before update on public.diaries
for each row execute function public.set_updated_at();

create or replace function public.diaries_force_owner()
returns trigger as $$
begin
  new.user_id := auth.uid();
  new.tags := public.normalize_tags(new.tags);
  return new;
end;
$$ language plpgsql security definer;

alter function public.diaries_force_owner() set search_path = public, auth;

drop trigger if exists trg_diaries_force_owner on public.diaries;
create trigger trg_diaries_force_owner
before insert on public.diaries
for each row execute function public.diaries_force_owner();

create or replace function public.diaries_normalize_tags_on_update()
returns trigger as $$
begin
  new.tags := public.normalize_tags(new.tags);
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_diaries_normalize_tags_on_update on public.diaries;
create trigger trg_diaries_normalize_tags_on_update
before update of tags on public.diaries
for each row execute function public.diaries_normalize_tags_on_update();

-- =========================================================
-- 5) user_tags
-- =========================================================
create table if not exists public.user_tags (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tag text not null,
  usage_count int not null default 0,
  last_used_at timestamptz not null default now(),
  created_at timestamptz not null default now(),

  constraint user_tags_tag_len
    check (char_length(tag) <= 20),

  constraint user_tags_tag_valid
    check (tag ~ '^[^\s]{1,20}$'),

  constraint user_tags_usage_count_nonneg
    check (usage_count >= 0)
);

create unique index if not exists user_tags_unique_per_user
on public.user_tags(user_id, tag);

create or replace function public.user_tags_force_owner()
returns trigger as $$
begin
  new.user_id := auth.uid();
  new.tag := lower(trim(regexp_replace(new.tag, '^#+', '')));
  return new;
end;
$$ language plpgsql security definer;

alter function public.user_tags_force_owner() set search_path = public, auth;

drop trigger if exists trg_user_tags_force_owner on public.user_tags;
create trigger trg_user_tags_force_owner
before insert on public.user_tags
for each row execute function public.user_tags_force_owner();

create or replace function public.sync_user_tags_from_diary()
returns trigger as $$
declare
  v_user uuid;
begin
  if tg_op = 'INSERT' then
    v_user := new.user_id;

    insert into public.user_tags(user_id, tag, usage_count, last_used_at)
    select
      v_user,
      t.tag,
      1,
      now()
    from (
      select distinct unnest(coalesce(new.tags, array[]::text[])) as tag
    ) t
    on conflict (user_id, tag)
    do update set
      usage_count = public.user_tags.usage_count + 1,
      last_used_at = now();

    return new;
  end if;

  if tg_op = 'UPDATE' then
    v_user := new.user_id;

    insert into public.user_tags(user_id, tag, usage_count, last_used_at)
    select
      v_user,
      t.tag,
      1,
      now()
    from (
      select distinct unnest(coalesce(new.tags, array[]::text[])) as tag
      except
      select distinct unnest(coalesce(old.tags, array[]::text[])) as tag
    ) t
    on conflict (user_id, tag)
    do update set
      usage_count = public.user_tags.usage_count + 1,
      last_used_at = now();

    update public.user_tags ut
    set usage_count = ut.usage_count - 1
    where ut.user_id = v_user
      and ut.tag in (
        select tag from (
          select distinct unnest(coalesce(old.tags, array[]::text[])) as tag
          except
          select distinct unnest(coalesce(new.tags, array[]::text[])) as tag
        ) x
      );

    delete from public.user_tags
    where user_id = v_user
      and usage_count <= 0;

    return new;
  end if;

  if tg_op = 'DELETE' then
    v_user := old.user_id;

    update public.user_tags ut
    set usage_count = ut.usage_count - 1
    where ut.user_id = v_user
      and ut.tag in (
        select distinct unnest(coalesce(old.tags, array[]::text[]))
      );

    delete from public.user_tags
    where user_id = v_user
      and usage_count <= 0;

    return old;
  end if;

  return null;
end;
$$ language plpgsql security definer;

alter function public.sync_user_tags_from_diary() set search_path = public, auth;

drop trigger if exists trg_sync_user_tags_from_diary_ins on public.diaries;
create trigger trg_sync_user_tags_from_diary_ins
after insert on public.diaries
for each row execute function public.sync_user_tags_from_diary();

drop trigger if exists trg_sync_user_tags_from_diary_upd on public.diaries;
create trigger trg_sync_user_tags_from_diary_upd
after update of tags on public.diaries
for each row execute function public.sync_user_tags_from_diary();

drop trigger if exists trg_sync_user_tags_from_diary_del on public.diaries;
create trigger trg_sync_user_tags_from_diary_del
after delete on public.diaries
for each row execute function public.sync_user_tags_from_diary();

-- =========================================================
-- 6) diary_images
-- =========================================================
create table if not exists public.diary_images (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  diary_id uuid not null references public.diaries(id) on delete cascade,
  storage_path text not null,
  created_at timestamptz not null default now()
);

create index if not exists diary_images_diary_idx
on public.diary_images(diary_id, created_at asc);

alter table public.diary_images
drop constraint if exists diary_images_storage_path_owner;

alter table public.diary_images
add constraint diary_images_storage_path_owner
check (split_part(storage_path, '/', 1) = user_id::text);

create or replace function public.diary_images_before_insert()
returns trigger as $$
declare
  v_user uuid := auth.uid();
  v_cnt int;
  v_ok int;
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  new.user_id := v_user;

  select 1 into v_ok
  from public.diaries d
  where d.id = new.diary_id and d.user_id = v_user;

  if v_ok is null then
    raise exception 'Diary not found or not owned by user';
  end if;

  select count(*) into v_cnt
  from public.diary_images i
  where i.diary_id = new.diary_id;

  if v_cnt >= 3 then
    raise exception 'Max 3 images per diary';
  end if;

  return new;
end;
$$ language plpgsql security definer;

alter function public.diary_images_before_insert() set search_path = public, auth;

drop trigger if exists trg_diary_images_before_insert on public.diary_images;
create trigger trg_diary_images_before_insert
before insert on public.diary_images
for each row execute function public.diary_images_before_insert();

-- =========================================================
-- 6.1) diary_ai_generations
-- =========================================================
create table if not exists public.diary_ai_generations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  diary_id uuid not null references public.diaries(id) on delete cascade,
  entry_date date not null,

  -- raw snapshot at generation time
  raw_content text not null,
  raw_emoji text not null,
  raw_tags text[],
  raw_structured_data jsonb,

  -- AI result snapshot
  title text not null,
  generated_body text not null,
  used_preference jsonb,
  structured_patch jsonb,

  -- metadata
  source_status_before text,
  ai_count_after int not null,
  created_at timestamptz not null default now(),

  constraint gen_raw_content_len
    check (char_length(raw_content) <= 2000),

  constraint gen_raw_emoji_not_blank
    check (char_length(trim(raw_emoji)) > 0),

  constraint gen_raw_tags_valid
    check (public.validate_tags(raw_tags)),

  constraint gen_title_len
    check (char_length(title) <= 100),

  constraint gen_body_len
    check (char_length(generated_body) <= 4000),

  constraint gen_ai_count_range
    check (ai_count_after >= 1 and ai_count_after <= 3),

  constraint gen_source_status_before_enum
    check (
      source_status_before is null
      or source_status_before in ('raw_draft','need_review','need_regenerate','final')
    )
);

create index if not exists diary_ai_generations_diary_idx
on public.diary_ai_generations(diary_id, created_at desc);

create index if not exists diary_ai_generations_user_date_idx
on public.diary_ai_generations(user_id, entry_date desc, created_at desc);

create or replace function public.diary_ai_generations_before_insert()
returns trigger as $$
declare
  v_user uuid := auth.uid();
  -- FIX: Use auth.role() or parse the claims jsonb directly
  v_role text := coalesce(auth.role(), current_setting('request.jwt.claims', true)::jsonb ->> 'role');
  v_ok int;
begin
  if v_role = 'service_role' then
    return new;
  end if;

  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  new.user_id := v_user;

  select 1 into v_ok
  from public.diaries d
  where d.id = new.diary_id and d.user_id = v_user;

  if v_ok is null then
    raise exception 'Diary not found or not owned by user';
  end if;

  return new;
end;
$$ language plpgsql security definer;


alter function public.diary_ai_generations_before_insert() set search_path = public, auth;

drop trigger if exists trg_diary_ai_generations_before_insert on public.diary_ai_generations;
create trigger trg_diary_ai_generations_before_insert
before insert on public.diary_ai_generations
for each row execute function public.diary_ai_generations_before_insert();

-- =========================================================
-- 7) insights
-- =========================================================
create table if not exists public.insights (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,

  period text not null,
  start_date date not null,
  end_date date not null,

  total_entries int,

  last_7_days_count int,
  last_7_days_emotions jsonb,

  overall_mood_word text,
  overall_mood_text text,
  key_insights text[],
  ai_suggestions text[],

  best_period_start_date date,
  best_period_end_date date,
  best_period_summary text,


  created_at timestamptz not null default now(),

  constraint insights_period_enum
    check (period in ('last_7_days','monthly')),

  constraint insights_date_range_valid
    check (start_date <= end_date),

  constraint insights_total_entries_nonneg
    check (total_entries is null or total_entries >= 0),

  constraint insights_last_7_days_count_nonneg
    check (last_7_days_count is null or last_7_days_count >= 0),

  constraint insights_last_7_days_count_max_7
    check (last_7_days_count is null or last_7_days_count <= 7),

  constraint insights_last_7_days_emotions_is_array
    check (
      last_7_days_emotions is null
      or jsonb_typeof(last_7_days_emotions) = 'array'
    ),

  constraint insights_overall_mood_word_len
    check (
      overall_mood_word is null or char_length(overall_mood_word) <= 50
    ),

  constraint insights_overall_mood_text_len
    check (
      overall_mood_text is null or char_length(overall_mood_text) <= 500
    ),

  constraint insights_key_insights_max_3
    check (
      key_insights is null
      or cardinality(key_insights) <= 3
    ),

  constraint insights_ai_suggestions_max_3
    check (
      ai_suggestions is null
      or cardinality(ai_suggestions) <= 3
    ),

  constraint insights_best_period_summary_len
    check (
      best_period_summary is null
      or char_length(best_period_summary) <= 1000
    ),

  constraint insights_best_period_range_valid
    check (
      best_period_start_date is null
      or best_period_end_date is null
      or best_period_start_date <= best_period_end_date
    ),

  constraint insights_best_period_only_for_last7
    check (
      period = 'last_7_days'
      or (
        best_period_start_date is null
        and best_period_end_date is null
        and best_period_summary is null
      )
    ),

  constraint insights_best_period_all_or_none
    check (
      (
        best_period_start_date is null
        and best_period_end_date is null
        and best_period_summary is null
      )
      or
      (
        best_period_start_date is not null
        and best_period_end_date is not null
        and best_period_summary is not null
      )
    ),

  constraint insights_window_len_by_period
    check (
      (period = 'last_7_days' and end_date - start_date = 6)
      or
      (period = 'monthly' and end_date >= start_date)
    )
);

create index if not exists insights_user_period_idx
on public.insights(user_id, period, end_date desc, created_at desc);

create unique index if not exists insights_unique_window
on public.insights(user_id, period, start_date, end_date);

create or replace function public.insights_force_owner()
returns trigger as $$
begin
  new.user_id := auth.uid();
  return new;
end;
$$ language plpgsql security definer;

alter function public.insights_force_owner() set search_path = public, auth;

drop trigger if exists trg_insights_force_owner on public.insights;
create trigger trg_insights_force_owner
before insert on public.insights
for each row execute function public.insights_force_owner();

-- =========================================================
-- 8) RPCs
-- =========================================================

-- 8.1 save_offline_draft
create or replace function public.save_offline_draft(
  p_entry_date date,
  p_content text,
  p_emoji text,
  p_tags text[] default null,
  p_structured_data jsonb default null
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_row public.diaries;
  v_tags text[];
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  if p_content is null or char_length(trim(p_content)) = 0 then
    raise exception 'content is required';
  end if;

  if p_emoji is null or char_length(trim(p_emoji)) = 0 then
    raise exception 'emoji is required';
  end if;

  v_tags := public.normalize_tags(p_tags);

  insert into public.diaries(
    user_id, entry_date, origin, status,
    content, emoji, tags, structured_data
  )
  values (
    v_user, p_entry_date, 'offline', 'raw_draft',
    p_content, p_emoji, v_tags, p_structured_data
  )
  on conflict (user_id, entry_date)
  do update set
    content = excluded.content,
    emoji = excluded.emoji,
    tags = excluded.tags,
    structured_data = coalesce(excluded.structured_data, public.diaries.structured_data)
  returning * into v_row;

  return v_row;
end;
$$;

alter function public.save_offline_draft(date, text, text, text[], jsonb)
set search_path = public, auth;

-- 8.2 finalize_entry
create or replace function public.finalize_entry(
  p_entry_date date,
  p_title text,
  p_final_body text
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_row public.diaries;
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  if p_title is null or char_length(trim(p_title)) = 0 then
    raise exception 'title required';
  end if;

  if p_final_body is null or char_length(trim(p_final_body)) = 0 then
    raise exception 'final_body required';
  end if;

  update public.diaries
  set
    title = p_title,
    final_body = p_final_body,
    status = 'final',
    origin = 'online'
  where user_id = v_user
    and entry_date = p_entry_date
  returning * into v_row;

  if not found then
    raise exception 'Entry not found for this date';
  end if;

  return v_row;
end;
$$;

alter function public.finalize_entry(date, text, text)
set search_path = public, auth;

-- 8.3 update_tags
create or replace function public.update_tags(
  p_entry_date date,
  p_tags text[]
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_row public.diaries;
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  update public.diaries
  set tags = public.normalize_tags(p_tags)
  where user_id = v_user
    and entry_date = p_entry_date
  returning * into v_row;

  if not found then
    raise exception 'Entry not found for this date';
  end if;

  return v_row;
end;
$$;

alter function public.update_tags(date, text[])
set search_path = public, auth;

-- 8.4 get_my_tag_stats
create or replace function public.get_my_tag_stats()
returns table (
  tag text,
  usage_count bigint
)
language sql
security definer
as $$
  select
    tag,
    usage_count::bigint
  from public.user_tags
  where user_id = auth.uid()
  order by usage_count desc, tag asc;
$$;

alter function public.get_my_tag_stats()
set search_path = public, auth;

-- 8.5 update_review_entry
create or replace function public.update_review_entry(
  p_entry_date date,
  p_title text,
  p_generated_body text,
  p_structured_patch jsonb default null
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_row public.diaries;
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  if p_title is null or char_length(trim(p_title)) = 0 then
    raise exception 'title required';
  end if;

  if p_generated_body is null or char_length(trim(p_generated_body)) = 0 then
    raise exception 'generated_body required';
  end if;

  update public.diaries
  set
    title = p_title,
    generated_body = p_generated_body,
    status = 'need_review',
    origin = 'online',
    structured_data = case
      when p_structured_patch is null then structured_data
      else coalesce(structured_data, '{}'::jsonb) || p_structured_patch
    end
  where user_id = v_user
    and entry_date = p_entry_date
  returning * into v_row;

  if not found then
    raise exception 'Entry not found for this date';
  end if;

  return v_row;
end;
$$;

alter function public.update_review_entry(date, text, text, jsonb)
set search_path = public, auth;

-- 8.6 update_emoji
create or replace function public.update_emoji(
  p_entry_date date,
  p_emoji text
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_row public.diaries;
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  if p_emoji is null or char_length(trim(p_emoji)) = 0 then
    raise exception 'emoji required';
  end if;

  update public.diaries
  set emoji = p_emoji
  where user_id = v_user
    and entry_date = p_entry_date
  returning * into v_row;

  if not found then
    raise exception 'Entry not found for this date';
  end if;

  return v_row;
end;
$$;

alter function public.update_emoji(date, text)
set search_path = public, auth;

-- 8.7 request_regenerate
create or replace function public.request_regenerate(
  p_entry_date date,
  p_clear_previous boolean default false
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
  v_row public.diaries;
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  update public.diaries
  set
    status = 'need_regenerate',
    title = case when p_clear_previous then null else title end,
    generated_body = case when p_clear_previous then null else generated_body end,
    final_body = case when p_clear_previous then null else final_body end,
    used_preference = case when p_clear_previous then null else used_preference end
  where user_id = v_user
    and entry_date = p_entry_date
    and ai_count < 3
  returning * into v_row;

  if not found then
    raise exception 'Entry not found or AI regenerate limit reached';
  end if;

  return v_row;
end;
$$;

alter function public.request_regenerate(date, boolean)
set search_path = public, auth;

-- 8.8 complete_ai_generation
create or replace function public.complete_ai_generation(
  p_entry_date date,
  p_title text,
  p_generated_body text,
  p_used_preference jsonb default null,
  p_structured_patch jsonb default null,
  p_user_id uuid default null
)
returns public.diaries
language plpgsql
security definer
as $$
declare
  v_target_user uuid;
  v_existing public.diaries;
  v_row public.diaries;
  v_is_service_role boolean;
begin
  -- 1. 修正身份检查逻辑：直接检查当前角色是否为 service_role
  v_is_service_role := (current_user = 'service_role' or current_setting('role', true) = 'service_role');

  if v_is_service_role then
    if p_user_id is null then
      raise exception 'p_user_id is required when called by service_role';
    end if;
    v_target_user := p_user_id;  -- 使用传递的 p_user_id
  else
    v_target_user := auth.uid();  -- 对于其他用户，使用 JWT Token 中的用户 ID
    if v_target_user is null then
      raise exception 'Not authenticated';  -- 如果没有 JWT Token，则抛出错误
    end if;
  end if;

  -- 后续操作：获取已有的 diary 记录
  select * into v_existing
  from public.diaries
  where user_id = v_target_user
    and entry_date = p_entry_date;

  if not found then
    raise exception 'Entry not found for user % on date %', v_target_user, p_entry_date;
  end if;

  -- 更新 diary 记录
  update public.diaries
  set
    title = p_title,
    generated_body = p_generated_body,
    status = 'need_review',
    origin = 'online',
    used_preference = coalesce(p_used_preference, used_preference),
    structured_data = case
      when p_structured_patch is null then structured_data
      else coalesce(structured_data, '{}'::jsonb) || p_structured_patch
    end,
    ai_count = ai_count + 1
  where id = v_existing.id
  returning * into v_row;

  -- 插入 diary_ai_generations 记录
  insert into public.diary_ai_generations(
    user_id, diary_id, entry_date, raw_content, raw_emoji, raw_tags,
    raw_structured_data, title, generated_body, used_preference,
    structured_patch, source_status_before, ai_count_after
  )
  values (
    v_existing.user_id, v_existing.id, v_existing.entry_date,
    v_existing.content, v_existing.emoji, v_existing.tags,
    v_existing.structured_data, p_title, p_generated_body,
    p_used_preference, p_structured_patch, v_existing.status, v_row.ai_count
  );

  return v_row;
end;
$$;

alter function public.complete_ai_generation(date, text, text, jsonb, jsonb, uuid)
set search_path = public, auth;

-- 8.9 get_ai_generation_status
create or replace function public.get_ai_generation_status(
  p_entry_date date,
  p_user_id uuid default null
)
returns table (
  status text,
  title text,
  generated_body text,
  ai_count int,
  updated_at timestamptz,
  is_ready boolean
)
language plpgsql
security definer
as $$
declare
  v_auth_user uuid := auth.uid();
  v_role text := current_setting('request.jwt.claim.role', true);
  v_target_user uuid;
begin
  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  if v_role = 'service_role' then
    if p_user_id is null then
      raise exception 'p_user_id is required when called by service_role';
    end if;
    v_target_user := p_user_id;
  else
    if v_auth_user is null then
      raise exception 'Not authenticated';
    end if;
    v_target_user := coalesce(p_user_id, v_auth_user);

    if v_target_user <> v_auth_user then
      raise exception 'Cannot query another user''s generation status';
    end if;
  end if;

  return query
  select
    d.status,
    d.title,
    d.generated_body,
    d.ai_count,
    d.updated_at,
    (
      d.status = 'need_review'
      and d.title is not null
      and d.generated_body is not null
    ) as is_ready
  from public.diaries d
  where d.user_id = v_target_user
    and d.entry_date = p_entry_date;
end;
$$;

alter function public.get_ai_generation_status(date, uuid)
set search_path = public, auth;

-- 8.10 delete_diary
create or replace function public.delete_diary(
  p_entry_date date
)
returns void
language plpgsql
security definer
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Not authenticated';
  end if;

  if p_entry_date is null then
    raise exception 'entry_date is required';
  end if;

  delete from public.diaries
  where user_id = v_user
    and entry_date = p_entry_date;

  if not found then
    raise exception 'Entry not found for this date';
  end if;
end;
$$;

alter function public.delete_diary(date)
set search_path = public, auth;

-- =========================================================
-- 9) Grants
-- =========================================================
grant execute on function public.save_offline_draft(date, text, text, text[], jsonb) to authenticated;
grant execute on function public.finalize_entry(date, text, text) to authenticated;
grant execute on function public.update_tags(date, text[]) to authenticated;
grant execute on function public.get_my_tag_stats() to authenticated;
grant execute on function public.update_review_entry(date, text, text, jsonb) to authenticated;
grant execute on function public.update_emoji(date, text) to authenticated;
grant execute on function public.request_regenerate(date, boolean) to authenticated;
grant execute on function public.complete_ai_generation(date, text, text, jsonb, jsonb, uuid) to authenticated;
grant execute on function public.get_ai_generation_status(date, uuid) to authenticated;
grant execute on function public.delete_diary(date) to authenticated;

grant select, insert, update, delete on table public.diaries to authenticated;
grant select, insert, delete on table public.diary_images to authenticated;
grant select, insert, delete on table public.diary_ai_generations to authenticated;
grant select, insert, update on table public.user_preferences to authenticated;
grant select, insert, update on table public.user_profile to authenticated;
grant select, insert on table public.user_tags to authenticated;
grant select on table public.insights to authenticated;

-- =========================================================
-- 10) Enable RLS
-- =========================================================
alter table public.diaries enable row level security;
alter table public.diary_images enable row level security;
alter table public.diary_ai_generations enable row level security;
alter table public.user_preferences enable row level security;
alter table public.user_profile enable row level security;
alter table public.user_tags enable row level security;
alter table public.insights enable row level security;

-- =========================================================
-- 11) RLS Policies
-- =========================================================

-- diaries
drop policy if exists "diaries_select_own" on public.diaries;
create policy "diaries_select_own"
on public.diaries
for select
using (user_id = auth.uid());

drop policy if exists "diaries_insert_own" on public.diaries;
create policy "diaries_insert_own"
on public.diaries
for insert
with check (user_id = auth.uid());

drop policy if exists "diaries_update_own" on public.diaries;
create policy "diaries_update_own"
on public.diaries
for update
using (user_id = auth.uid())
with check (user_id = auth.uid());

drop policy if exists "diaries_delete_own" on public.diaries;
create policy "diaries_delete_own"
on public.diaries
for delete
using (user_id = auth.uid());

-- diary_images
drop policy if exists "images_select_own" on public.diary_images;
create policy "images_select_own"
on public.diary_images
for select
using (user_id = auth.uid());

drop policy if exists "images_insert_own" on public.diary_images;
create policy "images_insert_own"
on public.diary_images
for insert
with check (user_id = auth.uid());

drop policy if exists "images_update_none" on public.diary_images;
create policy "images_update_none"
on public.diary_images
for update
using (false);

drop policy if exists "images_delete_own" on public.diary_images;
create policy "images_delete_own"
on public.diary_images
for delete
using (user_id = auth.uid());

-- diary_ai_generations
drop policy if exists "gen_select_own" on public.diary_ai_generations;
create policy "gen_select_own"
on public.diary_ai_generations
for select
using (user_id = auth.uid());

drop policy if exists "gen_insert_own" on public.diary_ai_generations;
create policy "gen_insert_own"
on public.diary_ai_generations
for insert
with check (user_id = auth.uid());

drop policy if exists "gen_update_none" on public.diary_ai_generations;
create policy "gen_update_none"
on public.diary_ai_generations
for update
using (false);

drop policy if exists "gen_delete_own" on public.diary_ai_generations;
create policy "gen_delete_own"
on public.diary_ai_generations
for delete
using (user_id = auth.uid());

-- user_preferences
drop policy if exists "prefs_select_own" on public.user_preferences;
create policy "prefs_select_own"
on public.user_preferences
for select
using (user_id = auth.uid());

drop policy if exists "prefs_insert_own" on public.user_preferences;
create policy "prefs_insert_own"
on public.user_preferences
for insert
with check (user_id = auth.uid());

drop policy if exists "prefs_update_own" on public.user_preferences;
create policy "prefs_update_own"
on public.user_preferences
for update
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- user_profile
drop policy if exists "profile_select_own" on public.user_profile;
create policy "profile_select_own"
on public.user_profile
for select
using (user_id = auth.uid());

drop policy if exists "profile_insert_own" on public.user_profile;
create policy "profile_insert_own"
on public.user_profile
for insert
with check (user_id = auth.uid());

drop policy if exists "profile_update_own" on public.user_profile;
create policy "profile_update_own"
on public.user_profile
for update
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- user_tags
drop policy if exists "user_tags_select_own" on public.user_tags;
create policy "user_tags_select_own"
on public.user_tags
for select
using (user_id = auth.uid());

drop policy if exists "user_tags_insert_own" on public.user_tags;
create policy "user_tags_insert_own"
on public.user_tags
for insert
with check (user_id = auth.uid());

drop policy if exists "user_tags_update_none" on public.user_tags;
create policy "user_tags_update_none"
on public.user_tags
for update
using (false);

drop policy if exists "user_tags_delete_none" on public.user_tags;
create policy "user_tags_delete_none"
on public.user_tags
for delete
using (false);

-- insights
drop policy if exists "insights_select_own" on public.insights;
create policy "insights_select_own"
on public.insights
for select
using (user_id = auth.uid());

drop policy if exists "insights_insert_own" on public.insights;
create policy "insights_insert_own"
on public.insights
for insert
with check (user_id = auth.uid());

drop policy if exists "insights_update_none" on public.insights;
create policy "insights_update_none"
on public.insights
for update
using (false);

drop policy if exists "insights_delete_none" on public.insights;
create policy "insights_delete_none"
on public.insights
for delete
using (false);

-- =========================================================
-- 12) Storage RLS Policies
-- =========================================================

-- diary-images bucket
drop policy if exists "diary_images_read_own" on storage.objects;
create policy "diary_images_read_own"
on storage.objects
for select
using (
  bucket_id = 'diary-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "diary_images_insert_own" on storage.objects;
create policy "diary_images_insert_own"
on storage.objects
for insert
with check (
  bucket_id = 'diary-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "diary_images_update_own" on storage.objects;
create policy "diary_images_update_own"
on storage.objects
for update
using (
  bucket_id = 'diary-images'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'diary-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "diary_images_delete_own" on storage.objects;
create policy "diary_images_delete_own"
on storage.objects
for delete
using (
  bucket_id = 'diary-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- avatars bucket
drop policy if exists "avatars_read_own" on storage.objects;
create policy "avatars_read_own"
on storage.objects
for select
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "avatars_insert_own" on storage.objects;
create policy "avatars_insert_own"
on storage.objects
for insert
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "avatars_update_own" on storage.objects;
create policy "avatars_update_own"
on storage.objects
for update
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "avatars_delete_own" on storage.objects;
create policy "avatars_delete_own"
on storage.objects
for delete
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);
