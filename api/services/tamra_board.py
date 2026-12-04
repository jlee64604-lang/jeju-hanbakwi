"""TAMRA 술길 보드의 장소 데이터(data/tamra_board.json)를 읽는 일.

파일은 tools/build_tamra_board.py 가 만듭니다.
보드는 술 장소(양조장 · 와이너리 · 브루어리 · 술 박물관)가 중심이고,
그 근처의 식당(페어링) · 신화·역사 장소 · 감귤밭이 곁들여집니다.

술 장소 가운데 양조장 자료(data/tamra_breweries.json)에 있는 곳은 보드 파일에 id 와 좌표만 있고(ref),
이름 · 주소 · 투어 같은 정보는 읽을 때 양조장 자료에서 채웁니다. 같은 곳을 두 파일에 따로 적지 않기 위해서입니다.
DB 를 부르지 않는 순수한 계산만 둡니다. 그래서 화면 · DB 없이 테스트할 수 있습니다.
"""

import json
from pathlib import Path

from services import tamra_breweries

BOARD_FILE = Path(__file__).parent.parent / "data" / "tamra_board.json"

REGIONS = ("west", "east", "south")  # 보드의 색 묶음 = 하루 코스 지역 (서 · 동 · 남)
KINDS = ("brewery", "museum", "food", "myth", "history", "citrus")
DRINK_KINDS = ("brewery", "museum")  # 술이 중심인 칸 — 페어링 식당은 이 칸과 짝을 짓습니다


def fill_ref(item: dict, breweries: dict[str, dict]) -> dict:
    """ref 칸이면 양조장 자료의 정보를 붙입니다. 양조장의 술 종류(kind)는 drink 로 옮깁니다(보드 칸 종류와 헷갈리지 않게)."""
    if item.get("ref") != "breweries":
        return item
    brewery = dict(breweries[item["id"]])
    drink = brewery.pop("kind")
    brewery.pop("course", None)  # 신화 코스 배치는 아카이브용이라 보드에서는 쓰지 않음
    return {**brewery, **item, "drink": drink}


def load_board() -> dict:
    """안내 글(notice) · 만든 날(built) · 장소들(items). ref 칸은 양조장 자료로 채운 뒤 돌려줍니다."""
    board = json.loads(BOARD_FILE.read_text(encoding="utf-8"))
    breweries = {b["id"]: b for b in tamra_breweries.load()["breweries"]}
    return {**board, "items": [fill_ref(item, breweries) for item in board["items"]]}


def by_region(items: list[dict]) -> dict[str, list[dict]]:
    """지역별로 묶습니다. 지역 순서(서 → 동 → 남)와 파일 안 순서를 지킵니다."""
    return {region: [i for i in items if i["region"] == region] for region in REGIONS}


def pairing_partner(item: dict, items: list[dict]) -> dict | None:
    """식당의 페어링 짝(술 장소). 짝이 없거나 목록에 없으면 None."""
    partner_id = (item.get("pairing") or {}).get("with")
    return next((i for i in items if i["id"] == partner_id), None)
