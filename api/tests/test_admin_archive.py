"""관리자 TAMRA 아카이브 항목 — 추가 · 수정 · 숨김 · 복구, 숨긴 항목은 공개 주소에서 빠짐."""

import pytest

from services import tamra, tamra_admin
from tests.conftest import ADMIN, ALICE


@pytest.fixture
def samples(repo):
    """샘플 20건을 가짜 DB 에 넣은 상태."""
    repo.upsert_tamra_items([tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())])
    return repo


NEW = {
    "category": "food",
    "course": "yeongdeung",
    "name": {"ko": "몸국"},
    "summary": {"ko": "모자반을 넣고 끓인 제주 국.", "en": "Jeju seaweed soup."},
    "weather": ["rain"],
    "location": {"lat": 33.5, "lng": 126.5},
}


def public_ids(client):
    return [item["id"] for item in client.get("/tamra/items").json()["items"]]


# ---------------------------------------------------------------- 권한

def test_관리자가_아니면_403_로그인_안_하면_401(client, login, samples):
    assert client.get("/admin/archive").status_code == 401
    login(ALICE)
    assert client.get("/admin/archive").status_code == 403
    assert client.post("/admin/archive", json=NEW).status_code == 403
    assert client.patch("/admin/archive/myth-seolmundae", json={"hidden": True}).status_code == 403


# ---------------------------------------------------------------- 목록 · 추가

def test_목록은_숨긴_것도_순서대로(client, login, samples):
    login(ADMIN)
    samples.tamra_items[0]["hidden"] = True
    body = client.get("/admin/archive").json()
    assert body["total"] == 20
    assert [i["id"] for i in body["items"]] == [r["id"] for r in sorted(samples.tamra_items, key=lambda r: r["sort_no"])]
    assert client.get("/admin/archive", params={"hidden": True}).json()["total"] == 1
    assert client.get("/admin/archive", params={"hidden": False}).json()["total"] == 19


def test_추가하면_분류_맨_뒤에_붙고_빈_언어는_한국어로(client, login, samples):
    login(ADMIN)
    res = client.post("/admin/archive", json=NEW)
    assert res.status_code == 201
    item = res.json()
    assert item["id"].startswith("food-") and item["hidden"] is False
    assert item["name"] == {"ko": "몸국", "en": "몸국", "zh": "몸국"}
    assert item["summary"]["en"] == "Jeju seaweed soup." and item["summary"]["zh"] == "모자반을 넣고 끓인 제주 국."
    assert item["location"] == {"lat": 33.5, "lng": 126.5}
    assert item["source"]["name"] == "TAMRA 아카이브(관리자 등록)"
    foods = [r for r in samples.tamra_items if r["category"] == "food"]
    assert max(foods, key=lambda r: r["sort_no"])["id"] == item["id"]   # 음식 중 맨 뒤
    assert item["id"] in public_ids(client)                               # 공개 목록에도 바로 나옴


@pytest.mark.parametrize("bad", [
    {**NEW, "name": {"ko": ""}},                                 # 한국어 이름 없음
    {**NEW, "category": "drink"},                                # 정해 둔 분류 밖
    {**NEW, "location": {"lat": 37.5, "lng": 127.0}},            # 제주 밖
    {**NEW, "image": {"url": "http://example.com/a.jpg"}},       # https 아님
    {**NEW, "weather": ["snow"]},
])
def test_추가할_때_엉뚱한_값은_422(client, login, samples, bad):
    login(ADMIN)
    assert client.post("/admin/archive", json=bad).status_code == 422


# ---------------------------------------------------------------- 수정 · 숨김 · 복구

def test_수정은_보낸_칸만(client, login, samples):
    login(ADMIN)
    before = dict(samples.get_tamra_item("myth-seolmundae"))
    res = client.patch("/admin/archive/myth-seolmundae", json={"summary": {"ko": "새 요약", "en": "New"}, "weather": ["wind"]})
    assert res.status_code == 200
    item = res.json()
    assert item["summary"] == {"ko": "새 요약", "en": "New", "zh": "새 요약"}
    assert item["weather"] == ["wind"]
    assert item["name"] == before["name"] and item["course"] == before["course"]


def test_위치와_사진은_null_로_지운다_다른_칸은_null_불가(client, login, samples):
    login(ADMIN)
    place = next(r for r in samples.tamra_items if r["category"] == "place" and r["lat"] is not None)
    item = client.patch(f"/admin/archive/{place['id']}", json={"location": None, "image": None}).json()
    assert item["location"] is None and item["image"] is None
    assert client.patch(f"/admin/archive/{place['id']}", json={"name": None}).status_code == 422


def test_분류를_바꾸면_새_분류_맨_뒤로(client, login, samples):
    login(ADMIN)
    item = client.patch("/admin/archive/myth-seolmundae", json={"category": "place"}).json()
    assert item["category"] == "place"
    places = [r for r in samples.tamra_items if r["category"] == "place"]
    assert max(places, key=lambda r: r["sort_no"])["id"] == "myth-seolmundae"


def test_숨기면_공개_주소에서_빠지고_복구하면_돌아온다(client, login, samples):
    login(ADMIN)
    assert "myth-seolmundae" in public_ids(client)
    assert client.patch("/admin/archive/myth-seolmundae", json={"hidden": True}).json()["hidden"] is True
    assert "myth-seolmundae" not in public_ids(client)
    assert client.get("/tamra/items/myth-seolmundae").status_code == 404
    assert client.patch("/admin/archive/myth-seolmundae", json={"hidden": False}).json()["hidden"] is False
    assert "myth-seolmundae" in public_ids(client)
    assert client.get("/tamra/items/myth-seolmundae").status_code == 200


def test_없는_id_404_빈_요청_400(client, login, samples):
    login(ADMIN)
    assert client.patch("/admin/archive/none-xxx", json={"hidden": True}).status_code == 404
    assert client.patch("/admin/archive/myth-seolmundae", json={}).status_code == 400


# ---------------------------------------------------------------- 순수 계산

def test_다음_순서():
    rows = [{"category": "myth", "sort_no": 0}, {"category": "myth", "sort_no": 3}]
    assert tamra_admin.next_sort_no(rows, "myth") == 4
    assert tamra_admin.next_sort_no(rows, "food") == 200   # 비어 있는 분류는 그 분류의 시작
