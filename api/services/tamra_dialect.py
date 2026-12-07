"""TAMRA 제주어 사전. 자료는 data/tamra_dialect.json 한 파일입니다.

자료는 DB 표(tamra_dialect, 관리자가 고침)가 우선이고, 표가 없거나 비어 있으면 이 JSON 파일이 처음 자료이자 예비입니다.
파일의 candidates(확인 못 한 후보)와 note(내부 메모)는 화면에 내보내지 않습니다.
"""

import json
from pathlib import Path

DATA_FILE = Path(__file__).parent.parent / "data" / "tamra_dialect.json"
PUBLIC_FIELDS = ("id", "word", "category", "standard", "explain", "en", "also", "sources")


def _public(items: list[dict]) -> list[dict]:
    """확인된(verified) · 출처 있는 · 숨기지 않은 낱말만, 화면에 보여 줄 칸만."""
    return [
        {k: i[k] for k in PUBLIC_FIELDS if k in i}
        for i in items
        if i.get("verified") and i.get("sources") and not i.get("hidden")
    ]


def load(repo=None) -> dict:
    """사전. repo 가 있고 DB 표에 낱말이 있으면 DB, 아니면(표가 없거나 비었으면) JSON 파일을 읽습니다.

    왜 되돌아가나: 11번 SQL 을 실행하기 전에 서버를 먼저 배포해도 사전이 안 깨지게 하려는 것입니다.
    """
    data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    rows = []
    if repo is not None:
        try:
            rows = repo.list_dialect()
        except Exception:   # 표가 아직 없을 때 등 — 파일로 계속 보여 줌
            rows = []
    items = _public(rows if rows else data["items"])
    return {"notice": data["notice"], "checked": data["checked"], "total": len(items), "items": items}


AUX_FILE = Path(__file__).parent.parent / "data" / "tamra_dialect_aux.json"


def load_aux() -> dict:
    """번역기(AI)에게만 주는 보조 자료: 어미 · 말 조각(endings)과 어려운 예문(phrases).

    사전(load)과 달리 화면에는 내보내지 않습니다. 출처에서 확인한(verified) 것만 씁니다.
    """
    data = json.loads(AUX_FILE.read_text(encoding="utf-8"))
    return {
        "endings": [e for e in data["endings"] if e.get("verified") and e.get("meaning")],
        "phrases": [p for p in data["phrases"] if p.get("verified") and p.get("jeju") and p.get("standard")],
    }


TRAVEL_FILE = Path(__file__).parent.parent / "data" / "tamra_dialect_travel.json"
TRAVEL_FIELDS = ("id", "kind", "category", "jeju", "standard", "situation", "en", "zh", "sources")


def load_travel() -> dict:
    """여행 중 쓰기 좋은 제주어. 출처로 확인된(verified) 것만, 화면에 보여 줄 칸만 돌려줍니다."""
    data = json.loads(TRAVEL_FILE.read_text(encoding="utf-8"))
    items = [{k: i[k] for k in TRAVEL_FIELDS} for i in data["items"] if i.get("verified") and i.get("sources")]
    return {"notice": data["notice"], "checked": data["checked"], "total": len(items), "items": items}
