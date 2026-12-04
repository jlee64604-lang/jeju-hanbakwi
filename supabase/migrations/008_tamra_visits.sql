-- 008_tamra_visits.sql — TAMRA 지도의 "다녀온 곳" (계정별)
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 이 표를 쓰는 서버 코드를 올리기 전에 실행합니다.

-- place_id 는 api/data 의 장소 id(문자열)입니다. 장소 목록은 파일이라 외래키 없이 서버가 id 를 확인합니다.
create table if not exists public.tamra_visits (
  user_id    uuid not null references auth.users (id) on delete cascade,
  place_id   text not null,
  visited_at timestamptz not null default now(),
  primary key (user_id, place_id)                     -- 같은 곳은 한 번만 표시
);

-- 다른 사용자 표와 같은 보안: 정책 없이 RLS 만 켜서 서버(service_role)만 접근합니다.
alter table public.tamra_visits enable row level security;
revoke all on public.tamra_visits from anon, authenticated;
grant  all on public.tamra_visits to service_role;

notify pgrst, 'reload schema';
