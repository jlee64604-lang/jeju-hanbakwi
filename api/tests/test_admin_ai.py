"""관리자 AI 명령 — 미리보기는 DB 를 바꾸지 않고, 승인한 줄만 저장되며, 되돌릴 수 있습니다."""

import json

import pytest

import main
from config import settings
from services import admin_ai, gemini
from tests.conftest import ADMIN, ALICE

USED = {"ai_calls": 1, "tokens_in": 100, "tokens_out": 50, "tokens_total": 150}


@pytest.fixture
def fake_ai(monkeypatch):
    """서버에 AI 키가 있는 것으로 치고, AI 대신 정해 둔 답을 돌려줍니다. calls 에 받은 글이 쌓입니다."""
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    state = {"answer": None, "calls": []}

    def ask(prompt):
        state["calls"].append(prompt)
        if isinstance(state["answer"], Exception):
            raise state["answer"]
        return json.dumps(state["answer"], ensure_ascii=False), USED

    main.app.dependency_overrides[admin_ai.get_asker] = lambda: ask
    yield state
    main.app.dependency_overrides.pop(admin_ai.get_asker, None)


def proposal(spot_id, field, after, reason="이유"):
    return {"spot_id": spot_id, "field": field, "after": after, "reason": reason}


# ---------------------------------------------------------------- 권한

def test_관리자가_아니면_403(client, login, fake_ai):
    login(ALICE)
    assert client.post("/admin/ai/propose", json={"command": "요약 채워 줘"}).status_code == 403
    assert client.post("/admin/ai/apply", json={"changes": [{"spot_id": 1, "field": "area", "before": "동부", "after": "서부"}]}).status_code == 403
    assert client.get("/admin/ai/edits").status_code == 403
    assert client.post("/admin/ai/edits/1/undo").status_code == 403


def test_로그인하지_않으면_401(client):
    assert client.post("/admin/ai/propose", json={"command": "요약 채워 줘"}).status_code == 401


def test_AI_키가_없으면_503(client, login):
    login(ADMIN)
    assert client.post("/admin/ai/propose", json={"command": "요약 채워 줘"}).status_code == 503


# ---------------------------------------------------------------- 미리보기

def test_미리보기는_검사를_통과한_줄만_돌려주고_DB_는_그대로(client, login, fake_ai, repo):
    login(ADMIN)
    before = [dict(s) for s in repo.spots]
    fake_ai["answer"] = {"summary": "3곳을 제안합니다.", "proposals": [
        proposal(3, "theme_tags", "체험, 아이와"),        # 통과
        proposal(1, "category", "문화시설"),               # 통과
        proposal(2, "indoor", "true"),                     # 통과
        proposal(2, "indoor", "false"),                    # 같은 곳 · 같은 칸 두 번 → 버림
        proposal(1, "title", "새 이름"),                    # 바꿀 수 없는 칸 → 버림
        proposal(4, "category", "놀이공원"),               # 선택지 밖 → 버림
        proposal(5, "area", repo.spots[4]["area"]),         # 지금 값과 같음 → 버림
        proposal(9999, "area", "서부"),                    # 없는 번호 → 버림
        proposal(6, "one_liner", "가" * 121),              # 너무 김 → 버림
        proposal(7, "theme_tags", "바다,우주"),            # 선택지 밖 태그 → 버림
    ]}
    res = client.post("/admin/ai/propose", json={"command": "분류 틀린 곳 찾아 줘"})
    assert res.status_code == 200
    body = res.json()
    assert body["summary"] == "3곳을 제안합니다."
    assert body["checked"] == 68
    assert body["dropped"] == 7
    assert [(p["spot_id"], p["field"]) for p in body["proposals"]] == [(3, "theme_tags"), (1, "category"), (2, "indoor")]
    first = body["proposals"][0]
    assert first == {"spot_id": 3, "title": "만장굴", "field": "theme_tags", "before": [], "after": ["체험", "아이와"], "reason": "이유"}
    assert body["proposals"][2]["before"] is False and body["proposals"][2]["after"] is True
    assert repo.spots == before                       # DB 는 바뀌지 않음
    assert "분류 틀린 곳 찾아 줘" in fake_ai["calls"][0]
    assert repo.ai_usage[-1]["user_id"] == ADMIN.id and repo.ai_usage[-1]["tokens_total"] == 150


def test_분류를_주면_그_분류만_AI_에게_보낸다(client, login, fake_ai, repo):
    login(ADMIN)
    fake_ai["answer"] = {"summary": "", "proposals": []}
    body = client.post("/admin/ai/propose", json={"command": "요약 채워 줘", "category": "음식점"}).json()
    count = sum(1 for s in repo.spots if s["category"] == "음식점")
    assert body["checked"] == count
    assert client.post("/admin/ai/propose", json={"command": "요약 채워 줘", "category": "없는분류"}).status_code == 422


def test_AI_가_답하지_못하면_502_사용량은_적는다(client, login, fake_ai, repo):
    login(ADMIN)
    fake_ai["answer"] = gemini.GeminiError({"ai_calls": 1, "tokens_in": 0, "tokens_out": 0, "tokens_total": 0})
    assert client.post("/admin/ai/propose", json={"command": "요약 채워 줘"}).status_code == 502
    assert repo.ai_usage[-1]["ai_calls"] == 1


def test_AI_답이_JSON_이_아니면_502(client, login, fake_ai):
    login(ADMIN)
    fake_ai["answer"] = "그냥 글"
    main.app.dependency_overrides[admin_ai.get_asker] = lambda: (lambda prompt: ("JSON 아님", USED))
    assert client.post("/admin/ai/propose", json={"command": "요약 채워 줘"}).status_code == 502


# ---------------------------------------------------------------- 저장 · 되돌리기

def test_승인한_줄만_저장하고_바뀐_곳은_충돌로_돌려준다(client, login, repo):
    login(ADMIN)
    repo.spots[1]["one_liner"] = "그사이 누가 고침"
    res = client.post("/admin/ai/apply", json={"command": "정리해 줘", "changes": [
        {"spot_id": 3, "field": "theme_tags", "before": [], "after": ["체험"]},
        {"spot_id": 3, "field": "indoor", "before": True, "after": False},
        {"spot_id": 2, "field": "one_liner", "before": "한라산 윗세오름까지 이어지는 탐방로입니다.", "after": "새 요약"},
    ]})
    assert res.status_code == 200
    body = res.json()
    assert [(c["spot_id"], c["field"]) for c in body["applied"]] == [(3, "theme_tags"), (3, "indoor")]
    assert [(c["spot_id"], c["field"]) for c in body["conflicts"]] == [(2, "one_liner")]
    assert repo.spots[2]["theme_tags"] == ["체험"] and repo.spots[2]["indoor"] is False
    assert repo.spots[1]["one_liner"] == "그사이 누가 고침"      # 덮어쓰지 않음
    edit = repo.ai_edits[0]
    assert body["edit_id"] == edit["id"] and edit["admin_email"] == ADMIN.email and edit["command"] == "정리해 줘"


def test_저장할_때도_값을_다시_검사한다(client, login, repo):
    login(ADMIN)
    bad = [
        {"spot_id": 1, "field": "category", "before": "관광지", "after": "놀이공원"},
        {"spot_id": 1, "field": "hidden", "before": False, "after": True},
    ]
    for change in bad:
        assert client.post("/admin/ai/apply", json={"changes": [change]}).status_code == 422
    twice = {"spot_id": 1, "field": "area", "before": "동부", "after": "서부"}
    assert client.post("/admin/ai/apply", json={"changes": [twice, twice]}).status_code == 422
    assert repo.spots[0]["category"] == "관광지" and repo.spots[0]["area"] == "동부"


def test_기록을_남기지_못하면_여행지도_바꾸지_않는다(client, login, repo, monkeypatch):
    """기록 표가 아직 없거나 DB 가 실패하면, 되돌릴 수 없는 수정이 생기지 않게 아무것도 고치지 않습니다."""
    login(ADMIN)

    def broken(row):
        raise RuntimeError("표 없음")

    monkeypatch.setattr(repo, "add_ai_edit", broken)
    with pytest.raises(RuntimeError):
        client.post("/admin/ai/apply", json={"changes": [{"spot_id": 1, "field": "area", "before": "동부", "after": "서부"}]})
    assert repo.spots[0]["area"] == "동부"


def test_모두_충돌이면_기록을_남기지_않는다(client, login, repo):
    login(ADMIN)
    body = client.post("/admin/ai/apply", json={"changes": [{"spot_id": 1, "field": "area", "before": "서부", "after": "제주시"}]}).json()
    assert body["edit_id"] is None and len(body["conflicts"]) == 1 and repo.ai_edits == []


def test_되돌리기는_그_뒤에_또_고친_칸은_건드리지_않는다(client, login, repo):
    login(ADMIN)
    edit_id = client.post("/admin/ai/apply", json={"changes": [
        {"spot_id": 1, "field": "area", "before": "동부", "after": "서부"},
        {"spot_id": 3, "field": "theme_tags", "before": [], "after": ["체험"]},
    ]}).json()["edit_id"]
    repo.spots[2]["theme_tags"] = ["체험", "아이와"]       # 저장 뒤 관리자가 손으로 또 고침

    history = client.get("/admin/ai/edits").json()["items"]
    assert history[0]["id"] == edit_id and history[0]["undone_at"] is None and len(history[0]["changes"]) == 2

    res = client.post(f"/admin/ai/edits/{edit_id}/undo")
    assert res.status_code == 200
    body = res.json()
    assert [c["spot_id"] for c in body["restored"]] == [1]
    assert [c["spot_id"] for c in body["conflicts"]] == [3]
    assert repo.spots[0]["area"] == "동부"
    assert repo.spots[2]["theme_tags"] == ["체험", "아이와"]
    assert client.get("/admin/ai/edits").json()["items"][0]["undone_at"] is not None

    assert client.post(f"/admin/ai/edits/{edit_id}/undo").status_code == 409
    assert client.post("/admin/ai/edits/999/undo").status_code == 404


# ---------------------------------------------------------------- 값 검사

def test_값_검사():
    assert admin_ai.clean_value("one_liner", "  바다  ") == "바다"
    assert admin_ai.clean_value("theme_tags", "바다, 바다, 사진,") == ["바다", "사진"]
    assert admin_ai.clean_value("theme_tags", "") == []
    assert admin_ai.clean_value("indoor", "true") is True
    for field, value in [("one_liner", ""), ("indoor", "예"), ("area", "부산"), ("theme_tags", "바다,숲,오름,폭포,카페,시장")]:
        with pytest.raises(admin_ai.BadChange):
            admin_ai.clean_value(field, value)
