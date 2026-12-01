-- 005_tamra.sql — TAMRA JEJU 샘플(신화 · 전통주 · 향토음식 · 장소)
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 001 ~ 004 를 먼저 실행한 뒤에 실행합니다.
-- 로컬 Docker DB 가 이미 만들어져 있으면(처음 켤 때만 자동 실행됨) 이 파일을 직접 한 번 실행합니다:
--   docker compose -f dev/docker-compose.yml exec -T db psql -U postgres < supabase/migrations/005_tamra.sql

-- 이름 · 요약은 세 언어(ko · en · zh)를 한 칸(jsonb)에 담습니다. 화면이 고른 언어만 꺼내 씁니다.
create table if not exists public.tamra_items (
  id          text primary key,                                                        -- 예: myth-seolmundae
  category    text not null check (category in ('myth', 'spirit', 'food', 'place')),
  course      text not null check (course in ('seolmundae', 'yeongdeung', 'jacheongbi')),
  name        jsonb not null,                                                          -- {"ko","en","zh"}
  summary     jsonb not null,                                                          -- {"ko","en","zh"}
  lat         double precision,                                                        -- 장소만, 대략 값
  lng         double precision,
  image       jsonb,                                                                   -- {"url","shows","license","author","source_url"}
  source      jsonb not null,                                                          -- {"type": "public-data" | "sample", ...}
  sort_no     int  not null default 0,                                                 -- 화면에 보일 순서
  updated_at  timestamptz not null default now()
);

create index if not exists tamra_items_sort_idx on public.tamra_items (sort_no);

-- 화면은 이 표를 직접 읽지 않고 서버(/tamra/items)를 부릅니다. 서버(service_role)만 읽고 씁니다.
alter table public.tamra_items enable row level security;
revoke all on public.tamra_items from anon, authenticated;
grant  all on public.tamra_items to service_role;

-- PostgREST(Supabase 의 API)가 새 표를 바로 알아보게 합니다.
notify pgrst, 'reload schema';
