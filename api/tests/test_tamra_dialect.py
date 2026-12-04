"""제주어 사전(GET /tamra/dialect)과 자료 파일의 약속."""

import json

from services import tamra_dialect


def test_dialect_is_public(client):
    body = client.get("/tamra/dialect").json()
    assert body["total"] == len(body["items"]) >= 20
    assert body["notice"] and body["checked"]


def test_every_item_has_a_source_link(client):
    for item in client.get("/tamra/dialect").json()["items"]:
        assert item["sources"], item["word"]
        for src in item["sources"]:
            assert src["name"] and src["url"].startswith("https://"), item["word"]


def test_ids_are_unique(client):
    ids = [i["id"] for i in client.get("/tamra/dialect").json()["items"]]
    assert len(ids) == len(set(ids))


def test_items_have_meaning_in_korean_and_english(client):
    for item in client.get("/tamra/dialect").json()["items"]:
        assert item["word"] and item["standard"] and item["explain"] and item["en"], item["word"]


def test_internal_notes_and_unverified_are_not_exposed(client):
    body = client.get("/tamra/dialect").json()
    assert "candidates" not in body
    assert all("note" not in i and "verified" not in i for i in body["items"])


def test_unverified_items_are_dropped(monkeypatch, tmp_path):
    f = tmp_path / "d.json"
    ok = {"id": "a", "word": "가", "category": "x", "standard": "s", "explain": "e", "en": "n", "verified": True,
          "sources": [{"name": "n", "url": "https://x"}]}
    f.write_text(json.dumps({"notice": "n", "checked": "c", "items": [ok, {**ok, "id": "b", "verified": False}, {**ok, "id": "c", "sources": []}]}), encoding="utf-8")
    monkeypatch.setattr(tamra_dialect, "DATA_FILE", f)
    assert [i["id"] for i in tamra_dialect.load()["items"]] == ["a"]


# ───────── 여행 제주어 추천: GET /tamra/dialect/travel ─────────
def test_travel_is_public_and_counts(client):
    body = client.get("/tamra/dialect/travel").json()
    assert body["total"] == len(body["items"]) >= 10
    assert body["notice"] and body["checked"]


def test_travel_items_are_verified_with_sources_and_three_languages(client):
    for item in client.get("/tamra/dialect/travel").json()["items"]:
        assert item["jeju"] and item["standard"] and item["situation"] and item["en"] and item["zh"], item["id"]
        assert item["kind"] in ("sentence", "word") and item["sources"], item["id"]
        for src in item["sources"]:
            assert src["name"] and src["url"].startswith("https://"), item["id"]


def test_travel_hides_unverified_and_internal_fields(client):
    body = client.get("/tamra/dialect/travel").json()
    jeju = {i["jeju"] for i in body["items"]}
    assert "고맙수다" not in jeju and "하영" not in jeju   # 출처로 확인 못 한 항목은 안 나간다
    for item in body["items"]:
        assert "verified" not in item and "note" not in item


def test_travel_ids_unique_and_categories_known(client):
    items = client.get("/tamra/dialect/travel").json()["items"]
    assert len({i["id"] for i in items}) == len(items)
    known = {"인사", "식당·음식", "길·이동", "관광지", "감사·사과", "날씨·자연"}
    assert {i["category"] for i in items} <= known
