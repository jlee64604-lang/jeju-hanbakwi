"""관리자가 제주어 사전 낱말(tamra_dialect)을 추가 · 보여 줄 때의 모양 바꾸기.

DB 를 부르지 않는 순수한 계산만 둡니다(넣고 고치는 일은 routers/admin.py → repo.py).
"""

import uuid

ADMIN_FIELDS = ("id", "word", "category", "standard", "explain", "en", "also", "sources", "verified", "hidden", "note")


def next_sort_no(rows: list[dict]) -> int:
    """맨 뒤 순서."""
    return max((r["sort_no"] for r in rows), default=0) + 1


def new_row(body: dict, rows: list[dict]) -> dict:
    """추가 요청(DialectCreate 를 dict 로) → DB 한 줄. rows 는 지금 있는 모든 낱말(숨긴 것 포함)."""
    return {
        "id": f"d-{uuid.uuid4().hex[:6]}",
        "word": body["word"],
        "category": body["category"],
        "standard": body["standard"],
        "explain": body["explain"],
        "en": body.get("en", ""),
        "also": body.get("also", []),
        "sources": body["sources"],
        "verified": body.get("verified", False),
        "note": body.get("note", ""),
        "hidden": False,
        "sort_no": next_sort_no(rows),
    }


def to_admin(row: dict) -> dict:
    """DB 한 줄 → 관리자 화면 모양(순서 · 수정 시각 같은 속 칸은 뺌)."""
    return {k: row[k] for k in ADMIN_FIELDS if k in row}
