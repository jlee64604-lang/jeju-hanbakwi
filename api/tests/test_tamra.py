"""TAMRA JEJU 샘플: 샘플 파일 · 모양 바꾸기(services/tamra.py) · 주소(/tamra/items)."""

import pytest

from constants import TAMRA_CATEGORIES, TAMRA_COURSES, TAMRA_GUIDE, TAMRA_WEATHER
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


def test_날씨와_안내는_정해진_값만_쓴다():
    for item in tamra.load_samples():
        assert item["weather"] and set(item["weather"]) <= set(TAMRA_WEATHER), item["id"]
        assert set(item["guide"]) <= set(TAMRA_GUIDE), item["id"]


def test_음주_안내는_전통주와_음식에만_있다():
    for item in tamra.load_samples():
        if item["category"] in ("spirit", "food"):
            assert item["guide"], item["id"]  # 양조장 · 식당 카드에는 꼭 하나 이상
        else:
            assert item["guide"] == [], item["id"]


def test_함께_보기는_있는_다른_항목만_가리킨다():
    items = tamra.load_samples()
    ids = {i["id"] for i in items}
    for item in items:
        assert item["related"], item["id"]
        assert set(item["related"]) <= ids, item["id"]
        assert item["id"] not in item["related"], item["id"]


def test_화면이_말한_예시가_데이터에_있다():
    """비 오는 날 = 실내 양조장 · 몸국, 바람 부는 날 = 영등할망, 몸국 → 오메기술."""
    by_id = {i["id"]: i for i in tamra.load_samples()}
    assert "rain" in by_id["food-momguk"]["weather"] and "rain" in by_id["spirit-omegi"]["weather"]
    assert "wind" in by_id["myth-yeongdeung"]["weather"]
    assert "spirit-omegi" in by_id["food-momguk"]["related"]


# ---------- 모양 바꾸기 ----------
def test_위치는_두_칸으로_펼쳤다가_다시_묶는다():
    place = next(i for i in tamra.load_samples() if i["location"])
    row = tamra.to_row(place, 0)
    assert (row["lat"], row["lng"]) == (place["location"]["lat"], place["location"]["lng"])
    assert tamra.from_row(row)["location"] == place["location"]


def test_위치가_없으면_null():
    myth = next(i for i in tamra.load_samples() if not i["location"])
    assert tamra.from_row(tamra.to_row(myth, 0))["location"] is None


def test_날씨_안내_함께보기는_그대로_오간다():
    omegi = next(i for i in tamra.load_samples() if i["id"] == "spirit-omegi")
    out = tamra.from_row(tamra.to_row(omegi, 0))
    assert (out["weather"], out["guide"], out["related"]) == (omegi["weather"], omegi["guide"], omegi["related"])


def test_006_전의_DB_줄이면_빈_목록():
    """새 칸이 아직 없는 DB 에서 읽어도 서버가 죽지 않습니다."""
    row = tamra.to_row(tamra.load_samples()[0], 0)
    for key in ("weather", "guide", "related"):
        row.pop(key)
    out = tamra.from_row(row)
    assert (out["weather"], out["guide"], out["related"]) == ([], [], [])


def test_순서는_신화_전통주_음식_장소():
    rows = [tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())]
    ordered = [r["category"] for r in sorted(rows, key=lambda r: r["sort_no"])]
    assert ordered == sorted(ordered, key=TAMRA_CATEGORIES.index)


# ---------- 주소 ----------
def test_목록은_샘플_20건_뒤에_여행지를_준다(client, loaded):
    body = client.get("/tamra/items").json()
    ids = [i["id"] for i in body["items"]]
    assert body["total"] == len(ids) > 20
    assert body["notice"] == tamra.NOTICE
    assert body["items"][0]["category"] == "myth"
    assert not any(i.startswith("spot-") for i in ids[:20]) and all(i.startswith("spot-") for i in ids[20:])


def test_분류와_코스로_거른다(client, loaded):
    spirits = client.get("/tamra/items", params={"category": "spirit"}).json()
    assert spirits["total"] == 4 and all(i["category"] == "spirit" for i in spirits["items"])
    both = client.get("/tamra/items", params={"category": "myth", "course": "seolmundae"}).json()
    assert both["total"] >= 1 and all(i["course"] == "seolmundae" for i in both["items"])


def test_날씨로_거른다(client, loaded):
    rain = client.get("/tamra/items", params={"weather": "rain"}).json()
    assert rain["total"] >= 1 and all("rain" in i["weather"] for i in rain["items"])
    assert "food-momguk" in {i["id"] for i in rain["items"]}
    wind_myth = client.get("/tamra/items", params={"weather": "wind", "category": "myth"}).json()
    assert [i["id"] for i in wind_myth["items"]] == ["myth-yeongdeung"]


def test_응답에_날씨_안내_함께보기가_있다(client, loaded):
    item = client.get("/tamra/items/spirit-omegi").json()
    assert item["guide"] == ["transit", "delivery", "corkage"]
    assert "food-momguk" in item["related"] and "rain" in item["weather"]


def test_모르는_분류는_422(client, loaded):
    assert client.get("/tamra/items", params={"category": "beer"}).status_code == 422
    assert client.get("/tamra/items", params={"course": "hallasan"}).status_code == 422
    assert client.get("/tamra/items", params={"weather": "snow"}).status_code == 422


def test_한_건과_없는_id(client, loaded):
    item = client.get("/tamra/items/spirit-omegi").json()
    assert item["name"]["ko"] == "오메기술"
    missing = client.get("/tamra/items/nope")
    assert missing.status_code == 404
    assert missing.json()["detail"] == "TAMRA 항목을 찾을 수 없습니다."


def test_DB가_비어_있으면_빈_목록(client, repo):
    repo.spots = []   # 샘플도 여행지도 없음
    assert client.get("/tamra/items").json() == {"notice": tamra.NOTICE, "total": 0, "items": []}


def test_다시_넣어도_늘어나지_않는다(loaded):
    rows = [tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())]
    loaded.upsert_tamra_items(rows)
    assert len(loaded.list_tamra_items()) == 20


# ---------- 여행지 번역(주소) ----------
def test_번역을_저장하면_목록과_한_건에_영어_번체로_나온다(client, loaded, repo):
    # 샘플과 이름이 같은 여행지는 목록에서 빠지므로, 실제로 목록에 나온 첫 여행지를 골라 씁니다.
    first_id = next(i["id"] for i in client.get("/tamra/items").json()["items"] if i["id"].startswith("spot-"))
    first_spot = next(s for s in repo.spots if f"spot-{s['id']}" == first_id)
    repo.upsert_spot_translations([{"spot_id": first_spot["id"], "lang": "en", "title": "Translated Name", "one_liner": "Translated line"}])
    items = client.get("/tamra/items").json()["items"]
    mine = next(i for i in items if i["id"] == f"spot-{first_spot['id']}")
    assert mine["name"]["en"] == "Translated Name" and mine["summary"]["en"] == "Translated line"
    assert mine["name"]["zh"] == first_spot["title"] and mine["name"]["ko"] == first_spot["title"]   # 번체는 없어 한국어
    one = client.get(f"/tamra/items/spot-{first_spot['id']}").json()
    assert one["name"]["en"] == "Translated Name"


def test_번역_표가_없어도_목록은_한국어로_나온다(client, loaded, repo, monkeypatch):
    def broken():
        raise RuntimeError("relation spot_translations does not exist")
    monkeypatch.setattr(repo, "list_spot_translations", broken)
    res = client.get("/tamra/items")
    assert res.status_code == 200 and res.json()["total"] > 20
