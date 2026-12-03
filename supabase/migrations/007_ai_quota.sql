-- 007_ai_quota.sql — AI 기능(AI 신탁 · 메뉴판 읽기) 무료 이용 횟수와 1분 제한 기록
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 006 을 먼저 실행한 뒤에, 그리고 이 표를 쓰는 서버 코드를 올리기 전에 실행합니다.
-- 로컬 Docker DB 가 이미 만들어져 있으면 이 파일을 직접 한 번 실행합니다:
--   docker compose -f dev/docker-compose.yml exec -T db psql -U postgres < supabase/migrations/007_ai_quota.sql

-- 1) 하루 무료 이용 횟수 — 개인정보는 사용자 id 와 횟수만 둡니다(질문 글 · 사진 · 키는 적지 않음).
create table if not exists public.ai_quota_daily (
  user_id  uuid not null references auth.users (id) on delete cascade,
  day      date not null,                 -- 한국 날짜(서버가 정함)
  used     int  not null default 0,       -- 그날 성공한 무료 이용 수
  primary key (user_id, day)
);

-- 성공했을 때 1 을 더하고 더한 뒤의 값을 돌려줍니다. 두 요청이 동시에 와도 한 줄에서 안전하게 셉니다.
create or replace function public.ai_quota_add(p_user uuid, p_day date)
returns int
language sql
as $$
  insert into public.ai_quota_daily (user_id, day, used) values (p_user, p_day, 1)
  on conflict (user_id, day) do update set used = public.ai_quota_daily.used + 1
  returning used;
$$;

-- 2) 1분 제한 기록 — bucket 은 "user:<사용자 id>" 또는 "ip:<IP 를 되돌릴 수 없게 바꾼 값>". 10분이 지나면 서버가 지웁니다.
create table if not exists public.ai_rate_events (
  id      bigint generated always as identity primary key,
  bucket  text not null,
  at      timestamptz not null default now()
);
create index if not exists ai_rate_events_bucket_at_idx on public.ai_rate_events (bucket, at desc);
create index if not exists ai_rate_events_at_idx on public.ai_rate_events (at);

-- 화면은 이 표들을 직접 읽거나 쓰지 못합니다. 서버(service_role)만.
alter table public.ai_quota_daily enable row level security;
alter table public.ai_rate_events enable row level security;
revoke all on public.ai_quota_daily, public.ai_rate_events from anon, authenticated;
grant  all on public.ai_quota_daily, public.ai_rate_events to service_role;
revoke execute on function public.ai_quota_add(uuid, date) from public, anon, authenticated;
grant  execute on function public.ai_quota_add(uuid, date) to service_role;

notify pgrst, 'reload schema';
