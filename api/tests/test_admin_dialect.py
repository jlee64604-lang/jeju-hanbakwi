"""관리자 제주어 사전 — 추가 · 수정 · 숨김 · 복구, 출처 필수, 공개 사전 반영, 표가 없으면 파일로."""

import pytest

from services import tamra_dialect
from tests.conftest import ADMIN, ALICE

SRC = [{"name": "제주특별자치도 제주어사전", "url": "https://www.jeju.go.kr/culture/dialect.htm"}]
NEW = {"word": "혼저옵서예", "category": "인사", "standard": "어서 오십시오", "explain": "반갑게 맞는 인사.", "sources": SRC, "verified": True}


@pytest.fixture
def seeded(repo):
    """JSON 의 낱말을 DB 표처럼 넣은 상태(11번 SQL 이 하는 일)."""
    import json
    data = json.loads(tamra_dialect.DATA_FILE.read_text(encoding="utf-8"))
    for n, item in enumerate(data["items"], 1):
        repo.add_dialect({"id": item["id"], "word": item["word"], "category": item["category"], "standard": item["standard"],
                          "explain": item["explain"], "en": item.get("en", ""), "also": item.get("also", []),
                          "sources": item["sources"], "verified": bool(item.get("verified")), "note": item.get("note", ""), "sort_no": n})
    return repo


def public_ids(client):
    return [i["id"] for i in client.get("/tamra/dialect").json()["items"]]


def test_관리자가_아니면_401_403(client, login, seeded):
    assert client.get("/admin/dialect").status_code == 401
    login(ALICE)
    assert client.get("/admin/dialect").status_code == 403
    assert client.post("/admin/dialect", json=NEW).status_code == 403
    assert client.patch("/admin/dialect/x", json={"hidden": True}).status_code == 403


def test_목록은_숨긴_것도_보여_주고_note_가_있다(client, login, seeded):
    login(ADMIN)
    body = client.get("/admin/dialect").json()
    assert body["total"] == len(body["items"]) > 0
    assert {"verified", "hidden", "note"} <= set(body["items"][0])
    assert "note" not in client.get("/tamra/dialect").json()["items"][0]


def test_추가하면_공개_사전_맨_뒤에_나온다(client, login, seeded):
    login(ADMIN)
    r = client.post("/admin/dialect", json=NEW)
    assert r.status_code == 201
    created = r.json()
    assert created["id"].startswith("d-") and created["hidden"] is False
    assert public_ids(client)[-1] == created["id"]


def test_확인_안_한_낱말은_공개_안_됨(client, login, seeded):
    login(ADMIN)
    created = client.post("/admin/dialect", json={**NEW, "verified": False}).json()
    assert created["id"] not in public_ids(client)
    assert client.patch(f"/admin/dialect/{created['id']}", json={"verified": True}).status_code == 200
    assert created["id"] in public_ids(client)


@pytest.mark.parametrize("bad", [
    {"sources": []},
    {"sources": [{"name": "x", "url": "javascript:alert(1)"}]},
    {"word": ""},
])
def test_출처가_없거나_주소가_이상하면_422(client, login, seeded, bad):
    login(ADMIN)
    assert client.post("/admin/dialect", json={**NEW, **bad}).status_code == 422


def test_숨기면_공개에서_빠지고_복구하면_돌아온다(client, login, seeded):
    login(ADMIN)
    target = public_ids(client)[0]
    assert client.patch(f"/admin/dialect/{target}", json={"hidden": True}).json()["hidden"] is True
    assert target not in public_ids(client)
    assert client.get("/admin/dialect?hidden=true").json()["total"] == 1
    client.patch(f"/admin/dialect/{target}", json={"hidden": False})
    assert target in public_ids(client)


def test_수정_오류들(client, login, seeded):
    login(ADMIN)
    target = public_ids(client)[0]
    assert client.patch(f"/admin/dialect/{target}", json={}).status_code == 400
    assert client.patch(f"/admin/dialect/{target}", json={"word": None}).status_code == 422
    assert client.patch(f"/admin/dialect/{target}", json={"sources": []}).status_code == 422
    assert client.patch("/admin/dialect/없음", json={"hidden": True}).status_code == 404
    assert client.patch(f"/admin/dialect/{target}", json={"standard": "고친 풀이"}).json()["standard"] == "고친 풀이"


def test_표가_비었거나_없으면_파일을_읽는다(client, repo):
    from_file = tamra_dialect.load()["items"]
    assert [i["id"] for i in client.get("/tamra/dialect").json()["items"]] == [i["id"] for i in from_file]   # 비었을 때
    repo.dialect_down = True                                                                                   # 표가 없을 때
    assert client.get("/tamra/dialect").json()["total"] == len(from_file)
