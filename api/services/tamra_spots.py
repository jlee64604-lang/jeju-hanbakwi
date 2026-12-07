"""여행지(spots 표) → TAMRA 아카이브 한 건 모양으로 바꾸고, 샘플 뒤에 붙입니다.

왜 복사하지 않고 볼 때 바꾸나: 데이터를 spots 한 곳에만 두면 관리자 탭에서 고친 내용이
아카이브에도 바로 보입니다. tamra_items 에 옮겨 담으면 두 곳이 점점 달라집니다.

- 편의 시설(숙소 · 병원 …)은 넣지 않습니다. 관광지 · 음식점 · 추천 식당만.
- 여행지에는 신화 코스 · 날씨 칸이 없어, 분류 · 테마 · 실내 여부로 정합니다(규칙은 docs/api.md 표와 같음).
- 여행지는 한국어뿐이라, 번역(spot_translations 표)이 있는 칸만 영어 · 중국어로 채우고 없으면 한국어를 씁니다.
"""

import logging

from constants import CATEGORIES, FOOD_CATEGORIES

log = logging.getLogger(__name__)

SPOT_CATEGORIES = CATEGORIES + FOOD_CATEGORIES     # 아카이브에 넣는 여행지 분류
FOOD = {"음식점", *FOOD_CATEGORIES}                  # → 아카이브 "food"
PREFIX = "spot-"                                     # 아카이브 id = spot-여행지번호

# 코스 고르기: 앞에서부터 먼저 맞는 것. 어디에도 안 맞으면 설문대할망(오름 · 산 · 숲을 빚은 여신).
_JACHEONGBI = {"시장", "체험", "카페"}               # 자청비: 농사 · 먹거리
_YEONGDEUNG = {"바다", "폭포", "드라이브"}           # 영등할망: 바람 · 바다
_WINDY = {"바다", "드라이브"}

TOURAPI_SOURCE = {
    "type": "public-data",
    "name": "한국관광공사 TourAPI 4.0",
    "url": "https://www.data.go.kr/data/15101578/openapi.do",
    "used": "관광지 · 음식점 이름 · 주소 · 소개",
}
SAMPLE_SOURCE = {"type": "sample", "name": "TAMRA 여행지(관리자 등록)", "url": None, "used": None}

SUMMARY_MAX = 90   # 소개 글로 요약을 만들 때 자르는 길이(글자)


def course_of(spot: dict) -> str:
    themes = set(spot.get("theme_tags") or [])
    if spot.get("category") in FOOD or themes & _JACHEONGBI:
        return "jacheongbi"
    if themes & _YEONGDEUNG:
        return "yeongdeung"
    return "seolmundae"


def weather_of(spot: dict) -> list[str]:
    """실내면 비 오는 날, 바다 · 드라이브면 바람 부는 날, 실외면 맑은 날. 여럿일 수 있습니다."""
    themes = set(spot.get("theme_tags") or [])
    out = []
    if spot.get("indoor"):
        out.append("rain")
    if themes & _WINDY:
        out.append("wind")
    if not spot.get("indoor"):
        out.append("clear")
    return out


def summary_of(spot: dict) -> str:
    text = (spot.get("one_liner") or "").strip()
    if text:
        return text
    text = " ".join((spot.get("overview") or "").split())
    return text if len(text) <= SUMMARY_MAX else text[:SUMMARY_MAX].rstrip() + "…"


def image_of(spot: dict) -> dict | None:
    """사진 출처 한 줄("저작자 · 라이선스 · …")을 나눠 아카이브 사진 칸으로. 사진이 없으면 None."""
    url = spot.get("image_url")
    if not url:
        return None
    parts = [p.strip() for p in (spot.get("image_credit") or "").split("·") if p.strip()]
    return {
        "url": url,
        "shows": spot["title"],
        "author": parts[0] if parts else "출처 미상",
        "license": parts[1] if len(parts) > 1 else "출처 표시",
        "source_url": spot.get("image_source_url") or url,
    }


def load_translations(repo) -> dict:
    """{여행지 번호: {"en": {title, one_liner}, "zh": {...}}}. 표를 못 읽으면(011 을 아직 안 돌림 등) 빈 값 — 한국어로 보여 주면 되니까요."""
    try:
        rows = repo.list_spot_translations()
    except Exception:  # noqa: BLE001 — 번역이 없다고 아카이브 전체가 죽으면 안 됩니다
        log.warning("여행지 번역 표를 읽지 못해 한국어로 보여 줍니다(011_spot_translations.sql 적용 여부 확인).", exc_info=True)
        return {}
    out: dict = {}
    for row in rows:
        out.setdefault(row["spot_id"], {})[row["lang"]] = {"title": row.get("title") or "", "one_liner": row.get("one_liner") or ""}
    return out


def from_spot(spot: dict, translations: dict | None = None) -> dict:
    """여행지 한 줄 → 아카이브 한 건(TamraItem 모양). translations 는 이 여행지 하나의 {"en": {...}, "zh": {...}}."""
    title = spot["title"]
    summary = summary_of(spot)
    tr = translations or {}
    name = {"ko": title, **{lang: (tr.get(lang, {}).get("title") or title) for lang in ("en", "zh")}}
    short = {"ko": summary, **{lang: (tr.get(lang, {}).get("one_liner") or summary) for lang in ("en", "zh")}}
    has_location = spot.get("lat") is not None and spot.get("lng") is not None
    return {
        "id": f"{PREFIX}{spot['id']}",
        "category": "food" if spot.get("category") in FOOD else "place",
        "course": course_of(spot),
        "name": name,
        "summary": short,
        "location": {"lat": spot["lat"], "lng": spot["lng"]} if has_location else None,
        "image": image_of(spot),
        "source": TOURAPI_SOURCE if spot.get("source") == "tourapi" else SAMPLE_SOURCE,
        "weather": weather_of(spot),
        "guide": [],
        "related": [],
    }


def spot_id(item_id: str) -> int | None:
    """아카이브 id 가 "spot-번호" 면 그 번호, 아니면 None."""
    if not item_id.startswith(PREFIX):
        return None
    rest = item_id[len(PREFIX):]
    return int(rest) if rest.isdigit() else None


def _key(name: str) -> str:
    """이름 비교용: 띄어쓰기를 빼고 봅니다("제주 돌문화공원" = "제주돌문화공원")."""
    return "".join(name.split())


def archive_items(samples: list[dict], spots: list[dict], category=None, course=None, weather=None,
                  sample_names: list[str] = (), translations: dict | None = None) -> list[dict]:
    """샘플(이미 거른 것) 뒤에 같은 조건으로 거른 여행지를 붙입니다.

    편의 시설은 빼고, 샘플에 이미 있는 이름(sample_names — 거르기 전 샘플 전체의 한국어 이름)과
    같은 여행지도 뺍니다. 성산일출봉 · 우도처럼 두 곳에 다 있으면 카드가 두 번 나오니까요(신화 이야기가 담긴 샘플을 남김).
    """
    known = {_key(n) for n in sample_names}
    translations = translations or {}
    items = [from_spot(s, translations.get(s["id"])) for s in spots if s.get("category") in SPOT_CATEGORIES and _key(s["title"]) not in known]
    items = [
        i for i in items
        if (not category or i["category"] == category)
        and (not course or i["course"] == course)
        and (not weather or weather in i["weather"])
    ]
    return samples + items
