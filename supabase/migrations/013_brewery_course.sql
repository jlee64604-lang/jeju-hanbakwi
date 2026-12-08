-- 013_brewery_course.sql — 양조장 하루 코스 숫자 칸을 관리자가 화면에서 덮어쓰는 표
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 012 까지 먼저 실행한 뒤에 실행합니다.
--
-- 왜 DB 인가: 양조장 자료는 저장소의 JSON 파일(api/data/tamra_breweries.json)이라 운영 서버가 고쳐 쓸 수 없습니다.
-- 이 표에는 양조장별로 "덮어쓴 코스 숫자 칸"(운영 요일 · 시간, 투어 요일 · 시각, 근처 장소의 거리 · 시간 · 휴무)만 저장하고,
-- 서버가 읽을 때 JSON 위에 얹습니다. 소개 · 투어 설명 · 출처 같은 글은 계속 파일에서 옵니다.
-- 이 표가 비어 있거나 아직 없으면 서버는 JSON 값을 그대로 씁니다(SQL 을 실행하기 전에 서버를 먼저 배포해도 안전).

create table if not exists public.tamra_brewery_course (
  brewery_id  text primary key,                    -- 예: magpie (JSON 의 양조장 id)
  course      jsonb not null,                      -- {"open_days","open","tours":{투어id:{...}},"nearby":{장소이름:{...}}}
  updated_at  timestamptz not null default now()
);

-- 화면은 이 표를 직접 읽지 않고 서버를 부릅니다. 서버(service_role)만 읽고 씁니다.
alter table public.tamra_brewery_course enable row level security;
revoke all on public.tamra_brewery_course from anon, authenticated;
grant  all on public.tamra_brewery_course to service_role;

notify pgrst, 'reload schema';
