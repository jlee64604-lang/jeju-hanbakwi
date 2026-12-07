"""관리자가 TAMRA 아카이브 항목(tamra_items)을 추가 · 수정할 때의 모양 바꾸기.

DB 를 부르지 않는 순수한 계산만 둡니다(넣고 고치는 일은 routers/admin.py → repo.py).
- 받는 모양(location · 세 언어 글)과 DB 한 줄(lat · lng 칸)이 달라 여기서 바꿉니다.
- 영어 · 중국어를 비워 보내면 한국어를 그대로 씁니다. 빈 글자보다 한국어라도 보이는 편이 낫기 때문입니다.
"""

import uuid

from constants import TAMRA_CATEGORIES
from services import tamra

# 관리자가 추가한 항목의 출처. 화면은 type 이 public-data 가 아니면 "샘플 · 직접 작성"으로 보여 줍니다.
ADMIN_SOURCE = {"type": "sample", "name": "TAMRA 아카이브(관리자 등록)", "url": None, "used": None}


def fill_text(text: dict) -> dict:
    """비어 있는 영어 · 중국어 칸을 한국어로 채웁니다."""
    ko = text["ko"].strip()
    return {"ko": ko, "en": text.get("en", "").strip() or ko, "zh": text.get("zh", "").strip() or ko}


def next_sort_no(rows: list[dict], category: str) -> int:
    """같은 분류의 맨 뒤 순서. 분류 번호 × 100 이 그 분류의 시작입니다(services/tamra.sort_no 와 같은 규칙)."""
    start = TAMRA_CATEGORIES.index(category) * 100
    same = [row["sort_no"] for row in rows if row["category"] == category]
    return max(same, default=start - 1) + 1


def new_row(body: dict, rows: list[dict]) -> dict:
    """추가 요청(ArchiveCreate 를 dict 로) → DB 한 줄. rows 는 지금 있는 모든 항목(숨긴 것 포함)."""
    location = body.get("location") or {}
    return {
        "id": f"{body['category']}-{uuid.uuid4().hex[:6]}",
        "category": body["category"],
        "course": body["course"],
        "name": fill_text(body["name"]),
        "summary": fill_text(body["summary"]),
        "lat": location.get("lat"),
        "lng": location.get("lng"),
        "image": body.get("image"),
        "source": ADMIN_SOURCE,
        "weather": body.get("weather", []),
        "guide": body.get("guide", []),
        "related": [],
        "sort_no": next_sort_no(rows, body["category"]),
        "hidden": False,
    }


def patch_changes(changes: dict, current: dict, rows: list[dict]) -> dict:
    """수정 요청(보낸 칸만) → DB 에 쓸 칸. 분류가 바뀌면 새 분류의 맨 뒤로 옮깁니다. current 는 고치기 전 한 줄."""
    out = {}
    for key, value in changes.items():
        if key == "location":
            out["lat"] = value["lat"] if value else None
            out["lng"] = value["lng"] if value else None
        elif key in ("name", "summary"):
            out[key] = fill_text(value)
        else:
            out[key] = value
    if changes.get("category") not in (None, current["category"]):
        out["sort_no"] = next_sort_no(rows, changes["category"])
    return out


def to_admin(row: dict) -> dict:
    """DB 한 줄 → 관리자 화면 모양(공개 모양 + 숨김 여부)."""
    return {**tamra.from_row(row), "hidden": bool(row.get("hidden"))}
