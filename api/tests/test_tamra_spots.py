"""여행지(spots) → TAMRA 아카이브 모양 (services/tamra_spots.py) 와 /tamra/items 합치기."""

import pytest

from services import tamra
from services import tamra_spots as ts


@pytest.fixture
def loaded(repo):
    repo.upsert_tamra_items([tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())])
    return repo

SPOT = {"id": 7, "title": "성산일출봉", "category": "관광지", "lat": 33.45, "lng": 126.94, "indoor": False,
        "theme_tags": ["바다", "오름"], "one_liner": "바다 위 분화구", "overview": "긴 소개",
        "image_url": "https://x/p.jpg", "image_credit": "Korea.net · CC BY-SA 2.0 · Wikimedia Commons",
        "image_source_url": "https://commons/p", "source": "sample", "hidden": False}


def spot(**changes):
    return {**SPOT, **changes}


def test_여행지_한_곳을_아카이브_모양으로():
    item = ts.from_spot(SPOT)
    assert item["id"] == "spot-7" and item["category"] == "place" and item["course"] == "yeongdeung"
    assert item["name"] == {"ko": "성산일출봉", "en": "성산일출봉", "zh": "성산일출봉"}   # 한국어뿐이라 세 칸 모두
    assert item["summary"]["ko"] == "바다 위 분화구" and item["location"] == {"lat": 33.45, "lng": 126.94}
    assert item["image"] == {"url": "https://x/p.jpg", "shows": "성산일출봉", "author": "Korea.net",
                             "license": "CC BY-SA 2.0", "source_url": "https://commons/p"}
    assert item["source"]["type"] == "sample" and item["guide"] == [] and item["related"] == []


def test_음식점과_추천_식당은_food_자청비():
    for category in ["음식점", "한식", "카페"]:
        item = ts.from_spot(spot(category=category, theme_tags=[]))
        assert (item["category"], item["course"]) == ("food", "jacheongbi")


def test_코스는_테마로_정하고_기본은_설문대할망():
    assert ts.course_of(spot(theme_tags=["시장"])) == "jacheongbi"
    assert ts.course_of(spot(theme_tags=["폭포"])) == "yeongdeung"
    assert ts.course_of(spot(theme_tags=["오름", "숲"])) == "seolmundae"
    assert ts.course_of(spot(theme_tags=[])) == "seolmundae"


def test_날씨는_실내_바다_실외로():
    assert ts.weather_of(spot(indoor=True, theme_tags=["박물관"])) == ["rain"]
    assert ts.weather_of(spot(indoor=False, theme_tags=["바다"])) == ["wind", "clear"]
    assert ts.weather_of(spot(indoor=False, theme_tags=["숲"])) == ["clear"]


def test_요약_사진_출처의_빈칸():
    long = "가" * 200
    assert ts.summary_of(spot(one_liner="", overview=long)).endswith("…")
    assert len(ts.summary_of(spot(one_liner="", overview=long))) == ts.SUMMARY_MAX + 1
    assert ts.image_of(spot(image_url=None)) is None
    bare = ts.image_of(spot(image_credit=None, image_source_url=None))
    assert (bare["author"], bare["license"], bare["source_url"]) == ("출처 미상", "출처 표시", "https://x/p.jpg")
    assert ts.from_spot(spot(source="tourapi"))["source"]["type"] == "public-data"
    assert ts.from_spot(spot(lat=None))["location"] is None


def test_샘플과_이름이_같은_여행지는_뺀다():
    spots = [spot(id=1, title="성산일출봉"), spot(id=2, title="제주 돌문화공원"), spot(id=3, title="만장굴")]
    kept = ts.archive_items([], spots, sample_names=["성산일출봉", "제주돌문화공원"])
    assert [i["id"] for i in kept] == ["spot-3"]   # 띄어쓰기가 달라도 같은 곳


def test_spot_id_읽기():
    assert ts.spot_id("spot-12") == 12
    assert ts.spot_id("spot-x") is None and ts.spot_id("myth-seolmundae") is None


def test_편의_시설은_빼고_조건으로_거른다():
    spots = [spot(id=1), spot(id=2, category="약국"), spot(id=3, category="음식점", theme_tags=[])]
    assert [i["id"] for i in ts.archive_items([], spots)] == ["spot-1", "spot-3"]
    assert [i["id"] for i in ts.archive_items([], spots, category="food")] == ["spot-3"]
    assert [i["id"] for i in ts.archive_items([], spots, course="yeongdeung", weather="wind")] == ["spot-1"]
    assert ts.archive_items([{"id": "s"}], spots, category="myth") == [{"id": "s"}]   # 샘플은 이미 걸러져 옴


# ---------- 주소 ----------
def test_주소_목록에_여행지가_붙고_사진은_절대_주소(client, repo):
    items = client.get("/tamra/items", params={"category": "place"}).json()["items"]
    spots = [i for i in items if i["id"].startswith("spot-")]
    assert spots and all(i["category"] == "place" for i in spots)
    photos = [i["image"]["url"] for i in spots if i["image"]]
    assert photos and all(u.startswith("http") for u in photos)


def test_숨긴_여행지는_목록에도_한_건에도_없다(client, repo):
    repo.spots[0]["hidden"] = True
    hidden = f"spot-{repo.spots[0]['id']}"
    assert hidden not in {i["id"] for i in client.get("/tamra/items").json()["items"]}
    assert client.get(f"/tamra/items/{hidden}").status_code == 404


def test_주소_목록에_샘플과_같은_이름은_한_번만(client, loaded):
    names = [i["name"]["ko"] for i in client.get("/tamra/items").json()["items"]]
    assert "성산일출봉" in names and len(names) == len(set(names))


def test_여행지_한_건과_없는_번호(client, repo):
    first = repo.spots[1]
    body = client.get(f"/tamra/items/spot-{first['id']}").json()
    assert body["name"]["ko"] == first["title"]
    assert client.get("/tamra/items/spot-99999").status_code == 404


# ---------- 번역(spot_translations) ----------
def test_번역이_있으면_영어_번체_칸을_채운다():
    tr = {"en": {"title": "Seongsan Ilchulbong", "one_liner": "A crater rising from the sea"},
          "zh": {"title": "城山日出峰", "one_liner": "海上的火山口"}}
    item = ts.from_spot(SPOT, tr)
    assert item["name"] == {"ko": "성산일출봉", "en": "Seongsan Ilchulbong", "zh": "城山日出峰"}
    assert item["summary"] == {"ko": "바다 위 분화구", "en": "A crater rising from the sea", "zh": "海上的火山口"}


def test_번역이_일부만_있으면_빈_칸은_한국어로():
    tr = {"en": {"title": "Seongsan Ilchulbong", "one_liner": ""}}   # 영어 이름만, 요약 · 번체는 없음
    item = ts.from_spot(SPOT, tr)
    assert item["name"] == {"ko": "성산일출봉", "en": "Seongsan Ilchulbong", "zh": "성산일출봉"}
    assert item["summary"] == {"ko": "바다 위 분화구", "en": "바다 위 분화구", "zh": "바다 위 분화구"}


def test_load_translations는_여행지_번호_언어_순으로_묶는다(repo):
    repo.upsert_spot_translations([
        {"spot_id": 7, "lang": "en", "title": "A", "one_liner": "a"},
        {"spot_id": 7, "lang": "zh", "title": "甲", "one_liner": "乙"},
        {"spot_id": 9, "lang": "en", "title": "B", "one_liner": ""},
    ])
    got = ts.load_translations(repo)
    assert got[7]["zh"] == {"title": "甲", "one_liner": "乙"} and got[9]["en"]["title"] == "B"


def test_번역_표를_못_읽어도_빈_값을_주고_죽지_않는다():
    class Broken:
        def list_spot_translations(self):
            raise RuntimeError("relation spot_translations does not exist")
    assert ts.load_translations(Broken()) == {}


def test_archive_items가_번역을_여행지_번호로_찾아_붙인다():
    spots = [spot(id=1, title="만장굴"), spot(id=2, title="정방폭포")]
    items = ts.archive_items([], spots, translations={2: {"en": {"title": "Jeongbang Falls", "one_liner": "x"}}})
    assert items[0]["name"]["en"] == "만장굴" and items[1]["name"]["en"] == "Jeongbang Falls"
