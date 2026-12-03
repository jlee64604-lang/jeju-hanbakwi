"""AI 신탁 플래너 STEP 4(POST /tamra/oracle-chat) · STEP 4 없는 신탁(POST /tamra/oracle-rule).
문장 이해 · 되묻기 · 기본값 · 주제 밖 · 추천 검사(없는 id · 술 · 거동 · 비) · 페어링 · 차감.
진짜 Gemini 는 부르지 않습니다(가짜 AI 또는 가상 모드)."""

import json

import pytest

import main
from auth import get_current_user
from config import settings
from deps import get_oracle_chat_recommender, get_oracle_chat_understander
from services import oracle_chat as oc
from services import oracle_chat_ai as ai
from services import tamra
from services.gemini import GeminiError
from tests.conftest import ALICE

QUIZ = {"flavor": "citrus", "scene": "east", "pace": "deep"}
EMPTY = {"companion": None, "days": None, "transport": None, "drinking": None, "weather": None, "region": None,
         "pace": None, "mobility_limits": None, "interests": [], "language": "ko", "missing_info": [], "off_topic": False}
FULL = {**EMPTY, "companion": "혼자", "days": 1, "transport": "public"}


def fake(answers: list):
    """차례로 답하는 가짜 AI. 받은 글은 prompts 에 모읍니다."""
    prompts = []

    def ask(prompt, api_key=None):
        prompts.append((prompt, api_key))
        answer = answers[min(len(prompts) - 1, len(answers) - 1)]
        return (answer if isinstance(answer, str) else json.dumps(answer, ensure_ascii=False)), {"ai_calls": 1}

    ask.prompts = prompts
    return ask


def trip(*stops, message="신이 길을 점지합니다."):
    """2단계 가짜 답. stops = (day, item_id) 들."""
    return {"message": message, "itinerary": [{"day": d, "time": "", "item_id": i, "reason": "이유"} for d, i in stops]}


@pytest.fixture
def loaded(repo):
    repo.upsert_tamra_items([tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())])
    return repo


@pytest.fixture
def ready(monkeypatch, login, loaded):
    """서버 키가 있고 ALICE 로 로그인한 상태. use(이해 AI, 추천 AI) 로 가짜를 끼웁니다."""
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    login(ALICE)

    def use(understand, recommend=None):
        recommend = recommend or fake([trip((1, "spirit-tangerine-wine"))])
        main.app.dependency_overrides[get_oracle_chat_understander] = lambda: understand
        main.app.dependency_overrides[get_oracle_chat_recommender] = lambda: recommend
        return understand, recommend

    return use


def post(client, note, **body):
    return client.post("/tamra/oracle-chat", json={**QUIZ, "note": note, **body})


def ids(body):
    return [s["item_id"] for d in body["days"] for s in d["slots"]]


def used(client):
    return client.get("/tamra/ai-quota").json()["used"]


# ---------- 순수 계산 ----------
def test_STEP_1_3_으로_지역_페이스_관심사를_미리_채운다():
    assert oc.prefill({"flavor": "citrus", "scene": "halla", "pace": "deep"}) == {
        "region": "south", "pace": "core", "interests": ["감귤 · 과실향 술"]}
    assert oc.prefill(None) == {}


def test_조건_다듬기_허용값만_날수는_1에서_3():
    raw = {**EMPTY, "companion": "할머니", "days": 9, "transport": "bike", "region": "south", "language": "zh-TW",
           "interests": ["신화", 3, "  "], "off_topic": "yes"}
    cond = oc.clean_conditions(raw, {"pace": "core", "interests": ["곡물 · 청주"]}, "ko")
    assert cond["companion"] is None and cond["days"] == 3 and cond["transport"] is None
    assert cond["pace"] == "core" and cond["region"] == "south"
    assert cond["interests"] == ["신화", "곡물 · 청주"]
    assert cond["language"] == "zh" and cond["off_topic"] is False
    assert cond["missing_info"] == ["companion"]


def test_문장이_STEP_1_3_과_다르면_문장을_따르고_밝힌다():
    known = {"region": "east", "pace": "core"}
    cond = oc.clean_conditions({**EMPTY, "region": "west"}, known, "ko")
    assert cond["region"] == "west" and cond["pace"] == "core"
    assert oc.overrides(cond, known, "ko") == ["STEP 2 는 동부였지만 문장대로 서부(으)로 짰어요"]


def test_동행이_비면_되묻고_두번째는_기본값과_가정으로_진행():
    cond = oc.clean_conditions(EMPTY, {}, "ko")
    first = oc.decide(cond, asked=0)
    assert first["action"] == "question" and "누구와" in first["message"]
    assert first["quick_replies"] == ["혼자", "친구", "연인", "부모님과", "아이와"]
    second = oc.decide(cond, asked=1)
    assert second["action"] == "plan"
    assert second["conditions"]["days"] == 1 and second["conditions"]["transport"] == "public"
    assert second["assumptions"] == ["당일 여행", "렌터카 없이 대중교통 · 택시", "누구나 다닐 수 있는 코스"]


def test_반영_요약():
    cond = {**FULL, "companion": "부모님", "days": 2, "weather": "rain", "mobility_limits": "무릎"}
    assert oc.applied(cond) == ["부모님과", "대중교통", "비 오는 날", "걷기 편한 곳 위주", "2일"]


def test_일정_검사_없는id_신화_겹침_술_거동_비():
    pool = {i["id"]: i for i in tamra.load_samples()}
    raw = [{"day": 1, "item_id": "ghost"}, {"day": 1, "item_id": "myth-yeongdeung"},
           {"day": 1, "item_id": "spirit-omegi"}, {"day": 1, "item_id": "spirit-omegi"},
           {"day": 1, "item_id": "place-seongsan"}, {"day": 2, "item_id": "place-udo"}, {"day": 9, "item_id": "food-momguk"}]
    assert oc.clean_itinerary(raw, pool, {**FULL, "days": 2}) == [
        [{"item_id": "spirit-omegi", "time": None, "reason": None}, {"item_id": "place-seongsan", "time": None, "reason": None}],
        [{"item_id": "place-udo", "time": None, "reason": None}]]
    assert oc.clean_itinerary(raw, pool, {**FULL, "drinking": "no", "mobility_limits": "무릎", "weather": "rain"}) == []
    light = [{"day": 1, "item_id": "spirit-omegi"}, {"day": 1, "item_id": "spirit-gosori"}]
    assert len(oc.clean_itinerary(light, pool, {**FULL, "drinking": "light"})[0]) == 1


def test_모양이_깨지면_한번만_다시_묻는다():
    ask = fake(["이건 JSON 이 아님", FULL])
    data, raw, usage = ai.ask_twice(ask, "글")
    assert data["companion"] == "혼자" and len(ask.prompts) == 2 and usage["ai_calls"] == 2
    broken = fake(["깨짐", "또 깨짐"])
    with pytest.raises(ai.BrokenAnswer):
        ai.ask_twice(broken, "글")
    assert len(broken.prompts) == 2


# ---------- STEP 4 가 빈 신탁 (/oracle-rule) ----------
def test_STEP4_가_비면_로그인_없이_규칙_결과(client, loaded):
    main.app.dependency_overrides.pop(get_current_user, None)
    body = client.post("/tamra/oracle-rule", json={**QUIZ, "note": "2박 3일"}).json()
    assert body["mode"] == "rule" and body["course"] == "yeongdeung"
    assert len(body["days"]) == 1   # 문장은 무시하고 STEP 1~3 만
    assert client.post("/tamra/oracle-rule", json={"item_ids": ["food-momguk"]}).status_code == 422


# ---------- STEP 4 문장 (/oracle-chat) ----------
def test_로그인하지_않으면_401(client, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")
    main.app.dependency_overrides.pop(get_current_user, None)   # 앞 테스트가 남긴 로그인 흉내를 지웁니다
    assert post(client, "안녕").status_code == 401


def test_코스가_나오면_한번_차감하고_STEP1_3_카드는_그대로(client, ready):
    _, rec = ready(fake([{**EMPTY, "companion": "부모님", "days": 2, "mobility_limits": "무릎이 안 좋음"}]),
                   fake([trip((1, "food-momguk"), (1, "place-seongsan"), (2, "place-cheonjiyeon"), (2, "ghost"))]))
    body = post(client, "엄마랑 가는데 엄마가 무릎이 안 좋아요. 2일이요").json()
    assert body["type"] == "plan" and body["mode"] == "ai" and body["charged"] is True
    assert body["course"] == "yeongdeung" and body["oracle"].startswith("영등할망")
    assert ids(body) == ["food-momguk", "place-cheonjiyeon"]   # 성산(오르막) · 없는 id 는 빠짐
    assert body["message"] == "신이 길을 점지합니다."
    assert body["assumptions"] == ["렌터카 없이 대중교통 · 택시"]
    assert body["applied"] == ["부모님과", "대중교통", "걷기 편한 곳 위주", "2일"]
    assert body["days"][0]["slots"][0]["pairing"] == "spirit-omegi"   # 메뉴 사전의 페어링
    assert "spirit-omegi" in [i["id"] for i in body["items"]]
    assert "place-seongsan" not in rec.prompts[0][0]   # 규칙에 걸리는 후보는 AI 에게 주지도 않음
    assert body["debug"] is None
    assert used(client) == 1


def test_운전자는_전통주를_구매_택배로(client, ready):
    ready(fake([{**FULL, "transport": "car"}]), fake([trip((1, "spirit-tangerine-wine"))]))
    body = post(client, "렌터카로 다녀요 혼자 당일").json()
    assert body["days"][0]["slots"][0]["buy_only"] is True and body["days"][0]["tasting"] is False
    assert body["sober"]   # 논알코올 대안은 그대로


def test_되묻기는_차감없이_한번까지(client, ready):
    ready(fake([EMPTY]))
    first = post(client, "좋은 데 추천해줘").json()
    assert first["type"] == "question" and first["quick_replies"] and first["charged"] is False
    assert first["mode"] == "rule" and ids(first)   # 일정은 STEP 1~3 결과
    second = post(client, "좋은 데 추천해줘 혼자", asked=1).json()
    assert second["type"] == "plan" and "당일 여행" in second["assumptions"]
    assert used(client) == 1


def test_주제_밖이면_안내와_STEP1_3_결과_차감없음(client, ready):
    ready(fake([{**EMPTY, "off_topic": True}]))
    body = post(client, "서울 맛집 알려줘").json()
    assert body["type"] == "redirect" and "제주 신화와 전통주" in body["message"] and body["mode"] == "rule"
    assert used(client) == 0


def test_맞는_곳이_없으면_못찾음_안내_차감없음(client, ready):
    ready(fake([FULL]), fake([trip((1, "ghost"))]))
    body = post(client, "혼자 당일").json()
    assert body["type"] == "not_found" and "아카이브에서 찾지 못했어요" in body["message"]
    assert body["mode"] == "rule" and used(client) == 0


def test_답은_사이트_언어로(client, ready):
    ready(fake([{**EMPTY, "language": "en", "off_topic": True}]))
    body = post(client, "서울 맛집", lang="zh").json()
    assert body["message"].startswith("我是") and body["conditions"]["language"] == "zh"


def test_STEP2_와_다르면_문장을_따르고_밝힌다(client, ready):
    _, rec = ready(fake([{**FULL, "region": "west"}]))
    body = post(client, "서쪽으로 가고 싶어요").json()
    assert body["overrides"] == ["STEP 2 는 동부였지만 문장대로 서부(으)로 짰어요"]
    assert "코스 우선순위: jacheongbi, yeongdeung" in rec.prompts[0][0]


def test_AI_가_실패하면_502_이고_차감하지_않는다(client, ready):
    def down(prompt, api_key=None):
        raise GeminiError({"ai_calls": 1, "tokens_in": 0, "tokens_out": 0, "tokens_total": 0})

    ready(down)
    assert post(client, "안녕").status_code == 502
    ready(fake([FULL]), fake(["깨짐", "또 깨짐"]))
    assert post(client, "안녕").status_code == 502
    assert used(client) == 0


def test_무료_횟수를_다_쓰면_429(client, ready, repo):
    ready(fake([FULL]))
    for _ in range(5):
        assert post(client, "혼자 당일").status_code == 200
    r = post(client, "혼자 당일")
    assert r.status_code == 429


def test_개인_키를_두_단계_모두에_넘기고_차감하지_않는다(client, ready):
    und, rec = ready(fake([FULL]))
    key = "AIzaUserOwnKey_1234567890abcdefghij"
    body = client.post("/tamra/oracle-chat", json={**QUIZ, "note": "혼자 당일"}, headers={"X-Gemini-Key": key}).json()
    assert body["charged"] is True
    assert und.prompts[0][1] == key and rec.prompts[0][1] == key
    assert used(client) == 0


def test_문장은_500자까지(client, ready):
    ready(fake([EMPTY]))
    assert post(client, "가" * 501).status_code == 422
    assert post(client, "").status_code == 422


def test_debug_는_설정을_켰을_때만(client, ready, monkeypatch):
    ready(fake([FULL]))
    monkeypatch.setattr(settings, "oracle_chat_debug", True)
    body = post(client, "혼자 당일").json()
    assert body["debug"]["stage1_conditions"]["companion"] == "혼자"
    assert '"itinerary"' in body["debug"]["stage2_raw"]


def test_서버_키도_가상_모드도_없으면_503(client, ready, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "")
    assert post(client, "안녕").status_code == 503


# ---------- 가상 모드: 사용자가 준 테스트 문장 ----------
@pytest.mark.parametrize("note, expect", [
    ("엄마랑 가는데 엄마가 무릎이 안 좋아요. 2일이요", {"type": "plan", "companion": "부모님", "days": 2}),
    ("렌트 안 했어요 ㅠ 술은 좀 마시고 싶음", {"type": "question", "transport": "public", "drinking": "light"}),
    ("비 오는 날 바다 쪽도 가고 싶어요", {"type": "question", "weather": "rain"}),
    ("I don't drink but I love myths", {"type": "question", "drinking": "no"}),
    ("좋은 데 추천해줘", {"type": "question"}),
    ("서울 맛집 알려줘", {"type": "redirect"}),
])
def test_가상_모드로_테스트_문장(client, login, loaded, monkeypatch, note, expect):
    monkeypatch.setattr(settings, "oracle_chat_mock", True)
    monkeypatch.setattr(settings, "gemini_api_key", "")
    login(ALICE)
    body = post(client, note).json()
    assert body["type"] == expect["type"]
    for key in ("companion", "days", "transport", "drinking", "weather"):
        if key in expect:
            assert body["conditions"][key] == expect[key], key
    if body["type"] == "plan":
        assert body["mode"] == "mock" and "place-seongsan" not in ids(body) and len(body["days"]) == 2


def test_가상_모드_술_안마심이면_전통주가_없다(client, login, loaded, monkeypatch):
    monkeypatch.setattr(settings, "oracle_chat_mock", True)
    login(ALICE)
    body = post(client, "I don't drink but I love myths", asked=1, lang="en").json()
    assert body["type"] == "plan" and not [i for i in ids(body) if i.startswith("spirit")]
    assert body["message"].startswith("(Mock mode)")
    assert all(s["pairing"] is None for d in body["days"] for s in d["slots"])
