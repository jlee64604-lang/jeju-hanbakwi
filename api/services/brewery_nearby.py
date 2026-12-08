"""양조장 근처의 DB 관광지를 거리순으로 찾아 붙입니다(양조장 상세의 "근처 더 보기").

손으로 조사한 nearby_spots · nearby_food 가 먼저이고, 이것은 그 뒤에 덧붙이는 보조 목록입니다.
왜 음식점은 안 붙이나: 운영 DB 에 음식점 자료가 없고(샘플은 영업 확인이 안 됨), 틀린 가게를 보여 주는 것보다
출처가 있는 손 조사 목록만 쓰는 편이 안전하기 때문입니다.
좌표는 보드(tamra_board.json)의 양조장 좌표를 씁니다. 같은 값을 두 파일에 따로 적지 않기 위해서입니다.
"""

from services import tamra_board
from services.nearby import nearest

PLACE_CATEGORIES = ["관광지", "문화시설", "레포츠"]   # 축제(기간 한정)와 쇼핑은 뺌
MAX_KM = 8.0   # 이보다 먼 곳은 "근처"로 보여 주지 않습니다
SIZE = 4       # 한 양조장에 붙이는 최대 개수


def _coords() -> dict[str, tuple[dict, bool]]:
    """양조장 id → (좌표, 대략 위치 여부). 보드에 좌표가 없는 양조장은 들어 있지 않습니다."""
    found = {}
    for item in tamra_board.load_board()["items"]:
        if item.get("ref") == "breweries" and item.get("location"):
            approx = (item.get("location_note") or {}).get("precision") != "precise"
            found[item["id"]] = (item["location"], approx)
    return found


def _already_listed(title: str, hand: list[dict]) -> bool:
    """손 조사 목록에 같은 곳이 있는지(이름이 서로 들어 있으면 같은 곳으로 봅니다)."""
    return any(h["name"] in title or title in h["name"] for h in hand)


def attach(data: dict, repo) -> dict:
    """양조장 목록(data)의 각 양조장에 nearby_auto 를 붙여 돌려줍니다. DB 를 못 읽으면 붙이지 않고 그대로 돌려줍니다."""
    try:
        spots = repo.list_by_categories(PLACE_CATEGORIES)
    except Exception:   # DB 가 잠깐 안 될 때도 손 조사 목록은 계속 보여 줌
        return data
    coords = _coords()
    breweries = []
    for brewery in data["breweries"]:
        auto = []
        if brewery["id"] in coords:
            location, approx = coords[brewery["id"]]
            here = {"id": brewery["id"], "lat": location["lat"], "lng": location["lng"]}
            hand = brewery["nearby_spots"]
            for spot in nearest(here, spots, size=len(spots)):
                if spot["distance_km"] > MAX_KM:
                    break   # 가까운 순이라 여기서부터는 모두 더 멂
                if _already_listed(spot["title"], hand):
                    continue
                auto.append({"spot_id": spot["id"], "name": spot["title"], "category": spot["category"],
                             "address": spot.get("address", ""), "distance_km": spot["distance_km"], "approx": approx})
                if len(auto) == SIZE:
                    break
        breweries.append({**brewery, "nearby_auto": auto})
    return {**data, "breweries": breweries}
