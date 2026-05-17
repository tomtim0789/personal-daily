-- =====================================================================
-- 在线同步计划与复盘 · 初始化 Schema
-- 目标库：Supabase (PostgreSQL 15+)
-- 约定：snake_case、UUID 主键、所有业务表启用 RLS
-- =====================================================================

create extension if not exists "pgcrypto";

-- ---------- 1. profiles ---------------------------------------------------
create table public.profiles (
  id                 uuid        primary key references auth.users(id) on delete cascade,
  display_name       text        not null default '',
  avatar_url         text,
  timezone           text        not null default 'Asia/Shanghai',
  weekly_review_day  smallint    not null default 0 check (weekly_review_day between 0 and 6),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- ---------- 2. categories -------------------------------------------------
create table public.categories (
  id                   uuid        primary key default gen_random_uuid(),
  user_id              uuid        references public.profiles(id) on delete cascade,
  name                 text        not null,
  color                text        not null default '#3b82f6',
  dimension            text        not null check (dimension in ('work','study','exercise','leisure','other')),
  daily_limit_minutes  int         check (daily_limit_minutes is null or daily_limit_minutes > 0),
  sort_order           int         not null default 0,
  created_at           timestamptz not null default now()
);

create index categories_user_id_idx on public.categories(user_id);

-- ---------- 3. tasks ------------------------------------------------------
create table public.tasks (
  id                   uuid        primary key default gen_random_uuid(),
  user_id              uuid        not null references public.profiles(id) on delete cascade,
  category_id          uuid        references public.categories(id) on delete set null,
  title                text        not null,
  description          text,
  priority             smallint    not null default 3 check (priority between 1 and 4),
  planned_start_at     timestamptz not null,
  planned_end_at       timestamptz not null,
  actual_start_at      timestamptz,
  actual_end_at        timestamptz,
  status               text        not null default 'planned'
                       check (status in ('planned','in_progress','done','skipped')),
  completion_rate      smallint    not null default 0 check (completion_rate between 0 and 100),
  over_limit_alerted   boolean     not null default false,
  recurrence_rule      text,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  constraint tasks_time_range_ck check (planned_end_at > planned_start_at)
);

create index tasks_user_planned_idx on public.tasks(user_id, planned_start_at);
create index tasks_user_status_idx  on public.tasks(user_id, status);

-- ---------- 4. reviews ----------------------------------------------------
create table public.reviews (
  id            uuid        primary key default gen_random_uuid(),
  user_id       uuid        not null references public.profiles(id) on delete cascade,
  kind          text        not null check (kind in ('daily','weekly')),
  period_start  date        not null,
  period_end    date        not null,
  score         smallint    check (score between 1 and 10),
  mood          text        check (mood in ('great','good','ok','bad')),
  highlights    text,
  improvements  text,
  notes         text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (user_id, kind, period_start)
);

-- ---------- 5. review_task_snapshots --------------------------------------
create table public.review_task_snapshots (
  id                   uuid        primary key default gen_random_uuid(),
  review_id            uuid        not null references public.reviews(id) on delete cascade,
  task_id              uuid        references public.tasks(id) on delete set null,
  category_dimension   text        not null,
  planned_minutes      int         not null default 0,
  actual_minutes       int         not null default 0,
  completion_rate      smallint    not null default 0
);

create index review_snapshots_review_idx on public.review_task_snapshots(review_id);

-- ---------- 6. sync_state -------------------------------------------------
create table public.sync_state (
  user_id         uuid        not null references public.profiles(id) on delete cascade,
  device_id       text        not null,
  last_pulled_at  timestamptz not null default now(),
  primary key (user_id, device_id)
);

-- =====================================================================
-- updated_at 自动维护
-- =====================================================================
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger profiles_touch  before update on public.profiles
  for each row execute function public.touch_updated_at();
create trigger tasks_touch     before update on public.tasks
  for each row execute function public.touch_updated_at();
create trigger reviews_touch   before update on public.reviews
  for each row execute function public.touch_updated_at();

-- =====================================================================
-- RLS（行级安全）
-- 策略：用户仅可访问 user_id = auth.uid() 的数据
-- categories 例外：user_id 为 NULL 的系统预置项对所有登录用户可读
-- =====================================================================
alter table public.profiles               enable row level security;
alter table public.categories             enable row level security;
alter table public.tasks                  enable row level security;
alter table public.reviews                enable row level security;
alter table public.review_task_snapshots  enable row level security;
alter table public.sync_state             enable row level security;

-- profiles
create policy "profiles self read"   on public.profiles
  for select using (auth.uid() = id);
create policy "profiles self write"  on public.profiles
  for update using (auth.uid() = id);
create policy "profiles self insert" on public.profiles
  for insert with check (auth.uid() = id);

-- categories（读：自己的 + 系统预置；写：仅自己的）
create policy "categories read"   on public.categories
  for select using (user_id is null or auth.uid() = user_id);
create policy "categories insert" on public.categories
  for insert with check (auth.uid() = user_id);
create policy "categories update" on public.categories
  for update using (auth.uid() = user_id);
create policy "categories delete" on public.categories
  for delete using (auth.uid() = user_id);

-- tasks
create policy "tasks all" on public.tasks
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- reviews
create policy "reviews all" on public.reviews
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- review_task_snapshots（通过父表 reviews 鉴权）
create policy "review snapshots all" on public.review_task_snapshots
  for all using (
    exists (select 1 from public.reviews r
            where r.id = review_task_snapshots.review_id
              and r.user_id = auth.uid())
  ) with check (
    exists (select 1 from public.reviews r
            where r.id = review_task_snapshots.review_id
              and r.user_id = auth.uid())
  );

-- sync_state
create policy "sync_state all" on public.sync_state
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
