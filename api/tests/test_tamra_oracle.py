"""AI 신탁 플래너(POST /tamra/oracle): 규칙 방식 · AI 답 검사 · 안전 규칙 · 담은 항목으로 짜기."""

import json

import pytest

import main
from config import settings
from deps import get_tamra_oracle_asker
from services import tamra
from services.tamra_oracle import days_in_note, i_ga, rainy_note, trip_days

QUIZ_EAST = {"flavor": "citrus", "scene": "east", "pace": "deep"}



@pytest.fixture(autouse=True)
def logged_in(login):
    """AI 기능은 로그인해야 쓸 수 있어서, 이 파일의 요청은 모두 ALICE 로 로그인한 것으로 칩니다."""
    from tests.conftest import ALICE
    login(ALICE)

@pytest.fixture
def loaded(repo):
    """샘플 20건을 가짜 DB 에 넣은 상태."""
    repo.upsert_tamra_items([tamra.to_row(item, i) for i, item in enumerate(tamra.load_samples())])
    return repo


@pytest.fixture
def fake_ai(monkeypatch):
    """서버에 AI 키가 있는 것으로 치고, AI 대신 정해 둔 답을 돌려주는 가짜를 끼웁니다. calls 에 받은 글이 쌓입니다."""
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    state = {"answer": None, "calls": []}

    def ask(prompt):
        state["calls"].append(prompt)
        if isinstance(state["answer"], Exception):
            raise state["answer"]
        return json.dumps(state["answer"], ensure_ascii=False), {"ai_calls": 1, "tokens_in": 100, "tokens_out": 50, "tokens_total": 150}

    main.app.dependency_overrides[get_tamra_oracle_asker] = lambda: ask
    yield state
    main.app.dependency_overrides.pop(get_tamra_oracle_asker, None)


def slot_ids(body):
    return [s["item_id"] for d in body["days"] for s in d["slots"]]


# ---------- 요청 읽기 ----------
def test_며칠짜리인지_자유_입력에서_읽는다():
    assert trip_days("2박 3일, 부모님과") == 3
    assert trip_days("1박") == 2
    assert trip_days("5일") == 3          # 최대 3일
    assert trip_days("운전 못 해요") == 1
    assert days_in_note("술은 한두 잔만") is None
    assert days_in_note("2 days") == 2


def test_비_이야기와_조사():
    assert rainy_note("비 오는 날") and rainy_note("rainy day") and not rainy_note("비행기 타고")
    assert i_ga("영등할망") == "이" and i_ga("자청비") == "가"


# ---------- 규칙 방식 (서버에 AI 키 없음) ----------
def test_퀴즈로_짜면_풍경의_코스로_전통주_음식_장소를_하루에(client, loaded):
    r = client.post("/tamra/oracle", json=QUIZ_EAST)
    assert r.status_code == 200
    body = r.json()
    assert body["mode"] == "rule" and body["course"] == "yeongdeung"
    assert body["oracle"].startswith("영등할망이 당신을 동쪽 바람길로 이끕니다")
    [day] = body["days"]
    assert [s["time"] for s in day["slots"]] == ["11:00", "12:30", "14:30"]
    assert [s["kind"] for s in day["slots"]] == ["core", "core", "light"]
    assert {i["course"] for i in body["items"]} == {"yeongdeung"}
    assert set(slot_ids(body)) == {i["id"] for i in body["items"]}   # 일정의 id 는 모두 items 안에


def test_전통주가_있는_날은_시음_날이고_술마다_논알코올_대안이_붙는다(client, loaded):
    body = client.post("/tamra/oracle", json={**QUIZ_EAST, "note": "2박 3일"}).json()
    assert len(body["days"]) == 3
    spirits = [s["item_id"] for d in body["days"] for s in d["slots"] if s["item_id"].startswith("spirit-")]
    assert spirits, "3일이면 전통주가 들어감"
    for day in body["days"]:
        assert day["tasting"] == any(s["item_id"].startswith("spirit-") for s in day["slots"])
    assert [s["item_id"] for s in body["sober"]] == spirits
    assert all(s["text"] for s in body["sober"])
    assert len(slot_ids(body)) == len(set(slot_ids(body)))           # 같은 곳을 두 번 넣지 않음


def test_비_오는_날이라고_하면_비에_어울리는_장소를_먼저(client, loaded):
    quiz = {"flavor": "grain", "scene": "halla", "pace": "balance"}
    plain = client.post("/tamra/oracle", json=quiz).json()
    rainy = client.post("/tamra/oracle", json={**quiz, "note": "비 오는 날"}).json()
    place = lambda body: next(s["item_id"] for s in body["days"][0]["slots"] if s["kind"] == "light")  # noqa: E731
    assert place(plain) == "place-yongduam"
    assert place(rainy) == "place-cheonjiyeon"


def test_영어로_부르면_이름과_신탁이_영어(client, loaded):
    body = client.post("/tamra/oracle", json={**QUIZ_EAST, "lang": "en"}).json()
    assert "leads you along the eastern wind road" in body["oracle"]
    assert body["days"][0]["slots"][0]["title"] == next(
        i["name"]["en"] for i in body["items"] if i["id"] == body["days"][0]["slots"][0]["item_id"]
    )
    assert body["sober"][0]["text"].isascii() or "—" in body["sober"][0]["text"]


# ---------- 내 탐라 리스트로 짜기 ----------
def test_담은_항목만으로_짜고_넣지_못한_것은_skipped(client, loaded):
    saved = ["place-udo", "food-momguk", "spirit-omegi", "myth-yeongdeung", "없는-id"]
    body = client.post("/tamra/oracle", json={"item_ids": saved}).json()
    assert set(slot_ids(body)) == {"place-udo", "food-momguk", "spirit-omegi"}
    assert body["skipped"] == ["myth-yeongdeung", "없는-id"]
    assert [s["kind"] for s in body["days"][0]["slots"]] == ["core", "core", "light"]   # 전통주 → 음식 → 장소
    assert body["days"][0]["tasting"] is True


def test_담은_항목이_많으면_날을_늘리고_하루_4칸까지(client, loaded):
    saved = [i["id"] for i in tamra.load_samples() if i["category"] != "myth"]   # 14건
    body = client.post("/tamra/oracle", json={"item_ids": saved}).json()
    assert len(body["days"]) == 3
    assert all(len(d["slots"]) <= 4 for d in body["days"])
    assert len(slot_ids(body)) + len(body["skipped"]) == len(saved)


def test_담은_것이_적으면_말한_기간보다_날을_줄인다(client, loaded):
    saved = ["place-udo", "food-momguk", "spirit-omegi"]
    body = client.post("/tamra/oracle", json={"item_ids": saved, "note": "2박 3일"}).json()
    assert len(body["days"]) == 1                       # 3곳을 하루 한 곳씩 흩지 않음
    many = [i["id"] for i in tamra.load_samples() if i["category"] != "myth"]
    one_day = client.post("/tamra/oracle", json={"item_ids": many, "note": "1일"}).json()
    assert len(one_day["days"]) == 1 and len(one_day["days"][0]["slots"]) == 4   # 말한 기간은 넘지 않음


def test_담은_것이_신화뿐이면_422(client, loaded):
    r = client.post("/tamra/oracle", json={"item_ids": ["myth-seolmundae"]})
    assert r.status_code == 422
    assert "일정에 넣을 수 있는 곳" in r.json()["detail"]


@pytest.mark.parametrize("body", [
    {"flavor": "citrus", "scene": "east"},                 # pace 빠짐
    {**QUIZ_EAST, "lang": "jp"},
    {**QUIZ_EAST, "note": "가" * 501},                     # 자유 입력은 500자까지(ai_guard.MAX_CHAT_CHARS)
    {"item_ids": []},
])
def test_요청이_모자라거나_틀리면_422(client, loaded, body):
    assert client.post("/tamra/oracle", json=body).status_code == 422


# ---------- AI 방식 ----------
def test_AI_답은_후보_안의_항목만_남기고_칸_종류와_안전_규칙은_서버가_정한다(client, loaded, fake_ai, repo):
    fake_ai["answer"] = {
        "course": "yeongdeung",
        "oracle": "영등할망이 당신을 동쪽 바람길로 이끕니다…",
        "days": [{"day": 1, "slots": [
            {"time": "10:00", "item_id": "spirit-tangerine-wine", "reason": "감귤 향"},
            {"time": "12:00", "item_id": "지어낸-가게", "reason": "없는 곳"},
            {"time": "13:00", "item_id": "spirit-tangerine-wine", "reason": "겹침"},
            {"time": "14:00", "item_id": "myth-yeongdeung", "reason": "신화는 칸에 안 넣음"},
            {"time": "밤", "item_id": "place-udo", "reason": "시간이 이상함"},
        ]}],
    }
    body = client.post("/tamra/oracle", json={**QUIZ_EAST, "note": "운전 못 해요"}).json()
    assert body["mode"] == "ai"
    assert slot_ids(body) == ["spirit-tangerine-wine", "place-udo"]
    assert [s["kind"] for s in body["days"][0]["slots"]] == ["core", "light"]
    assert body["days"][0]["tasting"] is True
    assert body["sober"][0]["item_id"] == "spirit-tangerine-wine"
    assert "운전 못 해요" in fake_ai["calls"][0]
    assert repo.ai_usage[-1]["mode"] == "ai" and repo.ai_usage[-1]["tokens_total"] == 150


def test_담은_항목으로_짤_때_AI_에게는_담은_것만_후보로_준다(client, loaded, fake_ai):
    fake_ai["answer"] = {"course": "seolmundae", "oracle": "설문대할망의 신탁", "days": [
        {"day": 1, "slots": [{"time": "11:00", "item_id": "food-momguk"}, {"time": "12:00", "item_id": "place-seongsan"}]},
    ]}
    body = client.post("/tamra/oracle", json={"item_ids": ["food-momguk"]}).json()
    prompt = fake_ai["calls"][0]
    assert "food-momguk" in prompt and "place-seongsan" not in prompt
    assert slot_ids(body) == ["food-momguk"]          # 담지 않은 성산일출봉은 버림


@pytest.mark.parametrize("answer", [
    RuntimeError("AI 한도 초과"),
    {"course": "yeongdeung", "oracle": "", "days": []},                                  # 신탁 글 없음
    {"course": "yeongdeung", "oracle": "신탁", "days": [{"day": 1, "slots": [{"item_id": "지어낸-곳"}]}]},  # 쓸 수 있는 칸 없음
])
def test_AI_가_실패하거나_답이_이상하면_규칙으로_대신한다(client, loaded, fake_ai, repo, answer):
    fake_ai["answer"] = answer
    r = client.post("/tamra/oracle", json=QUIZ_EAST)
    assert r.status_code == 200
    assert r.json()["mode"] == "rule"
    assert repo.ai_usage[-1]["key_source"] == "server"
