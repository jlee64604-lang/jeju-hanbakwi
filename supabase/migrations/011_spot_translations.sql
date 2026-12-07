-- 011_spot_translations.sql — 여행지 이름 · 한 줄 요약의 영어 · 중국어(번체) 번역
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 001 을 먼저 실행한 뒤에 실행합니다.

-- 여행지(spots)는 한국어뿐이라, 번역은 spots 를 건드리지 않고 이 표에 따로 둡니다.
-- 관리자가 고친 값과 섞이지 않고, 번역을 지우면 한국어로 되돌아갑니다.
-- lang: en = 영어, zh = 중국어(번체). 한 여행지에 언어마다 한 줄입니다.
create table if not exists public.spot_translations (
  spot_id     bigint not null references public.spots (id) on delete cascade,
  lang        text   not null check (lang in ('en', 'zh')),
  title       text   not null default '',   -- 번역한 이름(비면 한국어를 보여 줌)
  one_liner   text   not null default '',   -- 번역한 한 줄 요약(비면 한국어를 보여 줌)
  updated_at  timestamptz not null default now(),
  primary key (spot_id, lang)
);

-- 화면은 이 표를 직접 읽지 못합니다. 서버(service_role)만 읽고 씁니다.
alter table public.spot_translations enable row level security;
revoke all on public.spot_translations from anon, authenticated;
grant  all on public.spot_translations to service_role;

notify pgrst, 'reload schema';
