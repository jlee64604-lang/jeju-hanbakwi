"""관리자 AI 번역 제안 — 번역이 없는 여행지만 AI 에게 보내고, 규칙을 어긴 줄은 버리고, 저장 · 되돌리기는 기존 apply · undo 를 씁니다."""

import json

import pytest

import main
from config import settings
from services import admin_ai, admin_translate, gemini, tamra_spots
from tests.conftest import ADMIN, ALICE

USED = {"ai_calls": 1, "tokens_in": 100, "tokens_out": 50, "tokens_total": 150}


@pytest.fixture
def fake_ai(monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    state = {"answer": None, "calls": []}

    def ask(prompt):
        state["calls"].append(prompt)
        if isinstance(state["answer"], Exception):
            raise state["answer"]
        return json.dumps(state["answer"], ensure_ascii=False), USED

    main.app.dependency_overrides[admin_translate.get_asker] = lambda: ask
    yield state
    main.app.dependency_overrides.pop(admin_translate.get_asker, None)


def archive_spots(repo):
    return [s for s in repo.spots if s["category"] in tamra_spots.SPOT_CATEGORIES and not s.get("hidden")]


def item(spot_id, title="Name", one_liner="Line"):
    return {"spot_id": spot_id, "title": title, "one_liner": one_liner}


def post(client, lang="en"):
    return client.post("/admin/ai/translate/propose", json={"lang": lang})


# ---------------------------------------------------------------- 권한

def test_관리자가_아니면_403_로그인_안_하면_401(client, login, fake_ai):
    assert post(client).status_code == 401
    login(ALICE)
    assert post(client).status_code == 403


def test_AI_키가_없으면_503(client, login):
    login(ADMIN)
    assert post(client).status_code == 503


def test_지원하지_않는_언어는_422(client, login, fake_ai):
    login(ADMIN)
    assert post(client, "fr").status_code == 422


# ---------------------------------------------------------------- 제안

def test_번역이_없는_여행지만_보내고_DB는_그대로(client, login, fake_ai, repo):
    login(ADMIN)
    spots = archive_spots(repo)
    first, rest = spots[0], spots[1:]
    repo.upsert_spot_translations([{"spot_id": s["id"], "lang": "en", "title": "done", "one_liner": "done"} for s in rest])
    fake_ai["answer"] = {"summary": "1곳", "translations": [item(first["id"], "Seongsan", "A crater")]}
    before = [dict(s) for s in repo.spots]
    body = post(client).json()
    assert body["checked"] == 1 and len(fake_ai["calls"]) == 1
    assert [p["field"] for p in body["proposals"]] == ["title.en", "one_liner.en"]
    assert body["proposals"][0]["before"] == "" and body["proposals"][0]["after"] == "Seongsan"
    assert repo.spots == before and len(repo.spot_translations) == len(rest)   # 아무것도 저장 안 됨


def test_숨긴_곳과_편의시설은_보내지_않는다(client, login, fake_ai, repo):
    login(ADMIN)
    hidden = archive_spots(repo)[0]
    hidden["hidden"] = True
    side = next((s for s in repo.spots if s["category"] not in tamra_spots.SPOT_CATEGORIES), None)
    fake_ai["answer"] = {"summary": "", "translations": []}
    post(client)
    prompt = fake_ai["calls"][0]
    assert f'"id": {hidden["id"]},' not in prompt
    if side:
        assert f'"id": {side["id"]},' not in prompt


def test_한_번에_30곳까지만_보낸다(client, login, fake_ai, repo):
    login(ADMIN)
    fake_ai["answer"] = {"summary": "", "translations": []}
    assert len(archive_spots(repo)) > 30
    assert post(client).json()["checked"] == 30


def test_한글이_남았거나_너무_길거나_비어_있으면_그_줄만_버린다(client, login, fake_ai, repo):
    login(ADMIN)
    a, b, c, d = archive_spots(repo)[:4]
    fake_ai["answer"] = {"summary": "4곳", "translations": [
        item(a["id"], "Good Name", "Good line"),
        item(b["id"], "한글 이름", "Good line"),          # 이름에 한글 → 이름만 버림
        item(c["id"], "x" * 81, "Good line"),            # 이름이 80자 초과 → 이름만 버림
        item(d["id"], "Name D", ""),                     # 요약이 빔 → 요약만 버림
        item(99999, "Ghost", "Ghost"),                   # 없는 여행지 → 무시
    ]}
    body = post(client).json()
    got = {(p["spot_id"], p["field"]) for p in body["proposals"]}
    assert got == {(a["id"], "title.en"), (a["id"], "one_liner.en"), (b["id"], "one_liner.en"),
                   (c["id"], "one_liner.en"), (d["id"], "title.en")}
    assert body["dropped"] >= 3


def test_AI_서버_오류는_502(client, login, fake_ai):
    login(ADMIN)
    fake_ai["answer"] = gemini.GeminiError(gemini.empty_usage())
    assert post(client).status_code == 502


def test_모두_번역되어_있으면_AI를_부르지_않는다(client, login, fake_ai, repo):
    login(ADMIN)
    repo.upsert_spot_translations([{"spot_id": s["id"], "lang": "zh", "title": "名", "one_liner": "句"} for s in archive_spots(repo)])
    body = post(client, "zh").json()
    assert body["checked"] == 0 and body["proposals"] == [] and fake_ai["calls"] == []


# ---------------------------------------------------------------- 저장 · 되돌리기(기존 apply · undo)

def line(spot, field, after, before=""):
    return {"spot_id": spot["id"], "field": field, "before": before, "after": after}


def test_승인한_번역만_저장되고_아카이브에_나온다(client, login, repo):
    login(ADMIN)
    s = archive_spots(repo)[0]
    res = client.post("/admin/ai/apply", json={"command": "번역", "changes": [line(s, "title.en", "Seongsan"), line(s, "one_liner.zh", "海上的火山口")]})
    assert res.status_code == 200 and len(res.json()["applied"]) == 2
    rows = {(r["spot_id"], r["lang"]): r for r in repo.spot_translations}
    assert rows[(s["id"], "en")]["title"] == "Seongsan" and rows[(s["id"], "zh")]["one_liner"] == "海上的火山口"
    got = tamra_spots.from_spot(s, tamra_spots.load_translations(repo).get(s["id"]))
    assert got["name"]["en"] == "Seongsan" and got["name"]["zh"] == s["title"] and got["summary"]["zh"] == "海上的火山口"


def test_되돌리면_번역이_사라져_한국어로_돌아간다(client, login, repo):
    login(ADMIN)
    s = archive_spots(repo)[0]
    edit_id = client.post("/admin/ai/apply", json={"changes": [line(s, "title.en", "Seongsan")]}).json()["edit_id"]
    undone = client.post(f"/admin/ai/edits/{edit_id}/undo").json()
    assert len(undone["restored"]) == 1 and undone["conflicts"] == []
    got = tamra_spots.from_spot(s, tamra_spots.load_translations(repo).get(s["id"]))
    assert got["name"]["en"] == s["title"]


def test_그사이_번역이_바뀐_줄은_덮어쓰지_않고_충돌로(client, login, repo):
    login(ADMIN)
    s = archive_spots(repo)[0]
    repo.upsert_spot_translations([{"spot_id": s["id"], "lang": "en", "title": "Someone Else", "one_liner": ""}])
    res = client.post("/admin/ai/apply", json={"changes": [line(s, "title.en", "Mine", before="")]}).json()
    assert res["applied"] == [] and len(res["conflicts"]) == 1 and res["edit_id"] is None
    assert next(r for r in repo.spot_translations if r["spot_id"] == s["id"])["title"] == "Someone Else"


@pytest.mark.parametrize("field,after", [("title.en", "한글"), ("title.en", " "), ("one_liner.zh", "x" * 121), ("title.zh", "x" * 81)])
def test_규칙에_어긋난_번역은_저장_422(client, login, repo, field, after):
    login(ADMIN)
    s = archive_spots(repo)[0]
    assert client.post("/admin/ai/apply", json={"changes": [line(s, field, after)]}).status_code == 422
