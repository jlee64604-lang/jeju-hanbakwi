"""TAMRA 술길 보드의 장소 20곳을 data/tamra_board.json 으로 만드는 도구.

api 폴더에서 실행합니다. (TOUR_API_KEY 필요, 호출 약 28번)

  python -m tools.build_tamra_board            파일 만들기
  python -m tools.build_tamra_board --dry-run  파일을 쓰지 않고 결과만 보기

장소를 고른 기준(2026-12-04, 사용자와 함께 정함):
  - 제주 양조장 · 술 박물관 6곳을 중심에 두고, 그 근처의 식당 · 신화·역사 장소 · 감귤밭을 붙였습니다.
  - 서 · 동 · 남 세 지역으로 묶어, 나중에 보드 한 바퀴(지역 = 색 묶음)로 씁니다.
  - 술 장소 가운데 data/tamra_breweries.json(공식 홈페이지 · 비짓제주 · 기사로 확인한 7곳)에 있는 곳은
    그 파일을 id 로 가리키기만 합니다(ref). 이름 · 주소 · 투어 정보를 두 파일에 따로 적지 않으려는 것입니다.
    그 파일에는 좌표가 없어서, 지도에 쓸 좌표만 여기(BREWERY_LOCATIONS)에 둡니다.
  - 벨라페트라는 주소 비공개 · 상시 방문 불가라, 실제로 찾아가는 보드에서는 뺐습니다.
페어링 문장(pairing.note)은 데이터가 아니라 편집 제안입니다. 화면에서도 그렇게 밝힙니다.
"""

import argparse
import json
import re
import sys
from datetime import date
from pathlib import Path

from tools.sync_spots import call_tour_api

OUT_FILE = Path(__file__).parent.parent / "data" / "tamra_board.json"

NOTICE = "학습용 데이터입니다. 장소 정보는 한국관광공사 TourAPI 와 TAMRA 양조장 자료(공식 홈페이지 · 비짓제주 · 기사)에서 가져왔고, 페어링 문장은 편집 제안입니다. 방문 전 운영 여부를 꼭 확인하세요."

# (id, 종류, 지역, TourAPI 번호, 페어링 [어울리는 술 장소 id, 문장])
PLACES = [
    # 서쪽 — 애월 · 한림
    ("saemju", "brewery", "west", "ref", None),
    ("hallasan", "brewery", "west", "ref", None),
    ("jeju-beer", "brewery", "west", "2503694", None),
    ("kkongsuni", "food", "west", "2851868", ("saemju", "돼지 육수로 끓인 고기국수 · 몸국에 오메기술의 은은한 단맛과 산미가 기름기를 덜어 줍니다.")),
    ("jejudot", "food", "west", "2765215", ("jeju-beer", "흑돼지 구이의 기름진 맛을 맥주의 탄산과 쌉쌀함이 깔끔하게 씻어 줍니다.")),
    ("hangpaduri", "history", "west", "128050", None),
    # 동쪽 — 구좌 · 제주시
    ("sooldoga-badang", "brewery", "east", "3056356", None),
    ("magpie", "brewery", "east", "ref", None),
    ("wine1950", "brewery", "east", "ref", None),
    ("minkyung", "food", "east", "2852379", ("sooldoga-badang", "물회 · 우럭정식 같은 바다 음식에 약주의 맑고 부드러운 맛이 잘 어울립니다.")),
    ("geumppongttol", "food", "east", "1896585", ("magpie", "달고 매콤한 갈치조림 · 흑돼지 요리 뒤에 맥주의 탄산이 입안을 정리해 줍니다.")),
    ("samseonghyeol", "myth", "east", "127744", None),
    ("doryeon-citrus", "citrus", "east", "2759624", None),
    # 남쪽 — 표선 · 성읍 · 남원
    ("sulikneunjip", "brewery", "south", "ref", None),
    ("citrus", "brewery", "south", "ref", None),
    ("sool-museum", "museum", "south", "2763826", None),
    ("chilsimni", "food", "south", "404156", ("sulikneunjip", "흑돼지 오겹살의 고소한 기름에 도수 높은 고소리술 한 모금이 개운합니다.")),
    ("gumburi", "food", "south", "404126", ("sulikneunjip", "담백한 옥돔구이에 오메기 맑은술의 부드러운 곡물 향이 어울립니다.")),
    ("seongeup", "history", "south", "126471", None),
    ("honinji", "myth", "south", "126465", None),
]

# tamra_breweries.json 을 가리키는 곳의 지도 좌표. precise = 건물 위치, approx = 도로 수준(나중에 확인)
BREWERY_LOCATIONS = {
    "saemju": {"lat": 33.4444387, "lng": 126.3373985, "from": "TourAPI 2554570", "precision": "precise"},
    "magpie": {"lat": 33.5031586, "lng": 126.6172156, "from": "TourAPI 2469467", "precision": "precise"},
    "sulikneunjip": {"lat": 33.3849016, "lng": 126.79391, "from": "OpenStreetMap(제주술익는집)", "precision": "precise"},
    "hallasan": {"lat": 33.4127292, "lng": 126.2609952, "from": "OpenStreetMap(한림로 도로)", "precision": "approx"},
    "citrus": {"lat": 33.2994111, "lng": 126.625653, "from": "OpenStreetMap(신례천로 도로)", "precision": "approx"},
    "wine1950": {"lat": 33.4615489, "lng": 126.6577885, "from": "OpenStreetMap(남조로 도로)", "precision": "approx"},
}

# TourAPI 의 운영 정보 칸 이름은 종류(contentTypeId)마다 다릅니다.
INTRO_KEYS = {
    "12": {"hours": "usetime", "closed": "restdate", "tel": "infocenter", "experience": "expguide"},
    "14": {"hours": "usetimeculture", "closed": "restdateculture", "tel": "infocenterculture", "fee": "usefee"},
    "39": {"hours": "opentimefood", "closed": "restdatefood", "tel": "infocenterfood", "menu": "firstmenu", "menu2": "treatmenu"},
}


def clean(text: str | None) -> str:
    """TourAPI 글 속의 <br> 같은 태그를 지우고 빈칸을 한 칸으로."""
    return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", text or "")).strip()


def https(url: str | None) -> str | None:
    """사진 주소가 http 면 https 로. (https 페이지에서 http 사진은 막힙니다)"""
    return url.replace("http://", "https://", 1) if url else None


def from_tour_api(content_id: str) -> dict:
    common = call_tour_api("detailCommon2", {"contentId": content_id})[0]
    type_id = common["contenttypeid"]
    intro = (call_tour_api("detailIntro2", {"contentId": content_id, "contentTypeId": type_id}) or [{}])[0]
    keys = INTRO_KEYS.get(type_id, {})
    pick = {name: clean(intro.get(key)) for name, key in keys.items()}
    # "갈치조림 / 흑돼지제육볶음 등" → ["갈치조림", "흑돼지제육볶음"] (끝의 "등"은 뺍니다)
    menu = [re.sub(r"\s*등$", "", m.strip()) for m in re.split(r"[/,]", f"{pick.pop('menu', '')}/{pick.pop('menu2', '')}")]
    menu = list(dict.fromkeys(m for m in menu if m))  # 빈 값 · 겹치는 값 빼기
    place = {
        "name": clean(common["title"]),
        "address": clean(common.get("addr1")),
        "location": {"lat": round(float(common["mapy"]), 7), "lng": round(float(common["mapx"]), 7)},
        "tel": pick.pop("tel", "") or clean(common.get("tel")),
        "homepage": (re.search(r'href="([^"]+)"', common.get("homepage") or "") or [None, None])[1],
        "summary": clean(common.get("overview")),
        "hours": pick.pop("hours", ""),
        "closed": pick.pop("closed", ""),
        "image": {"url": https(common["firstimage"]), "credit": "한국관광공사 TourAPI"} if common.get("firstimage") else None,
        "source": {"type": "tourapi", "name": "한국관광공사 TourAPI(국문)", "id": content_id},
    }
    if menu:
        place["menu"] = menu[:6]
    place.update({k: v for k, v in pick.items() if v})  # experience · fee 같은 나머지
    return place


def build() -> dict:
    items = []
    for place_id, kind, region, content_id, pairing in PLACES:
        if content_id == "ref":
            location = BREWERY_LOCATIONS[place_id]
            info = {"ref": "breweries", "location": {"lat": location["lat"], "lng": location["lng"]},
                    "location_note": {"from": location["from"], "precision": location["precision"]}}
        else:
            info = from_tour_api(content_id)
        item = {"id": place_id, "kind": kind, "region": region, **info}
        if pairing:
            item["pairing"] = {"with": pairing[0], "note": pairing[1], "editorial": True}
        items.append(item)
        print(f"  {region:<5} {kind:<8} {item.get('name', '(양조장 파일) ' + place_id)}")
    return {"notice": NOTICE, "built": date.today().isoformat(), "count": len(items), "items": items}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--dry-run", action="store_true", help="파일을 쓰지 않고 결과만 보기")
    args = parser.parse_args()
    board = build()
    print(f"모두 {board['count']}곳")
    if args.dry_run:
        return
    OUT_FILE.write_text(json.dumps(board, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{OUT_FILE.name} 에 썼습니다.")


if __name__ == "__main__":
    sys.exit(main())
