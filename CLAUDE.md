# 同步计划与复盘 — 项目说明

## 技术栈
- **Next.js 14**（App Router、TypeScript、Server Components）
- **Tailwind CSS 3.4**
- **PWA**：`@ducanh2912/next-pwa`（生产构建自动注册 service worker）
- **Supabase**：Auth + PostgreSQL + Realtime + RLS；客户端用 `@supabase/ssr`

## 目录结构
```
app/
  (auth)/login/                # 公开路由
  (app)/                       # 受保护路由（middleware 拦截未登录）
    today/  plan/  stats/  settings/
    layout.tsx                 # 响应式导航（PC 左侧栏 / 移动底部 Tab）
  layout.tsx  globals.css  page.tsx
components/                    # UI 组件（阶段 2 起开始填充）
lib/
  supabase/{client,server,middleware}.ts
  utils/{cn,time}.ts
middleware.ts                  # 路由级 Auth 守卫
supabase/
  config.toml
  migrations/
    20260517000001_init_schema.sql            # 6 表 + 索引 + 触发器 + RLS
    20260517000002_seed_and_signup_trigger.sql # 系统预置 4 分类 + 新用户初始化
public/
  manifest.json
  icons/  (放置 192/512 png；见 icons/README.txt)
types/database.ts              # supabase gen types 自动覆盖
```

## 首次启动（一次性）

### 1) 安装依赖
```powershell
pnpm install
```

### 2) Supabase：二选一
**A. 本地开发（推荐先用这个看效果）**
需要先装 Docker Desktop。
```powershell
pnpm dlx supabase start        # 拉起本地 Postgres + Studio + Auth
pnpm db:push                   # 应用 migrations/
pnpm db:types                  # 生成 types/database.ts
```
本地 Studio 在 http://localhost:54323，URL/anon key 由 `supabase start` 输出。

**B. 直接用云端项目**
1. 在 https://supabase.com 创建项目，拿到 Project URL / anon key / project ref
2. `pnpm dlx supabase link --project-ref <ref>`
3. `pnpm dlx supabase db push` 把 migrations/ 推到云端
4. 生成类型：
   ```powershell
   pnpm dlx supabase gen types typescript --project-id <ref> --schema public > types/database.ts
   ```

### 3) 环境变量
复制 `.env.example` → `.env.local`，填入步骤 2 拿到的 URL 与 anon key。

### 4) 启动 Dev Server
```powershell
pnpm dev
```
打开 http://localhost:3000，未登录会跳到 `/login`。

## 验证 Phase 0 是否完成
- [ ] `pnpm typecheck` 无错（generated types 覆盖后才会全绿）
- [ ] 注册一个测试账号 → Supabase Studio 的 `profiles` / `categories` / `tasks` 三张表中应各自出现 1 / 4 / 4 行
- [ ] 4 条 demo tasks 中 "主机游戏" 的 `category` 关联到 `daily_limit_minutes = 30` 的"休闲娱乐"

## 路线图位置
当前完成：**阶段 0**（脚手架 + 数据库）。下一步：**阶段 1**（Supabase Auth 接入 + 登录页 + 路由守卫端到端打通）。

## 命令速查
| 命令 | 作用 |
|---|---|
| `pnpm dev` | 启动开发服务器 |
| `pnpm build && pnpm start` | 生产构建（PWA 仅在生产模式下生效） |
| `pnpm typecheck` | TS 检查 |
| `pnpm lint` | ESLint |
| `pnpm db:push` | 应用 migrations 到本地 / 已 link 的远程 |
| `pnpm db:reset` | 重置本地库（会触发 seed 触发器，但需手动注册用户才会产生 demo tasks） |
| `pnpm db:types` | 重新生成 `types/database.ts` |
