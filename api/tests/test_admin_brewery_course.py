"""관리자 양조장 하루 코스 숫자 칸 — 덮어쓰기 · 되돌리기 · 공개 주소 반영 · 표가 없을 때 원본."""

from tests.conftest import ADMIN, ALICE


def public_brewery(client, brewery_id="magpie"):
    return next(b for b in client.get("/tamra/breweries").json()["breweries"] if b["id"] == brewery_id)


def test_관리자가_아니면_401_403(client, login):
    assert client.get("/admin/breweries/course").status_code == 401
    login(ALICE)
    assert client.get("/admin/breweries/course").status_code == 403
    assert client.put("/admin/breweries/magpie/course", json={}).status_code == 403
    assert client.delete("/admin/breweries/magpie/course").status_code == 403


def test_목록은_원본_값이_보이고_덮어쓴_곳만_edited(client, login):
    login(ADMIN)
    body = client.get("/admin/breweries/course").json()
    magpie = next(i for i in body["items"] if i["brewery_id"] == "magpie")
    assert body["total"] == len(body["items"]) == 9
    assert magpie["edited"] is False and magpie["course"]["open"] == "12:00-20:00"
    assert magpie["course"]["tours"]["magpie-weekday"]["starts"] == ["18:00"]
    assert "금뽕똘" in magpie["course"]["nearby"]


def test_덮어쓰면_공개_주소와_코스에_반영되고_보내지_않은_칸은_원본이다(client, login, repo):
    login(ADMIN)
    r = client.put("/admin/breweries/magpie/course", json={
        "open": "11:00-21:00",
        "tours": {"magpie-weekday": {"days": ["mon", "tue", "wed", "thu", "fri"], "starts": ["19:00"], "minutes": 50}},
        "nearby": {"금뽕똘": {"km": 2.5, "open": "11:00-14:00", "closed_days": ["sun", "mon"], "meal": "lunch"}},
    })
    assert r.status_code == 200 and r.json()["edited"] is True
    assert repo.brewery_course["magpie"]["open"] == "11:00-21:00"
    b = public_brewery(client)
    assert b["open"] == "11:00-21:00" and b["open_days"] == ["wed", "thu", "fri", "sat", "sun"]   # open_days 는 안 보냈으니 원본
    weekday = next(t for t in b["tours"] if t["id"] == "magpie-weekday")
    assert weekday["starts"] == ["19:00"] and weekday["minutes"] == 50 and weekday["price"] == "1인 20,000원"   # 글은 그대로
    course = client.get("/tamra/breweries/magpie/course", params={"day": "wed", "tour": "magpie-weekday"}).json()
    assert next(s for s in course["steps"] if s["kind"] == "tour")["start"] == "19:00"


def test_되돌리면_원본_값으로_돌아온다(client, login):
    login(ADMIN)
    client.put("/admin/breweries/magpie/course", json={"open": "11:00-21:00"})
    r = client.delete("/admin/breweries/magpie/course")
    assert r.status_code == 200 and r.json()["edited"] is False and r.json()["course"]["open"] == "12:00-20:00"
    assert public_brewery(client)["open"] == "12:00-20:00"


def test_잘못된_값은_422_없는_양조장은_404(client, login):
    login(ADMIN)
    put = lambda body, bid="magpie": client.put(f"/admin/breweries/{bid}/course", json=body)
    assert put({"open": "25:00-26:00"}).status_code == 422
    assert put({"open": "18:00-09:00"}).status_code == 422                 # 여는 시각이 더 늦음
    assert put({"open_days": ["funday"]}).status_code == 422
    assert put({"tours": {"magpie-weekday": {"starts": ["7시"]}}}).status_code == 422
    assert put({"nearby": {"금뽕똘": {"km": -1}}}).status_code == 422
    assert put({"nearby": {"금뽕똘": {"meal": "brunch"}}}).status_code == 422
    assert put({"tours": {"없는투어": {}}}).status_code == 422             # 이 양조장에 없는 투어
    assert put({"nearby": {"없는장소": {"km": 1}}}).status_code == 422
    assert put({}, "없는곳").status_code == 404
    assert client.delete("/admin/breweries/없는곳/course").status_code == 404


def test_표가_아직_없어도_공개_주소는_원본으로_나온다(client, repo):
    repo.brewery_course_down = True
    assert public_brewery(client)["open"] == "12:00-20:00"
    assert client.get("/tamra/breweries/magpie/course", params={"day": "wed"}).status_code == 200


def test_덮어쓴_다른_양조장은_영향이_없다(client, login):
    login(ADMIN)
    client.put("/admin/breweries/magpie/course", json={"open": "11:00-21:00"})
    assert public_brewery(client, "jejubeer")["open"] == "12:30-17:30"
