"""양조장 상세의 "근처 더 보기": DB 관광지를 거리순으로 붙이는 일(services/brewery_nearby.py)."""

from services import brewery_nearby, tamra_breweries

# 맥파이 좌표(33.5031586, 126.6172156) 기준으로 가까운 곳 · 먼 곳을 만든다
NEAR = {"title": "가까운 오름", "category": "관광지", "address": "제주시 회천동", "lat": 33.51, "lng": 126.62, "hidden": False}
FAR = {"title": "먼 해변", "category": "관광지", "address": "서귀포시", "lat": 33.25, "lng": 126.5, "hidden": False}


def breweries_with(repo, extra):
    for row in extra:
        repo.spots.append({"id": max(s["id"] for s in repo.spots) + 1, **row})
    data = brewery_nearby.attach(tamra_breweries.load(), repo)
    return {b["id"]: b for b in data["breweries"]}


def test_가까운_순으로_거리와_함께_붙이고_먼_곳은_뺀다(repo):
    magpie = breweries_with(repo, [FAR, NEAR])["magpie"]
    names = [n["name"] for n in magpie["nearby_auto"]]
    assert "가까운 오름" in names and "먼 해변" not in names
    distances = [n["distance_km"] for n in magpie["nearby_auto"]]
    assert distances == sorted(distances) and all(d <= brewery_nearby.MAX_KM for d in distances)
    first = magpie["nearby_auto"][0]
    assert first["category"] == "관광지" and first["approx"] is False   # 맥파이 좌표는 정확한 값


def test_음식점과_축제는_붙이지_않는다(repo):
    food = {**NEAR, "title": "가까운 식당", "category": "음식점"}
    festival = {**NEAR, "title": "가까운 축제", "category": "축제"}
    names = [n["name"] for n in breweries_with(repo, [food, festival, NEAR])["magpie"]["nearby_auto"]]
    assert "가까운 오름" in names and "가까운 식당" not in names and "가까운 축제" not in names


def test_손_조사_목록에_있는_곳은_다시_붙이지_않는다(repo):
    dup = {**NEAR, "title": "절물자연휴양림"}   # 맥파이의 손 조사 목록에 이미 있음
    names = [n["name"] for n in breweries_with(repo, [dup, NEAR])["magpie"]["nearby_auto"]]
    assert "절물자연휴양림" not in names and "가까운 오름" in names


def test_좌표가_없는_양조장은_빈_목록이다(repo):
    result = breweries_with(repo, [NEAR])
    assert result["jejubeer"]["nearby_auto"] == [] and result["gotbat"]["nearby_auto"] == []   # 보드에 좌표가 없음


def test_대략_좌표인_양조장은_거리도_대략이라고_표시한다(repo):
    near_wine = {**NEAR, "title": "조천 가까운 곳", "lat": 33.463, "lng": 126.66}   # 1950 제주양조장(대략 좌표) 근처
    wine = breweries_with(repo, [near_wine])["wine1950"]
    assert wine["nearby_auto"] and wine["nearby_auto"][0]["approx"] is True


def test_최대_개수를_넘기지_않는다(repo):
    many = [{**NEAR, "title": f"가까운 곳 {i}", "lat": 33.504 + i * 0.001} for i in range(10)]
    assert len(breweries_with(repo, many)["magpie"]["nearby_auto"]) == brewery_nearby.SIZE


def test_DB가_안_되면_손_조사_목록은_그대로_보인다(repo, monkeypatch):
    def boom(*args, **kwargs):
        raise RuntimeError("DB 연결 안 됨")
    monkeypatch.setattr(repo, "list_by_categories", boom)
    data = brewery_nearby.attach(tamra_breweries.load(), repo)
    magpie = next(b for b in data["breweries"] if b["id"] == "magpie")
    assert "nearby_auto" not in magpie and len(magpie["nearby_spots"]) == 4   # 붙이지 않고 기존 모양 그대로


def test_주소는_근처_목록을_응답에_싣는다(client, repo):
    repo.spots.append({"id": 9999, **NEAR})
    body = client.get("/tamra/breweries").json()
    magpie = next(b for b in body["breweries"] if b["id"] == "magpie")
    assert any(n["name"] == "가까운 오름" and n["spot_id"] == 9999 for n in magpie["nearby_auto"])
    assert all("nearby_auto" in b for b in body["breweries"])   # 모두 칸이 있음(없으면 빈 목록)
