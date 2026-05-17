/**
 * Placeholder for Supabase-generated database types.
 *
 * 真正的类型由 CLI 自动生成，覆盖本文件：
 *   pnpm db:types          # 本地：从本地 supabase 实例生成
 *   # 或远程：
 *   supabase gen types typescript \
 *     --project-id <your-project-ref> \
 *     --schema public > types/database.ts
 *
 * 在生成之前，下面这个最小定义可以让 TS 编译通过，
 * 之后会被 CLI 输出的完整类型覆盖。
 */
export type Json = string | number | boolean | null | { [k: string]: Json } | Json[];

export type Database = {
  public: {
    Tables: Record<string, { Row: Record<string, unknown>; Insert: Record<string, unknown>; Update: Record<string, unknown> }>;
    Views: Record<string, never>;
    Functions: Record<string, never>;
    Enums: Record<string, never>;
    CompositeTypes: Record<string, never>;
  };
};
