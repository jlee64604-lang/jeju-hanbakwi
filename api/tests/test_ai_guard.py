"""AI 기능 공통 규칙(services/ai_guard.py · deps.guard_ai) — AI 신탁 · 메뉴판 읽기가 같은 규칙을 지키는지.

로그인 · 하루 무료 횟수(두 기능 합산) · 성공했을 때만 차감 · 개인 키는 차감 안 함 · 1분 제한(사용자 · IP) ·
요청 출처(Origin) · Turnstile 봇 확인 · 글자 수. 진짜 Gemini · Cloudflare 는 부르지 않습니다.
"""

import base64
import json
from datetime import datetime, timezone

import pytest

import main
from config import settings
from deps import get_menu_reader, get_tamra_oracle_asker
from services import ai_guard, menu_decode, tamra
from tests.conftest import ALICE, BOB

PHOTO = base64.b64encode(b"\xff\xd8\xff fake").decode()
USER_KEY = "AIzaUserOwnKey_1234567890abcdefghij"
QUIZ = {"flavor": "grain", "scene": "halla", "pace": "deep", "note": "", "lang": "ko"}
MENU = json.dumps({"kind": "menu", "food_guess": "", "items": [{"original": "몸국", "price": "10,000원"}]}, ensure_ascii=False)


@pytest.fixture
def ai_ready(monkeypatch, repo, login):
    """서버 공통 키가 있고 ALICE 로 로그인한 상태. 가짜 AI 가 받은 키를 calls 에 모읍니다."""
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    repo.upsert_tamra_items([tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())])
    login(ALICE)
    calls = []

    def read(image_b64, media_type, api_key=None):
        calls.append(("menu", api_key))
        return MENU

    def oracle(prompt, api_key=None):
        calls.append(("oracle", api_key))
        plan = {"course": "seolmundae", "oracle": "설문대할망이 이끕니다.",
                "days": [{"day": 1, "slots": [{"time": "11:00", "item_id": "spirit-omegi", "reason": "곡물 술"}]}]}
        return json.dumps(plan, ensure_ascii=False), {"ai_calls": 1}

    main.app.dependency_overrides[get_menu_reader] = lambda: read
    main.app.dependency_overrides[get_tamra_oracle_asker] = lambda: oracle
    yield calls


def menu(client, headers=None):
    return client.post("/tamra/menu-decode", json={"image": PHOTO, "media_type": "image/jpeg"}, headers=headers or {})


def ask(client, headers=None, **body):
    return client.post("/tamra/oracle", json={**QUIZ, **body}, headers=headers or {})


def quota(client):
    return client.get("/tamra/ai-quota").json()


# ---------- 로그인 ----------
def test_로그인하지_않으면_두_기능_모두_401(client, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    assert menu(client).status_code == 401
    assert ask(client).status_code == 401
    assert client.get("/tamra/ai-quota").status_code == 401


# ---------- 하루 무료 횟수 ----------
def test_두_기능을_합쳐_하루_5회_그다음은_개인_키_안내(client, ai_ready, repo, monkeypatch):
    monkeypatch.setattr(ai_guard, "USER_PER_MINUTE", 100)   # 이 시험은 하루 횟수만 봄(1분 제한은 따로)
    assert quota(client) == {**quota(client), "limit": 5, "used": 0, "remaining": 5}
    for _ in range(3):
        assert menu(client).status_code == 200
    for _ in range(2):
        assert ask(client).status_code == 200
    assert quota(client)["remaining"] == 0
    blocked = menu(client)
    assert blocked.status_code == 429
    body = blocked.json()
    assert body["code"] == "quota_exhausted" and "내 Gemini API 키로 계속" in body["detail"]
    assert 0 < body["retry_after"] <= 24 * 3600 and blocked.headers["Retry-After"] == str(body["retry_after"])
    assert ask(client).json()["code"] == "quota_exhausted"   # 신탁도 같은 횟수를 씀


def test_사람마다_따로_센다(client, ai_ready, login):
    for _ in range(5):
        menu(client)
    login(BOB)
    assert quota(client)["remaining"] == 5 and menu(client).status_code == 200


def test_상수를_바꾸면_한도가_바뀐다(client, ai_ready, monkeypatch):
    monkeypatch.setattr(ai_guard, "FREE_DAILY_LIMIT", 3)
    for _ in range(3):
        assert menu(client).status_code == 200
    assert menu(client).json()["code"] == "quota_exhausted"   # 4회째 차단
    assert quota(client)["limit"] == 3


def test_한국_자정에_다시_채워진다():
    before_midnight = datetime(2026, 12, 3, 14, 59, tzinfo=timezone.utc)   # 한국 23:59
    after_midnight = datetime(2026, 12, 3, 15, 1, tzinfo=timezone.utc)     # 한국 다음 날 00:01
    assert ai_guard.today_kst(before_midnight) == "2026-12-03"
    assert ai_guard.today_kst(after_midnight) == "2026-12-04"
    assert ai_guard.resets_at(before_midnight).isoformat() == "2026-12-04T00:00:00+09:00"


# ---------- 성공했을 때만 차감 ----------
def test_AI_가_실패하면_차감하지_않는다(client, ai_ready):
    def down(*_, **__):
        raise menu_decode.AIUnavailable()

    main.app.dependency_overrides[get_menu_reader] = lambda: down
    assert menu(client).status_code == 502
    assert quota(client)["used"] == 0


def test_사진을_못_읽으면_차감하지_않는다(client, ai_ready):
    main.app.dependency_overrides[get_menu_reader] = lambda: (lambda *_, **__: json.dumps({"kind": "other", "items": [], "food_guess": ""}))
    assert menu(client).status_code == 422
    assert quota(client)["used"] == 0


def test_신탁이_AI_실패로_규칙으로_넘어가면_차감하지_않는다(client, ai_ready):
    def broken(*_, **__):
        raise RuntimeError("Gemini 실패")

    main.app.dependency_overrides[get_tamra_oracle_asker] = lambda: broken
    r = ask(client)
    assert r.status_code == 200 and r.json()["mode"] == "rule"
    assert quota(client)["used"] == 0


# ---------- 개인 키 ----------
def test_개인_키로_부르면_그_키를_쓰고_차감하지_않는다(client, ai_ready, monkeypatch):
    monkeypatch.setattr(ai_guard, "FREE_DAILY_LIMIT", 0)   # 무료 횟수가 없어도
    headers = {"X-Gemini-Key": USER_KEY}
    assert menu(client, headers).status_code == 200
    assert ask(client, headers).status_code == 200
    assert ai_ready == [("menu", USER_KEY), ("oracle", USER_KEY)]
    assert quota(client)["used"] == 0


def test_서버_키로_부를_때는_개인_키를_넘기지_않는다(client, ai_ready):
    menu(client)
    assert ai_ready == [("menu", None)]


def test_서버_키가_없어도_개인_키가_있으면_메뉴판을_읽는다(client, ai_ready, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "")
    assert menu(client).status_code == 503
    assert menu(client, {"X-Gemini-Key": USER_KEY}).status_code == 200


def test_모양이_틀린_개인_키는_422(client, ai_ready):
    assert menu(client, {"X-Gemini-Key": "short"}).status_code == 422
    assert menu(client, {"X-Gemini-Key": "bad key with spaces 1234567890"}).status_code == 422


# ---------- 1분 제한 ----------
def test_사용자는_1분에_5회까지(client, ai_ready, monkeypatch):
    monkeypatch.setattr(ai_guard, "FREE_DAILY_LIMIT", 100)
    for _ in range(5):
        assert menu(client).status_code == 200
    r = menu(client)
    assert r.status_code == 429 and r.json()["code"] == "rate_limited" and r.json()["retry_after"] == 60
    assert "1분쯤 뒤" in r.json()["detail"]


def test_같은_IP_는_사람이_달라도_1분에_10회까지(client, ai_ready, login, monkeypatch):
    monkeypatch.setattr(ai_guard, "FREE_DAILY_LIMIT", 100)
    ip = {"X-Forwarded-For": "203.0.113.7"}
    for user in (ALICE, BOB):
        login(user)
        for _ in range(5):
            assert menu(client, ip).status_code == 200
    login(ALICE)
    assert menu(client, ip).json()["code"] == "rate_limited"


def test_1분_제한은_IP_를_그대로_적지_않는다(client, ai_ready, repo):
    menu(client, {"X-Forwarded-For": "203.0.113.7"})
    buckets = {e["bucket"] for e in repo.rate_events}
    assert f"user:{ALICE.id}" in buckets
    assert not any("203.0.113.7" in b for b in buckets) and any(b.startswith("ip:") for b in buckets)


# ---------- 요청 출처 · 봇 확인 ----------
def test_다른_사이트에서_온_요청은_403(client, ai_ready):
    r = menu(client, {"Origin": "https://evil.example.com"})
    assert r.status_code == 403 and r.json()["code"] == "bad_origin"
    assert menu(client, {"Origin": "http://localhost:3000"}).status_code == 200


def test_Turnstile_을_켜면_브라우저_요청은_토큰이_필요하다(client, ai_ready, monkeypatch):
    monkeypatch.setattr(settings, "turnstile_secret_key", "secret")
    seen = []
    monkeypatch.setattr(ai_guard, "_siteverify", lambda secret, token, ip: seen.append(token) or {"success": token == "good"})
    browser = {"Origin": "http://localhost:3000"}
    assert menu(client, browser).json()["code"] == "bot_check_failed"                          # 토큰 없음
    assert menu(client, {**browser, "X-Turnstile-Token": "bad"}).json()["code"] == "bot_check_failed"
    assert menu(client, {**browser, "X-Turnstile-Token": "good"}).status_code == 200
    assert menu(client).status_code == 200   # Origin 이 없는 앱 요청은 로그인 · 1분 제한으로만
    assert seen == ["bad", "good"]


def test_Cloudflare_에_닿지_못하면_막는다(client, ai_ready, monkeypatch):
    monkeypatch.setattr(settings, "turnstile_secret_key", "secret")

    def down(*_):
        raise OSError("연결 안 됨")

    monkeypatch.setattr(ai_guard, "_siteverify", down)
    r = menu(client, {"Origin": "http://localhost:3000", "X-Turnstile-Token": "good"})
    assert r.status_code == 403 and r.json()["code"] == "bot_check_failed"


# ---------- 글자 수 ----------
def test_신탁_자유_입력은_500자까지(client, ai_ready):
    assert ask(client, note="가" * ai_guard.MAX_CHAT_CHARS).status_code == 200
    assert ask(client, note="가" * (ai_guard.MAX_CHAT_CHARS + 1)).status_code == 422
