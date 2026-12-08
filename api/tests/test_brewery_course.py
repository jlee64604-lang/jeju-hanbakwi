"""양조장 하루 코스 계산 · 주소 확인 (services/brewery_course.py)."""
from services import brewery_course, tamra_breweries


def _brewery(id_: str) -> dict:
    return next(b for b in tamra_breweries.load()["breweries"] if b["id"] == id_)


def _names(result: dict, kind: str) -> list[str]:
    return [s["name"] for s in result["steps"] if s["kind"] == kind]


def test_맥파이_월요일은_휴무라_코스가_비어_있다():
    r = brewery_course.build(_brewery("magpie"), "mon", "magpie-weekday")
    assert r["steps"] == []
    assert "월요일 휴무" in r["omitted"][0]["reason"]


def test_평일_저녁_투어는_시작_시각에_맞고_점심은_넣지_않는다():
    r = brewery_course.build(_brewery("magpie"), "wed", "magpie-weekday")
    tour = next(s for s in r["steps"] if s["kind"] == "tour")
    assert (tour["start"], tour["end"]) == ("18:00", "18:40")
    assert _names(r, "meal") == ["고우니가든"]                # 저녁 한 번만
    assert r["steps"][-1]["start"] >= "17:00"


def test_일요일에는_금뽕똘을_빼고_이유를_알려준다():
    r = brewery_course.build(_brewery("magpie"), "sun", "magpie-weekend", "16:00")
    assert "금뽕똘" not in _names(r, "meal")
    assert {"name": "금뽕똘", "reason": "일요일 휴무"} in r["omitted"]


def test_마감_시간에_걸리는_장소는_빠진다():
    b = {**_brewery("magpie"), "nearby_food": [
        {"name": "일찍닫는집", "note": "", "km": 2.0, "open": "11:00-13:00", "meal": "lunch"}]}
    r = brewery_course.build(b, "sat", "magpie-weekend", "16:00")
    assert any(o["name"] == "일찍닫는집" and "운영 시간" in o["reason"] for o in r["omitted"])


def test_너무_이른_시간이_되는_일정은_만들지_않는다():
    # 13:00 투어 앞에 점심 + 관광지를 넣으면 10시대가 되므로 이른 시간 기준(9시)만 지키면 된다
    r = brewery_course.build(_brewery("magpie"), "sat", "magpie-weekend", "13:00")
    assert all(s["start"] >= "09:00" for s in r["steps"])


def test_요일에_없는_투어는_방문_코스로_바뀐다():
    r = brewery_course.build(_brewery("magpie"), "sat", "magpie-weekday")
    assert r["mode"] == "visit"
    assert any("평일" in o["name"] or "없음" in o["reason"] for o in r["omitted"])


def test_제주맥주는_시작_시각이_없어_방문_시각에_맞춘다():
    r = brewery_course.build(_brewery("jejubeer"), "sat", None, None)
    assert r["mode"] == "visit"
    assert r["steps"][-1]["kind"] == "taproom" and r["steps"][-1]["start"] == "13:00"
    assert any("거리 자료 없음" in o["reason"] for o in r["omitted"])   # 숫자 없는 곳은 이유와 함께 빠짐


def test_방문_시각이_운영_시간을_벗어나면_코스가_비어_있다():
    r = brewery_course.build(_brewery("jejubeer"), "sat", None, "19:00")
    assert r["steps"] == []


def test_주소는_코스를_돌려주고_잘못된_값은_거절한다(client):
    ok = client.get("/tamra/breweries/magpie/course", params={"day": "wed", "tour": "magpie-weekday"})
    assert ok.status_code == 200 and ok.json()["mode"] == "tour"
    assert client.get("/tamra/breweries/magpie/course", params={"day": "xx"}).status_code == 422
    assert client.get("/tamra/breweries/magpie/course", params={"day": "wed", "at": "25:99"}).status_code == 422
    assert client.get("/tamra/breweries/없는곳/course", params={"day": "wed"}).status_code == 404


def test_한라산소주_금요일_투어는_코스가_되고_월요일은_휴무다():
    r = brewery_course.build(_brewery("hallasan"), "fri", "hallasan-factory", "14:00")
    assert r["mode"] == "tour"
    assert next(s for s in r["steps"] if s["kind"] == "tour")["start"] == "14:00"
    assert any("40분으로 가정" in n for n in r["notes"])          # 안내 시간 자료가 없음을 밝힘
    assert brewery_course.build(_brewery("hallasan"), "mon", "hallasan-factory")["steps"] == []


def test_제주샘주는_수요일_모들한상이_휴무라_꽁순이네만_점심에_붙는다():
    r = brewery_course.build(_brewery("saemju"), "wed")
    assert _names(r, "meal") == ["꽁순이네"]
    r2 = brewery_course.build(_brewery("saemju"), "tue")           # 꽁순이네 화요일 휴무
    assert {"name": "꽁순이네", "reason": "화요일 휴무"} in r2["omitted"]


def test_시트러스는_주말이_휴무다():
    assert brewery_course.build(_brewery("citrus"), "sat")["steps"] == []


def test_제주맥주_방문_코스에도_근처_관광지가_앞에_붙는다():
    r = brewery_course.build(_brewery("jejubeer"), "sat")
    spots = _names(r, "spot")
    assert spots and r["steps"][-1]["kind"] == "taproom"          # 관광지 → … → 방문 순서
    assert r["steps"][0]["start"] < r["steps"][-1]["start"]
