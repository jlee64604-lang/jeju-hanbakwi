-- 009_admin_ai_edits.sql — 관리자 AI 명령으로 고친 기록(되돌리기용)
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 001 ~ 008 을 먼저 실행한 뒤에 실행합니다.

-- 관리자가 AI 수정안을 승인해 저장(POST /admin/ai/apply)할 때마다 한 줄씩 적습니다.
-- changes 에 칸마다 "바꾸기 전 · 바꾼 뒤" 값을 남겨 두어야, 나중에 묶음 전체를 원래대로 되돌릴 수 있습니다.
create table if not exists public.admin_ai_edits (
  id           bigint generated always as identity primary key,
  admin_id     uuid references auth.users (id) on delete set null,
  admin_email  text not null default '',
  command      text not null default '',          -- 관리자가 쓴 명령(무엇을 하려 했는지 나중에 알아보려고)
  changes      jsonb not null default '[]'::jsonb, -- [{spot_id, title, field, before, after}]
  undone_at    timestamptz,                        -- 되돌렸으면 그 시각. 한 번만 되돌립니다.
  created_at   timestamptz not null default now()
);

create index if not exists admin_ai_edits_created_idx on public.admin_ai_edits (id desc);

-- 화면은 이 표를 직접 읽지 못합니다. 서버(service_role)만 읽고 씁니다.
alter table public.admin_ai_edits enable row level security;
revoke all on public.admin_ai_edits from anon, authenticated;
grant  all on public.admin_ai_edits to service_role;

notify pgrst, 'reload schema';
