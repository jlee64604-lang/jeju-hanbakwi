"""TAMRA 술길 양조장: 자료 파일(data/tamra_breweries.json) · 주소(/tamra/breweries)."""

from constants import TAMRA_COURSES
from services import tamra_breweries


def test_양조장_목록을_누구나_받는다(client):
    body = client.get("/tamra/breweries").json()
    assert body["total"] == len(body["breweries"]) == 7
    assert body["checked"] == "2026-12-04"
    assert "운전" in body["notice"] and "19세" in body["notice"]
    assert len({b["id"] for b in body["breweries"]}) == 7   # id 가 겹치지 않음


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
