"""TAMRA 술길 양조장 목록. 자료는 data/tamra_breweries.json 한 파일에 있습니다.

DB 가 아니라 파일인 까닭: 손으로 출처를 확인한 몇 곳뿐이라, 고칠 때 파일 한 줄을 바꾸는 편이 쉽고 검토하기 좋습니다.
"""

import json
from pathlib import Path

DATA_FILE = Path(__file__).parent.parent / "data" / "tamra_breweries.json"


def load() -> dict:
    """파일 그대로(확인한 날 · 안내 · 양조장 목록)에 개수만 더해 돌려줍니다. 투어(tours) 칸이 없는 곳은 빈 목록으로 맞춥니다."""
    data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    breweries = [{**b, "tours": b.get("tours", [])} for b in data["breweries"]]
    return {**data, "breweries": breweries, "total": len(breweries)}
