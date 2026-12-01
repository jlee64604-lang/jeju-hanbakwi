-- 006_tamra_tags.sql — TAMRA 항목에 날씨 · 음주 여행 안내 · 함께 보기 칸 추가
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 005 를 먼저 실행한 뒤에, 그리고 이 칸을 쓰는 서버 코드를 올리기 전에 실행합니다.
-- 로컬 Docker DB 가 이미 만들어져 있으면 이 파일을 직접 한 번 실행합니다:
--   docker compose -f dev/docker-compose.yml exec -T db psql -U postgres < supabase/migrations/006_tamra_tags.sql

-- 왜 text[] 인가: 한 항목이 여러 날씨 · 여러 안내를 가질 수 있고, "이 날씨를 가진 것"을 바로 거를 수 있어서입니다.
alter table public.tamra_items add column if not exists weather text[] not null default '{}';  -- rain · wind · clear
alter table public.tamra_items add column if not exists guide   text[] not null default '{}';  -- transit · delivery · corkage
alter table public.tamra_items add column if not exists related text[] not null default '{}';  -- 함께 보기 항목 id

-- PostgREST(Supabase 의 API)가 새 칸을 바로 알아보게 합니다.
notify pgrst, 'reload schema';
