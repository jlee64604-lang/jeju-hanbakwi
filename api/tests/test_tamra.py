"""TAMRA JEJU 샘플: 샘플 파일 · 모양 바꾸기(services/tamra.py) · 주소(/tamra/items)."""

import pytest

from constants import TAMRA_CATEGORIES, TAMRA_COURSES
from services import tamra


@pytest.fixture
def loaded(repo):
    """샘플 20건을 가짜 DB 에 넣은 상태. (tools/sync_tamra.py 가 하는 일과 같음)"""
    repo.upsert_tamra_items([tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())])
    return repo


# ---------- 샘플 파일 ----------
def test_샘플은_20건이고_분류와_코스가_정해진_값이다():
    items = tamra.load_samples()
    assert len(items) == 20
    assert {i["category"] for i in items} == set(TAMRA_CATEGORIES)
    assert {i["course"] for i in items} <= set(TAMRA_COURSES)
    assert len({i["id"] for i in items}) == 20  # id 가 겹치지 않음


def test_사진은_자유_이용_라이선스만_쓴다():
    for item in tamra.load_samples():
        assert item["image"]["license"] in ("CC0", "Public domain"), item["id"]
        # 커먼즈가 주는 줄인 사진 주소 (upload. 또는 thumb. wikimedia.org)
        assert item["image"]["url"].split("/")[2].endswith(".wikimedia.org"), item["id"]
        assert item["image"]["source_url"].startswith("https://commons.wikimedia.org/wiki/File:")


def test_신화만_공공데이터_출처이고_나머지는_샘플이다():
    for item in tamra.load_samples():
        expected = "public-data" if item["category"] == "myth" else "sample"
        assert item["source"]["type"] == expected, item["id"]


def test_이름과_요약은_세_언어가_모두_있다():
    for item in tamra.load_samples():
        for field in ("name", "summary"):
            assert all(item[field][lang].strip() for lang in ("ko", "en", "zh")), (item["id"], field)


# ---------- 모양 바꾸기 ----------
def test_위치는_두_칸으로_펼쳤다가_다시_묶는다():
    place = next(i for i in tamra.load_samples() if i["location"])
    row = tamra.to_row(place, 0)
    assert (row["lat"], row["lng"]) == (place["location"]["lat"], place["location"]["lng"])
    assert tamra.from_row(row)["location"] == place["location"]


def test_위치가_없으면_null():
    myth = next(i for i in tamra.load_samples() if not i["location"])
    assert tamra.from_row(tamra.to_row(myth, 0))["location"] is None


def test_순서는_신화_전통주_음식_장소():
    rows = [tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())]
    ordered = [r["category"] for r in sorted(rows, key=lambda r: r["sort_no"])]
    assert ordered == sorted(ordered, key=TAMRA_CATEGORIES.index)


# ---------- 주소 ----------
def test_목록은_20건과_안내문을_준다(client, loaded):
    body = client.get("/tamra/items").json()
    assert body["total"] == 20 and len(body["items"]) == 20
    assert body["notice"] == tamra.NOTICE
    assert body["items"][0]["category"] == "myth"


def test_분류와_코스로_거른다(client, loaded):
    spirits = client.get("/tamra/items", params={"category": "spirit"}).json()
    assert spirits["total"] == 4 and all(i["category"] == "spirit" for i in spirits["items"])
    both = client.get("/tamra/items", params={"category": "myth", "course": "seolmundae"}).json()
    assert both["total"] >= 1 and all(i["course"] == "seolmundae" for i in both["items"])


def test_모르는_분류는_422(client, loaded):
    assert client.get("/tamra/items", params={"category": "beer"}).status_code == 422
    assert client.get("/tamra/items", params={"course": "hallasan"}).status_code == 422


def test_한_건과_없는_id(client, loaded):
    item = client.get("/tamra/items/spirit-omegi").json()
    assert item["name"]["ko"] == "오메기술"
    missing = client.get("/tamra/items/nope")
    assert missing.status_code == 404
    assert missing.json()["detail"] == "TAMRA 항목을 찾을 수 없습니다."


def test_DB가_비어_있으면_빈_목록(client):
    assert client.get("/tamra/items").json() == {"notice": tamra.NOTICE, "total": 0, "items": []}


def test_다시_넣어도_늘어나지_않는다(loaded):
    rows = [tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())]
    loaded.upsert_tamra_items(rows)
    assert len(loaded.list_tamra_items()) == 20
