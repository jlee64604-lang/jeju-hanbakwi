-- 010_tamra_hidden.sql — TAMRA 아카이브 항목 숨김 칸
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 실행합니다. (여러 번 실행해도 안전)
-- 005 · 006 을 먼저 실행한 뒤에 실행합니다.

-- 관리자가 아카이브 항목을 지우지 않고 숨겼다가 복구할 수 있게 합니다(여행지 spots.hidden 과 같은 방식).
-- 숨긴 항목은 공개 주소(/tamra/items)에서 빠집니다.
alter table public.tamra_items add column if not exists hidden boolean not null default false;

notify pgrst, 'reload schema';
