"""DB(Supabase)에 묻고 답을 받아 오는 곳. (저장소 패턴)

서버의 다른 파일은 DB 를 직접 만지지 않고 여기 있는 함수만 부릅니다.
=> DB 가 바뀌어도 이 파일만 고치면 되고, 테스트에서는 가짜(tests/fakes.py)로 바꿔 끼울 수 있습니다.

다른 파일이 기대하는 함수는 아래가 전부입니다. 가짜 DB 도 이 이름과 모양만 맞추면 됩니다.
  list_spots(q, theme, area, category, indoor, after_id, size, include_hidden, hidden) → (목록, 전체 개수 또는 None)
  get_spot(spot_id, include_hidden) → 한 곳 또는 None
  list_by_categories(categories) / list_by_titles(titles) → 목록
  add_spot(row) / update_spot(spot_id, changes) → 한 줄 (없으면 None)
  upsert_spots(rows) → 넣은 개수
  list_favorites(user_id, before_id, size) → [(찜 번호, 관광지)] / has_favorite / add_favorite / remove_favorite
  list_visits(user_id) → [장소 id] / add_visit / remove_visit  (TAMRA 지도의 다녀온 곳)
  list_trips(user_id, before_id, size) / add_trip(user_id, title, itinerary) / delete_trip(user_id, trip_id) → 지웠으면 True
  is_suspended(user_id) / list_users(q, before_no, size) / set_suspended(user_id, suspended)
  list_brewery_course() → [{brewery_id, course}] / set_brewery_course(brewery_id, course) → 저장한 줄 / delete_brewery_course(brewery_id) → 지웠으면 True  (관리자가 덮어쓴 하루 코스 숫자 칸)
  list_tamra_items(category, course, weather, include_hidden, hidden) / get_tamra_item(item_id, include_hidden) / upsert_tamra_items(rows)
  add_tamra_item(row) / update_tamra_item(item_id, changes) → 한 줄 (없으면 None)   (TAMRA JEJU 아카이브)
  list_dialect(include_hidden, hidden) / get_dialect(word_id, include_hidden) / add_dialect(row) / update_dialect(word_id, changes)   (TAMRA 제주어 사전)
  list_spot_translations() → [{spot_id, lang, title, one_liner}] / upsert_spot_translations(rows)   (여행지 영어 · 번체 번역)
  add_ai_edit(row) / list_ai_edits(size) / get_ai_edit(edit_id) / mark_ai_edit_undone(edit_id, at)   (관리자 AI 수정 기록)

목록은 모두 커서 방식입니다: "마지막으로 받은 줄의 번호"를 주면 그다음 묶음을 돌려줍니다.
"""

import re
from functools import lru_cache

from supabase import Client, create_client

from config import settings
from constants import SIDE_CATEGORIES


@lru_cache
def get_client() -> Client:
    """Supabase 연결은 한 번만 만들어 계속 씁니다."""
    if not settings.supabase_url or not settings.supabase_service_role_key:
        raise RuntimeError("api/.env 에 SUPABASE_URL 과 SUPABASE_SERVICE_ROLE_KEY 를 넣어 주세요.")
    return create_client(settings.supabase_url, settings.supabase_service_role_key)


def clean_email_word(q: str) -> str:
    """이메일 검색어에는 @ . _ - 까지만 더 허용합니다."""
    return re.sub(r"[^0-9A-Za-z@._\-]", "", q).strip()[:50]


def clean_search_word(q: str) -> str:
    """검색어에서 필터 문법에 쓰이는 기호를 지웁니다. (검색어로 필터를 조작하지 못하게)"""
    return re.sub(r"[^0-9A-Za-z가-힣ㄱ-ㅎ·\- ]", "", q).strip()[:30]


class SupabaseRepo:
    def __init__(self, client: Client):
        self.db = client

    # ---------- 관광지 ----------
    def list_spots(self, q=None, theme=None, area=None, category=None, indoor=None,
                   after_id=None, size=20, include_hidden=False, hidden=None):
        """조건에 맞는 관광지를 번호(id) 작은 순으로 돌려줍니다. → (목록, 전체 개수)

        after_id 는 커서입니다. 주면 "그 번호 다음부터" size 개를 가져옵니다.
        쪽 번호(3쪽 = 앞의 40개를 건너뛰기)와 달리, 뒤로 갈수록 느려지지 않고
        중간에 줄이 더해지거나 빠져도 같은 줄을 두 번 주거나 건너뛰지 않습니다.
        전체 개수는 첫 묶음(after_id 없음)에서만 셉니다. 이어지는 묶음에서는 None 입니다.
        """
        first = after_id is None
        query = self.db.table("spots").select("*", count="exact" if first else None)
        word = clean_search_word(q) if q else ""
        if word:
            # 이름 또는 한 줄 소개에 검색어가 들어 있는 것 (* 는 "아무 글자")
            query = query.or_(f"title.ilike.*{word}*,one_liner.ilike.*{word}*")
        if theme:
            query = query.contains("theme_tags", [theme])
        if area:
            query = query.eq("area", area)
        if category:
            query = query.eq("category", category)
        elif not include_hidden:
            # 분류를 고르지 않았으면 편의 시설(숙소 · 병원 …)과 추천 식당은 뺍니다. 홈 추천과 AI 일정에 약국이 섞이면 안 되니까요.
            query = query.not_.in_("category", SIDE_CATEGORIES)
        if indoor is not None:
            query = query.eq("indoor", indoor)
        if not include_hidden:
            query = query.eq("hidden", False)   # 관리자 화면이 아니면 숨긴 곳은 빼고
        elif hidden is not None:
            query = query.eq("hidden", hidden)
        if not first:
            query = query.gt("id", after_id)
        result = query.order("id").limit(size).execute()
        return result.data, (result.count or 0) if first else None

    def list_by_categories(self, categories: list[str], limit: int = 500) -> list[dict]:
        """주어진 분류에 드는 곳을 모두 돌려줍니다(숨긴 곳 제외). 근처 추천 식당의 후보를 받을 때 씁니다."""
        result = (self.db.table("spots").select("*").in_("category", categories)
                  .eq("hidden", False).order("id").limit(limit).execute())
        return result.data

    def list_by_titles(self, titles: list[str]) -> list[dict]:
        """이름이 정확히 같은 곳들(숨긴 곳 제외). 기업 주제의 외국인용 소개가 고른 곳의 사진 · 번호를 찾을 때 씁니다."""
        if not titles:
            return []
        result = self.db.table("spots").select("*").in_("title", titles).eq("hidden", False).order("id").execute()
        return result.data

    def get_spot(self, spot_id: int, include_hidden=False):
        query = self.db.table("spots").select("*").eq("id", spot_id)
        if not include_hidden:
            query = query.eq("hidden", False)
        result = query.limit(1).execute()
        return result.data[0] if result.data else None

    def add_spot(self, row: dict):
        return self.db.table("spots").insert(row).execute().data[0]

    def update_spot(self, spot_id: int, changes: dict):
        """고친 뒤의 한 줄을 돌려줍니다. 없는 번호면 None."""
        result = self.db.table("spots").update(changes).eq("id", spot_id).execute()
        return result.data[0] if result.data else None

    def upsert_spots(self, rows: list[dict]) -> int:
        """같은 원본(source, source_id)이 이미 있으면 고치고, 없으면 새로 넣습니다."""
        if not rows:
            return 0
        result = self.db.table("spots").upsert(rows, on_conflict="source,source_id").execute()
        return len(result.data)

    # ---------- 찜 ----------
    def list_favorites(self, user_id: str, before_id=None, size=20):
        """최근에 찜한 순. → [(찜 번호, 관광지), ...]  before_id 는 커서(그 번호보다 먼저 찜한 것부터)."""
        # favorites 와 연결된 spots 를 한 번에 가져옵니다. 숨긴 곳은 뺍니다(!inner = 짝이 있는 것만).
        query = (
            self.db.table("favorites")
            .select("id, spots!inner(*)")
            .eq("user_id", user_id)
            .eq("spots.hidden", False)
        )
        if before_id is not None:
            query = query.lt("id", before_id)
        result = query.order("id", desc=True).limit(size).execute()
        return [(row["id"], row["spots"]) for row in result.data if row.get("spots")]

    def has_favorite(self, user_id: str, spot_id: int) -> bool:
        """이 한 곳을 찜했는가. 목록이 나뉘어 오므로 화면이 목록을 다 받아 찾지 않게 따로 묻습니다."""
        result = (
            self.db.table("favorites").select("spot_id").eq("user_id", user_id).eq("spot_id", spot_id).limit(1).execute()
        )
        return bool(result.data)

    def add_favorite(self, user_id: str, spot_id: int) -> None:
        self.db.table("favorites").upsert(
            {"user_id": user_id, "spot_id": spot_id}, on_conflict="user_id,spot_id"
        ).execute()

    def remove_favorite(self, user_id: str, spot_id: int) -> None:
        self.db.table("favorites").delete().eq("user_id", user_id).eq("spot_id", spot_id).execute()

    # ---------- TAMRA 다녀온 곳 ----------
    def list_visits(self, user_id: str) -> list[str]:
        result = self.db.table("tamra_visits").select("place_id").eq("user_id", user_id).order("visited_at").execute()
        return [row["place_id"] for row in result.data]

    def add_visit(self, user_id: str, place_id: str) -> None:
        self.db.table("tamra_visits").upsert({"user_id": user_id, "place_id": place_id}, on_conflict="user_id,place_id").execute()

    def remove_visit(self, user_id: str, place_id: str) -> None:
        self.db.table("tamra_visits").delete().eq("user_id", user_id).eq("place_id", place_id).execute()

    # ---------- 저장한 일정 ----------
    # 모든 질의에 user_id 조건을 붙입니다. 서버는 비밀 키로 접속해 RLS 를 건너뛰므로,
    # "내 것만" 보이게 하는 책임은 이 조건에 있습니다.
    def list_trips(self, user_id: str, before_id=None, size=20):
        """최근에 저장한 순. before_id 는 커서(그 번호보다 먼저 저장한 것부터)."""
        query = self.db.table("trips").select("id, title, itinerary, created_at").eq("user_id", user_id)
        if before_id is not None:
            query = query.lt("id", before_id)
        return query.order("id", desc=True).limit(size).execute().data

    def add_trip(self, user_id: str, title: str, itinerary: list[dict]):
        result = (
            self.db.table("trips")
            .insert({"user_id": user_id, "title": title, "itinerary": itinerary})
            .execute()
        )
        row = result.data[0]
        return {k: row[k] for k in ("id", "title", "itinerary", "created_at")}

    def delete_trip(self, user_id: str, trip_id: int) -> bool:
        """지웠으면 True. 내 일정이 아니거나 없으면 False."""
        result = self.db.table("trips").delete().eq("user_id", user_id).eq("id", trip_id).execute()
        return bool(result.data)

    # ---------- 사용자 (이용 정지 · 관리자 화면) ----------
    def is_suspended(self, user_id: str) -> bool:
        result = self.db.table("profiles").select("suspended").eq("id", user_id).limit(1).execute()
        return bool(result.data and result.data[0]["suspended"])

    def list_users(self, q=None, before_no=None, size=20):
        """최근에 가입한 순. 찜 수 · 일정 수는 admin_users 보기(view)가 한 번에 세어 줍니다."""
        query = self.db.table("admin_users").select("*")
        word = clean_email_word(q) if q else ""
        if word:
            query = query.ilike("email", f"*{word}*")
        if before_no is not None:
            query = query.lt("no", before_no)
        return query.order("no", desc=True).limit(size).execute().data

    def set_suspended(self, user_id: str, suspended: bool):
        """고친 뒤의 한 줄을 돌려줍니다. 없는 사용자면 None."""
        changed = self.db.table("profiles").update({"suspended": suspended}).eq("id", user_id).execute()
        if not changed.data:
            return None
        result = self.db.table("admin_users").select("*").eq("id", user_id).limit(1).execute()
        return result.data[0] if result.data else None

    # ---------- AI 사용량 ----------
    def add_ai_usage(self, row: dict) -> None:
        """일정 짜기 한 번을 한 줄로 적습니다. (요청 글 · 일정 내용 · 키는 적지 않습니다)"""
        self.db.table("ai_usage").insert(row).execute()

    def list_ai_usage(self, since: str, user_id: str | None = None, limit: int = 1000) -> list[dict]:
        """since(시각 글자) 뒤의 기록을 최근 것부터. user_id 를 주면 그 사람 것만."""
        query = (
            self.db.table("ai_usage")
            .select("user_id,mode,key_source,tokens_in,tokens_out,tokens_total,created_at")
            .gte("created_at", since)
        )
        if user_id:
            query = query.eq("user_id", user_id)
        return query.order("id", desc=True).limit(limit).execute().data

    # ---------- AI 기능 무료 횟수 · 1분 제한 (007_ai_quota.sql) ----------
    def get_ai_quota(self, user_id: str, day: str) -> int:
        """그 사람이 그날 쓴 무료 이용 수. 기록이 없으면 0."""
        rows = self.db.table("ai_quota_daily").select("used").eq("user_id", user_id).eq("day", day).limit(1).execute().data
        return rows[0]["used"] if rows else 0

    def add_ai_quota(self, user_id: str, day: str) -> int:
        """성공한 무료 이용 1회를 더하고, 더한 뒤의 값을 돌려줍니다(동시에 와도 DB 함수가 안전하게 셈)."""
        return int(self.db.rpc("ai_quota_add", {"p_user": user_id, "p_day": day}).execute().data)

    def rate_hit(self, bucket: str, now_iso: str, window_start_iso: str, forget_before_iso: str) -> int:
        """1분 제한: 이번 호출을 적고, window_start 이후 그 bucket 의 호출 수(이번 포함)를 돌려줍니다.
        forget_before 보다 오래된 기록은 지웁니다(개인정보를 오래 두지 않게)."""
        self.db.table("ai_rate_events").delete().lt("at", forget_before_iso).execute()
        self.db.table("ai_rate_events").insert({"bucket": bucket, "at": now_iso}).execute()
        result = (
            self.db.table("ai_rate_events").select("id", count="exact")
            .eq("bucket", bucket).gte("at", window_start_iso).execute()
        )
        return result.count or 0

    def profile_emails(self, user_ids: list[str]) -> dict[str, str]:
        """사용자 번호 → 이메일. (사용량 표에 이름을 붙이는 데 씁니다)"""
        if not user_ids:
            return {}
        rows = self.db.table("profiles").select("id,email").in_("id", user_ids).execute().data
        return {row["id"]: row["email"] for row in rows}


    # ---------- 여행지 번역 (012_spot_translations.sql) ----------
    def list_spot_translations(self) -> list[dict]:
        """모든 여행지의 번역(영어 · 번체). 수백 줄 안팎이라 나눠 받지 않습니다."""
        return self.db.table("spot_translations").select("*").limit(5000).execute().data

    def upsert_spot_translations(self, rows: list[dict]) -> int:
        """(spot_id, lang) 이 같으면 덮어씁니다. 넣은 줄 수."""
        if not rows:
            return 0
        return len(self.db.table("spot_translations").upsert(rows, on_conflict="spot_id,lang").execute().data)

    # ---------- 관리자 AI 수정 기록 (009_admin_ai_edits.sql) ----------
    def add_ai_edit(self, row: dict) -> dict:
        return self.db.table("admin_ai_edits").insert(row).execute().data[0]

    def list_ai_edits(self, size: int = 20) -> list[dict]:
        return self.db.table("admin_ai_edits").select("*").order("id", desc=True).limit(size).execute().data

    def get_ai_edit(self, edit_id: int):
        rows = self.db.table("admin_ai_edits").select("*").eq("id", edit_id).limit(1).execute().data
        return rows[0] if rows else None

    def mark_ai_edit_undone(self, edit_id: int, at: str) -> None:
        self.db.table("admin_ai_edits").update({"undone_at": at}).eq("id", edit_id).execute()

    # ---------- TAMRA JEJU 샘플 ----------
    def list_tamra_items(self, category=None, course=None, weather=None, include_hidden=False, hidden=None) -> list[dict]:
        """화면에 보일 순서(sort_no)대로 돌려줍니다. 수십 건뿐이라 나눠 받지 않습니다.
        숨긴 항목은 빼고 돌려줍니다. 관리자 화면만 include_hidden=True (hidden 을 주면 그 상태만)."""
        query = self.db.table("tamra_items").select("*")
        if not include_hidden:
            query = query.eq("hidden", False)
        elif hidden is not None:
            query = query.eq("hidden", hidden)
        if category:
            query = query.eq("category", category)
        if course:
            query = query.eq("course", course)
        if weather:
            query = query.contains("weather", [weather])  # weather 목록에 이 값이 들어 있는 것
        return query.order("sort_no").execute().data

    def get_tamra_item(self, item_id: str, include_hidden=False):
        query = self.db.table("tamra_items").select("*").eq("id", item_id)
        if not include_hidden:
            query = query.eq("hidden", False)
        rows = query.limit(1).execute().data
        return rows[0] if rows else None

    def add_tamra_item(self, row: dict) -> dict:
        return self.db.table("tamra_items").insert(row).execute().data[0]

    def update_tamra_item(self, item_id: str, changes: dict):
        """고친 뒤의 한 줄. 없는 id 면 None."""
        result = self.db.table("tamra_items").update(changes).eq("id", item_id).execute()
        return result.data[0] if result.data else None

    def upsert_tamra_items(self, rows: list[dict]) -> int:
        """같은 id 가 있으면 고치고, 없으면 새로 넣습니다."""
        if not rows:
            return 0
        return len(self.db.table("tamra_items").upsert(rows, on_conflict="id").execute().data)

    # ---------- TAMRA 제주어 사전 ----------
    def list_dialect(self, include_hidden=False, hidden=None) -> list[dict]:
        """화면에 보일 순서(sort_no)대로. 숨긴 낱말은 빼고 돌려줍니다. 관리자만 include_hidden=True (hidden 을 주면 그 상태만)."""
        query = self.db.table("tamra_dialect").select("*")
        if not include_hidden:
            query = query.eq("hidden", False)
        elif hidden is not None:
            query = query.eq("hidden", hidden)
        return query.order("sort_no").execute().data

    def get_dialect(self, word_id: str, include_hidden=False):
        query = self.db.table("tamra_dialect").select("*").eq("id", word_id)
        if not include_hidden:
            query = query.eq("hidden", False)
        rows = query.limit(1).execute().data
        return rows[0] if rows else None

    def add_dialect(self, row: dict) -> dict:
        return self.db.table("tamra_dialect").insert(row).execute().data[0]

    def update_dialect(self, word_id: str, changes: dict):
        """고친 뒤의 한 줄. 없는 id 면 None."""
        result = self.db.table("tamra_dialect").update(changes).eq("id", word_id).execute()
        return result.data[0] if result.data else None

    # ---------- 양조장 하루 코스 숫자 칸(관리자가 덮어쓴 값) ----------
    def list_brewery_course(self) -> list[dict]:
        return self.db.table("tamra_brewery_course").select("brewery_id,course").execute().data

    def set_brewery_course(self, brewery_id: str, course: dict) -> dict:
        """양조장 하나의 덮어쓴 값을 통째로 바꿔 저장(없으면 새로)."""
        row = {"brewery_id": brewery_id, "course": course, "updated_at": "now()"}
        return self.db.table("tamra_brewery_course").upsert(row, on_conflict="brewery_id").execute().data[0]

    def delete_brewery_course(self, brewery_id: str) -> bool:
        """덮어쓴 값을 지워 JSON 원본 값으로 되돌림. 지운 줄이 있었으면 True."""
        return bool(self.db.table("tamra_brewery_course").delete().eq("brewery_id", brewery_id).execute().data)


def get_repo() -> SupabaseRepo:
    return SupabaseRepo(get_client())
