"""TAMRA JEJU 샘플(신화 · 전통주 · 향토음식 · 장소)의 모양을 바꾸는 일.

  파일(data/tamra_samples.json) → DB 한 줄   : to_row()      (tools/sync_tamra.py 가 넣을 때)
  DB 한 줄 → 주고받는 모양(docs/api.md)       : from_row()    (routers/tamra.py 가 돌려줄 때)

DB 를 부르지 않는 순수한 계산만 둡니다. 그래서 화면 · DB 없이 테스트할 수 있습니다.
"""

import json
from pathlib import Path

from constants import TAMRA_CATEGORIES

SAMPLE_FILE = Path(__file__).parent.parent / "data" / "tamra_samples.json"

# 화면은 이 글을 TAMRA 샘플과 함께 꼭 보여 줍니다.
NOTICE = "학습용 샘플 데이터입니다. 신화 이름만 공공데이터에서 가져왔고, 설명 · 술 · 음식 · 장소는 직접 쓴 예시입니다. 뒤에 이어지는 여행지(관광지 · 음식점)는 관리자가 등록한 정보입니다."


def load_samples() -> list[dict]:
    """샘플 파일의 항목들. 파일은 tools/build_tamra_samples.py(저장소 맨 위 tools 폴더)가 만듭니다."""
    return json.loads(SAMPLE_FILE.read_text(encoding="utf-8"))["items"]


def sort_no(item: dict, index: int) -> int:
    """신화 → 전통주 → 향토음식 → 장소 순, 같은 분류 안에서는 파일 순서. (분류 번호 × 100 + 순서)"""
    return TAMRA_CATEGORIES.index(item["category"]) * 100 + index


def to_row(item: dict, index: int) -> dict:
    """샘플 한 건 → tamra_items 표의 한 줄. 위치는 lat · lng 두 칸으로 펼칩니다."""
    location = item.get("location") or {}
    return {
        "id": item["id"],
        "category": item["category"],
        "course": item["course"],
        "name": item["name"],
        "summary": item["summary"],
        "lat": location.get("lat"),
        "lng": location.get("lng"),
        "image": item.get("image"),
        "source": item["source"],
        "weather": item.get("weather", []),
        "guide": item.get("guide", []),
        "related": item.get("related", []),
        "sort_no": sort_no(item, index),
    }


def from_row(row: dict) -> dict:
    """tamra_items 표의 한 줄 → 주고받는 모양. lat · lng 가 둘 다 있을 때만 location 을 만듭니다."""
    has_location = row.get("lat") is not None and row.get("lng") is not None
    return {
        "id": row["id"],
        "category": row["category"],
        "course": row["course"],
        "name": row["name"],
        "summary": row["summary"],
        "location": {"lat": row["lat"], "lng": row["lng"]} if has_location else None,
        "image": row.get("image"),
        "source": row["source"],
        # 006 SQL 을 실행하기 전의 DB 에도 서버가 죽지 않게, 칸이 없으면 빈 목록으로 둡니다.
        "weather": row.get("weather") or [],
        "guide": row.get("guide") or [],
        "related": row.get("related") or [],
    }
