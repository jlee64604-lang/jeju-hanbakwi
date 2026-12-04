"""TAMRA 제주어 사전. 자료는 data/tamra_dialect.json 한 파일입니다.

DB 가 아니라 파일인 까닭: 출처를 하나씩 열어 확인한 20여 개뿐이라, 고칠 때 파일 한 줄을 바꾸는 편이 쉽고 검토하기 좋습니다.
파일의 candidates(확인 못 한 후보)와 note(내부 메모)는 화면에 내보내지 않습니다.
"""

import json
from pathlib import Path

DATA_FILE = Path(__file__).parent.parent / "data" / "tamra_dialect.json"
PUBLIC_FIELDS = ("id", "word", "category", "standard", "explain", "en", "also", "sources")


def load() -> dict:
    """확인된(verified) 항목만, 화면에 보여 줄 칸만 골라 돌려줍니다."""
    data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    items = [{k: i[k] for k in PUBLIC_FIELDS if k in i} for i in data["items"] if i.get("verified") and i.get("sources")]
    return {"notice": data["notice"], "checked": data["checked"], "total": len(items), "items": items}
