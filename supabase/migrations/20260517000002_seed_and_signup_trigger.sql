-- =====================================================================
-- 种子数据 + 新用户自动初始化
-- 思路：
--   1. 在 public.categories 中插入 user_id = NULL 的 4 条系统预置分类
--      —— 所有登录用户均可读（由 RLS 策略允许）
--   2. 注册触发器：每当 auth.users 新增一行，自动：
--        a. 创建 profiles
--        b. 把 4 条系统预置分类 "克隆" 一份到该用户名下（这样用户也能编辑/排序）
--        c. 插入 4 条 demo tasks（覆盖 4 种维度，含"主机游戏" 30 分钟上限演示）
-- =====================================================================

-- ---------- 系统预置分类 -----------------------------------------------
insert into public.categories (id, user_id, name, color, dimension, daily_limit_minutes, sort_order) values
  (gen_random_uuid(), null, '专注工作', '#ef4444', 'work',     null, 1),
  (gen_random_uuid(), null, '学术研究', '#8b5cf6', 'study',    null, 2),
  (gen_random_uuid(), null, '运动锻炼', '#10b981', 'exercise', null, 3),
  (gen_random_uuid(), null, '休闲娱乐', '#f59e0b', 'leisure',  30,   4);

-- ---------- 新用户初始化函数 ------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer        -- 以函数所有者权限执行，绕过 RLS 完成初始化
set search_path = public
as $$
declare
  v_work_id     uuid;
  v_study_id    uuid;
  v_exercise_id uuid;
  v_leisure_id  uuid;
  v_today       date := (now() at time zone 'Asia/Shanghai')::date;
begin
  -- a) 创建用户档案
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1)));

  -- b) 克隆 4 条系统预置分类到该用户名下
  insert into public.categories (user_id, name, color, dimension, daily_limit_minutes, sort_order)
  select new.id, name, color, dimension, daily_limit_minutes, sort_order
    from public.categories
   where user_id is null;

  -- 取回刚克隆的各 dimension 的 id，供下方 demo tasks 引用
  select id into v_work_id     from public.categories where user_id = new.id and dimension = 'work'     limit 1;
  select id into v_study_id    from public.categories where user_id = new.id and dimension = 'study'    limit 1;
  select id into v_exercise_id from public.categories where user_id = new.id and dimension = 'exercise' limit 1;
  select id into v_leisure_id  from public.categories where user_id = new.id and dimension = 'leisure'  limit 1;

  -- c) 插入 4 条 demo tasks（基于今日上海时间排布）
  insert into public.tasks
    (user_id, category_id, title, description, priority, planned_start_at, planned_end_at, status)
  values
    (new.id, v_work_id,
     '硬件开发调试（Zynq/ESP32 USB通信测试）',
     '验证 Zynq 与 ESP32 之间的 USB CDC 通信链路，定位丢包问题。',
     1,
     (v_today + time '09:30') at time zone 'Asia/Shanghai',
     (v_today + time '12:00') at time zone 'Asia/Shanghai',
     'planned'),
    (new.id, v_study_id,
     '论文与开题报告撰写',
     '推进开题报告 "研究背景" 与 "国内外现状" 章节。',
     2,
     (v_today + time '14:00') at time zone 'Asia/Shanghai',
     (v_today + time '17:00') at time zone 'Asia/Shanghai',
     'planned'),
    (new.id, v_exercise_id,
     '游泳/打篮球',
     '体能维持，二选一即可。',
     3,
     (v_today + time '18:30') at time zone 'Asia/Shanghai',
     (v_today + time '19:30') at time zone 'Asia/Shanghai',
     'planned'),
    (new.id, v_leisure_id,
     '主机游戏',
     '休闲解压。⚠️ 该分类设置了 30 分钟/日的时长上限，超出后将触发提醒。',
     4,
     (v_today + time '21:00') at time zone 'Asia/Shanghai',
     (v_today + time '21:30') at time zone 'Asia/Shanghai',
     'planned');

  return new;
end $$;

-- ---------- 注册触发器到 auth.users -----------------------------------
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
