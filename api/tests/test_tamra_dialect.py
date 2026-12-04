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
