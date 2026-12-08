"""TAMRA 술길 양조장: 자료 파일(data/tamra_breweries.json) · 주소(/tamra/breweries)."""

from constants import TAMRA_COURSES
from services import tamra_breweries


def test_양조장_목록을_누구나_받는다(client):
    body = client.get("/tamra/breweries").json()
    assert body["total"] == len(body["breweries"]) == 9
    assert body["checked"] == "2026-12-07"
    assert "운전" in body["notice"] and "19세" in body["notice"]
    assert len({b["id"] for b in body["breweries"]}) == 9   # id 가 겹치지 않음


def test_확인한_칸에는_출처가_있다():
    """ok 가 True/False 로 확정된 칸은 반드시 출처 링크가 있어야 합니다. (추측 금지)"""
    for b in tamra_breweries.load()["breweries"]:
        for key in ("tour", "tasting", "buy"):
            fact = b[key]
            if fact["ok"] is not None:
                assert (fact["source"] or "").startswith("https://"), (b["id"], key)
        assert b["sources"] and all(s["url"].startswith("https://") for s in b["sources"]), b["id"]


def test_썸네일용_대표_상품이_있다():
    for b in tamra_breweries.load()["breweries"]:
        assert b["highlight"]["name"] and b["highlight"]["note"], b["id"]


def test_상시_개방하지_않는_곳은_투어를_가능으로_적지_않는다():
    for b in tamra_breweries.load()["breweries"]:
        if b["status"] == "private":
            assert b["tour"]["ok"] is not True, b["id"]


def test_양조장마다_코스가_하나_있고_세_코스에_고루_있다():
    """날씨는 따지지 않으므로(어느 날씨에도 방문 가능) 날씨 칸은 없습니다."""
    breweries = tamra_breweries.load()["breweries"]
    assert all(b["course"] in TAMRA_COURSES for b in breweries)
    assert {b["course"] for b in breweries} == set(TAMRA_COURSES)
    assert all("weather" not in b for b in breweries)


# ---------------------------------------------------------------- 투어 · 체험 상세(tours)

def tours_of(brewery_id):
    return next(b for b in tamra_breweries.load()["breweries"] if b["id"] == brewery_id)["tours"]


def test_투어는_근거_주소와_확인한_날이_있다():
    for b in tamra_breweries.load()["breweries"]:
        ids = [t["id"] for t in b["tours"]]
        assert len(ids) == len(set(ids)), b["id"]   # 한 곳 안에서 id 가 겹치지 않음
        for t in b["tours"]:
            assert t["source"].startswith("https://"), t["id"]
            assert len(t["checked"]) == 10, t["id"]
            if t["booking_url"]:
                assert t["booking_url"].startswith("https://") and t["booking_label"], t["id"]   # 예약 주소는 https + 이름표
            assert t["name"] and t["kind"] in {"guided", "self_guided", "class", "diy", "group"}, t["id"]


def test_맥파이_투어는_공식_안내의_요금과_시간표를_따른다():
    tours = {t["id"]: t for t in tours_of("magpie")}
    assert tours["magpie-weekday"]["price"] == "1인 20,000원" and "18:00" in tours["magpie-weekday"]["schedule"]
    assert all(h in tours["magpie-weekend"]["schedule"] for h in ("13:00", "14:00", "16:00", "18:00"))
    assert tours["magpie-class"]["group"] == "회당 최대 6명"
    assert all(t["inquiry_email"] == "info@magpiebrewing.com" for t in tours.values())
    # 네이버 지도 장소 화면을 거치지 않고 예약 항목 화면으로 바로 들어간다
    base = "https://booking.naver.com/booking/12/bizes/215881/items/"
    assert tours["magpie-weekday"]["booking_url"] == tours["magpie-weekend"]["booking_url"] == base + "3310071"
    assert tours["magpie-class"]["booking_url"] == base + "4798237"


def test_제주맥주는_요금과_시간을_모르면_비워_둔다():
    """공식 페이지에 요금 · 시간표가 없어서 지어내지 않고 None(= 예약 페이지에서 확인)으로 둡니다."""
    tours = tours_of("jejubeer")
    assert {t["id"] for t in tours} == {"jejubeer-docent", "jejubeer-audio", "jejubeer-glass", "jejubeer-group"}
    for t in tours:
        assert t["price"] is None and t["schedule"] is None and t["duration"] is None, t["id"]
    reservable = [t for t in tours if t["id"] != "jejubeer-group"]
    assert all(t["booking_url"] == "https://booking.naver.com/booking/12/bizes/1288328" for t in reservable)


def test_제주곶밭은_대행_사이트_예약이라고_밝힌다():
    b = next(b for b in tamra_breweries.load()["breweries"] if b["id"] == "gotbat")
    assert b["status"] == "check"          # 공식 사이트가 없어 방문 전 확인 필요
    assert all("대행" in t["booking_label"] for t in b["tours"])


def test_투어가_없는_곳은_빈_목록():
    assert tours_of("bellapetra") == []


def test_맥파이와_제주맥주는_손으로_확인한_근처_목록이_있다():
    by_id = {b["id"]: b for b in tamra_breweries.load()["breweries"]}
    for key in ("magpie", "jejubeer"):
        assert len(by_id[key]["nearby_spots"]) >= 3
        assert len(by_id[key]["nearby_food"]) >= 2
        # 거리 · 시간을 모르는 항목을 숫자처럼 보이게 적지 않는다
        for near in by_id[key]["nearby_spots"] + by_id[key]["nearby_food"]:
            assert "확인 못 함" not in near["note"]


def test_제주곶밭은_진_증류와_막걸리_체험이라_소주가_아니라_전통주로_표기한다():
    b = next(b for b in tamra_breweries.load()["breweries"] if b["id"] == "gotbat")
    assert b["kind"] == "traditional"
