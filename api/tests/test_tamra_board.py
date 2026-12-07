"""TAMRA 술길 보드 장소 데이터(data/tamra_board.json)와 읽는 일(services/tamra_board.py)."""

import json

from services import tamra_board, tamra_breweries

BOARD = tamra_board.load_board()
ITEMS = BOARD["items"]

# 제주도를 넉넉히 감싸는 네모 (위도 · 경도)
JEJU_LAT = (33.1, 33.6)
JEJU_LNG = (126.1, 127.0)


def test_20곳이고_id_가_겹치지_않는다():
    assert BOARD["count"] == len(ITEMS) == 20
    assert len({i["id"] for i in ITEMS}) == 20


def test_지역은_서6_동7_남7_이고_종류는_정해진_값이다():
    groups = tamra_board.by_region(ITEMS)
    assert list(groups) == ["west", "east", "south"]
    assert [len(g) for g in groups.values()] == [6, 7, 7]
    assert {i["kind"] for i in ITEMS} <= set(tamra_board.KINDS)


def test_지역마다_술_장소가_3곳씩_있다():
    """보드의 색 묶음(하루 코스)마다 술이 중심인 칸이 있어야 플랫폼 취지에 맞습니다."""
    for region, group in tamra_board.by_region(ITEMS).items():
        assert sum(i["kind"] in tamra_board.DRINK_KINDS for i in group) == 3, region


def test_양조장_자료에_있는_곳은_가리키기만_하고_정보는_읽을_때_채운다():
    raw = json.loads(tamra_board.BOARD_FILE.read_text(encoding="utf-8"))["items"]
    brewery_ids = {b["id"] for b in tamra_breweries.load()["breweries"]}
    refs = [i for i in raw if i.get("ref") == "breweries"]
    # 보드에 올리지 않은 곳: 방문할 수 없는 곳(bellapetra) · 보드를 만든 뒤(12-04) 투어 자료에 더한 곳(지역마다 술 장소 3곳 균형을 지킴)
    assert {i["id"] for i in refs} == brewery_ids - {"bellapetra", "jejubeer", "gotbat"}
    for raw_item in refs:
        assert set(raw_item) <= {"id", "kind", "region", "ref", "location", "location_note"}  # 이름 · 주소를 따로 적지 않음
    # TourAPI 에서 받은 술 장소는 양조장 자료와 겹치지 않음
    assert not ({i["id"] for i in raw if "ref" not in i} & brewery_ids)
    filled = {i["id"]: i for i in ITEMS}
    assert filled["sulikneunjip"]["name"] == "제주술익는집" and filled["sulikneunjip"]["drink"] == "traditional"
    assert filled["wine1950"]["kind"] == "brewery" and filled["wine1950"]["drink"] == "wine"


def test_대략_좌표는_그렇다고_표시한다():
    notes = {i["id"]: i["location_note"]["precision"] for i in ITEMS if "location_note" in i}
    assert set(notes.values()) <= {"precise", "approx"}
    assert {k for k, v in notes.items() if v == "approx"} == {"hallasan", "citrus", "wine1950"}


def test_모든_장소가_제주_안의_좌표와_이름_주소를_가진다():
    for i in ITEMS:
        assert JEJU_LAT[0] < i["location"]["lat"] < JEJU_LAT[1], i["id"]
        assert JEJU_LNG[0] < i["location"]["lng"] < JEJU_LNG[1], i["id"]
        assert i["name"] and "제주" in i["address"], i["id"]


def test_식당은_모두_같은_지역_술_장소와_페어링_짝이_있고_편집_제안으로_표시된다():
    foods = [i for i in ITEMS if i["kind"] == "food"]
    assert len(foods) == 6
    for food in foods:
        partner = tamra_board.pairing_partner(food, ITEMS)
        assert partner is not None, food["id"]
        assert partner["kind"] in tamra_board.DRINK_KINDS
        assert partner["region"] == food["region"]
        assert food["pairing"]["editorial"] is True and food["pairing"]["note"]


def test_짝이_없는_장소는_None():
    assert tamra_board.pairing_partner({"id": "x"}, ITEMS) is None
    assert tamra_board.pairing_partner({"pairing": {"with": "없는곳"}}, ITEMS) is None


def test_출처가_모두_적혀_있다():
    for i in ITEMS:
        if i.get("ref") == "breweries":
            assert i["sources"], i["id"]  # 양조장 자료의 출처 목록
        else:
            assert i["source"]["type"] == "tourapi" and i["source"]["id"], i["id"]


def test_사진은_https_주소만_쓴다():
    """https 페이지에서 http 사진은 막히므로, 사진이 있다면 모두 https 여야 합니다."""
    for i in ITEMS:
        if i.get("image"):
            assert i["image"]["url"].startswith("https://"), i["id"]


def test_안내_글에_출처와_편집_제안을_밝힌다():
    assert "TourAPI" in BOARD["notice"] and "편집 제안" in BOARD["notice"]


def test_술을_부추기는_말을_쓰지_않는다():
    """방향 원칙: 맛 · 이야기 · 페어링 중심. 많이 마시기를 부추기는 표현은 넣지 않습니다."""
    text = str(ITEMS)
    # "취하"만 찾으면 삼성혈 소개의 "자태를 취하고" 같은 말까지 걸려서, 술에 쓰는 꼴로만 찾습니다.
    for word in ("원샷", "폭음", "벌주", "무제한", "취할 때까지", "취하도록"):
        assert word not in text


# ---------- GET /tamra/board ----------
def test_보드_주소는_로그인_없이_20곳을_지역_순서로_돌려준다(client):
    res = client.get("/tamra/board")
    assert res.status_code == 200
    body = res.json()
    assert body["total"] == len(body["items"]) == 20
    assert [r["id"] for r in body["regions"]] == ["west", "east", "south"]
    order = [r["id"] for r in body["regions"]]
    regions_in_items = [i["region"] for i in body["items"]]
    assert regions_in_items == sorted(regions_in_items, key=order.index)   # 서 → 동 → 남


def test_보드_안내에_음주운전_금지와_논알코올이_늘_있다(client):
    body = client.get("/tamra/board").json()
    assert "운전하지" in body["safety"] and "논알코올" in body["safety"] and "19세" in body["safety"]
    assert "방문 전" in body["notice"]


def test_보드_장소는_좌표와_정확도를_가진다(client):
    items = client.get("/tamra/board").json()["items"]
    approx = {i["id"] for i in items if i["location"]["precision"] == "approx"}
    assert approx == {"hallasan", "wine1950", "citrus"}   # 도로 수준 대략 좌표 3곳은 화면에서 "대략"으로 표시
    assert all(i["location"]["precision"] in ("precise", "approx") for i in items)


def test_보드의_양조장_칸은_양조장_자료로_채워지고_술_종류가_붙는다(client):
    items = {i["id"]: i for i in client.get("/tamra/board").json()["items"]}
    saemju = items["saemju"]
    assert saemju["name"] == "제주샘주" and saemju["drink"] == "traditional" and saemju["highlight"]["name"] == "고소리술"
    assert items["kkongsuni"]["drink"] is None and items["kkongsuni"]["highlight"] is None   # 술 장소가 아닌 칸은 비어 있음


def test_보드의_식당_짝은_목록_안의_술_장소를_가리킨다(client):
    items = {i["id"]: i for i in client.get("/tamra/board").json()["items"]}
    foods = [i for i in items.values() if i["pairing"]]
    assert len(foods) == 6
    for food in foods:
        partner = items[food["pairing"]["with"]]
        assert partner["kind"] in ("brewery", "museum")
        assert food["pairing"]["with_name"] == partner["name"] and food["pairing"]["note"]


def test_보드_응답에는_술을_부추기는_말이_없다(client):
    text = client.get("/tamra/board").text
    for word in ("원샷", "벌주", "폭음", "만취"):
        assert word not in text


# ---------------------------------------------------------------- 다녀온 곳 (/me/tamra/visits)

def test_visits_need_login(client):
    assert client.get("/me/tamra/visits").status_code == 401
    assert client.put("/me/tamra/visits/saemju").status_code == 401
    assert client.delete("/me/tamra/visits/saemju").status_code == 401


def test_visits_flow(client, login):
    from tests.conftest import ALICE

    login(ALICE)
    place = client.get("/tamra/board").json()["items"][0]["id"]
    assert client.get("/me/tamra/visits").json() == {"place_ids": []}
    assert client.put(f"/me/tamra/visits/{place}").json() == {"place_id": place}
    assert client.put(f"/me/tamra/visits/{place}").status_code == 200   # 두 번 눌러도 한 줄
    assert client.get("/me/tamra/visits").json() == {"place_ids": [place]}
    assert client.delete(f"/me/tamra/visits/{place}").status_code == 204
    assert client.get("/me/tamra/visits").json() == {"place_ids": []}


def test_visit_unknown_place_is_404(client, login):
    from tests.conftest import ALICE

    login(ALICE)
    assert client.put("/me/tamra/visits/없는곳").status_code == 404


def test_visits_are_per_user(client, login):
    from tests.conftest import ALICE, BOB

    place = client.get("/tamra/board").json()["items"][0]["id"]
    login(ALICE)
    client.put(f"/me/tamra/visits/{place}")
    login(BOB)
    assert client.get("/me/tamra/visits").json() == {"place_ids": []}
