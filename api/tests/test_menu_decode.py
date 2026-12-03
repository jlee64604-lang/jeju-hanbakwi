"""메뉴판 사진 읽기(POST /tamra/menu-decode). 진짜 AI(Gemini)는 부르지 않고 가짜 AI 로 바꿔 끼웁니다.
사전 비교(성공 · 확인 필요 · 실패)는 진짜 메뉴 사전으로 계산합니다."""

import base64
import json
from types import SimpleNamespace

import pytest

import main
from config import settings
from deps import get_menu_reader
from services import menu_decode, menu_decode_ai

PHOTO = base64.b64encode(b"\xff\xd8\xff fake jpeg bytes").decode()  # 내용은 상관없고 base64 이기만 하면 됨


def menu_answer(*items, kind="menu", guess=""):
    return json.dumps({"kind": kind, "food_guess": guess, "items": [{"original": o, "price": p} for o, p in items]}, ensure_ascii=False)



@pytest.fixture(autouse=True)
def logged_in(login):
    """AI 기능은 로그인해야 쓸 수 있어서, 이 파일의 요청은 모두 ALICE 로 로그인한 것으로 칩니다."""
    from tests.conftest import ALICE
    login(ALICE)

@pytest.fixture
def with_key(monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")


@pytest.fixture
def use_reader():
    """가짜 AI 를 끼우는 도우미. 테스트가 끝나면 원래대로."""
    def put(fake):
        main.app.dependency_overrides[get_menu_reader] = lambda: fake
    yield put
    main.app.dependency_overrides.pop(get_menu_reader, None)


def post(client, image=PHOTO, media_type="image/jpeg"):
    return client.post("/tamra/menu-decode", json={"image": image, "media_type": media_type})


def statuses(body):
    return [(i["original"], i["status"]) for i in body["items"]]


# ---------- 주소: 3가지 결과 ----------
def test_키가_없으면_503(client, use_reader):
    use_reader(lambda *_: menu_answer(("몸국", "10,000원")))
    res = post(client)
    assert res.status_code == 503 and res.json()["detail"] == "메뉴판 해독이 아직 준비되지 않았어요."


def test_메뉴판은_줄마다_성공_확인필요_실패(client, with_key, use_reader):
    seen = {}

    def fake(image_b64, media_type):
        seen.update(image=image_b64, media_type=media_type)
        return menu_answer((" 궤기국수 ", "9,000원"), ("전복밥", "15,000원"), ("한라산 짜장면", None))

    use_reader(fake)
    res = post(client)
    assert res.status_code == 200
    body = res.json()
    assert body["mode"] == "ai" and body["kind"] == "menu"
    assert statuses(body) == [("궤기국수", "matched"), ("전복밥", "confirm"), ("한라산 짜장면", "unknown")]
    matched, confirm, unknown = body["items"]
    assert matched["menu"]["id"] == "gogi-guksu" and matched["menu"]["name"]["en"] and matched["price"] == "9,000원"
    assert [c["id"] for c in confirm["candidates"]] == ["jeonbok-juk", "jeonbok-gui"] and confirm["menu"] is None
    assert unknown["candidates"] == [] and unknown["price"] is None
    assert seen == {"image": PHOTO, "media_type": "image/jpeg"}  # 받은 사진을 그대로 AI 에게 넘김


def test_음식_사진은_추측을_확인_필요로(client, with_key, use_reader):
    use_reader(lambda *_: menu_answer(kind="food", guess="고기국수"))
    body = post(client).json()
    assert body["kind"] == "food"
    assert statuses(body) == [("고기국수", "confirm")]  # 사전과 똑같아도 추측이라 단정하지 않음
    assert body["items"][0]["candidates"][0]["id"] == "gogi-guksu"


@pytest.mark.parametrize("ai_text", [
    menu_answer(kind="other"),                     # 관계없는 사진
    menu_answer(),                                 # 메뉴판인데 하나도 못 읽음
    menu_answer(("  ", None)),                     # 이름이 빈 줄만
    menu_answer(kind="food", guess=""),            # 음식 사진인데 무엇인지 모름
    "메뉴판이 아닙니다",                            # JSON 이 아님
    json.dumps({"menu": []}),                     # 모양이 틀림
    json.dumps({"kind": "poster", "items": []}),  # 모르는 종류
])
def test_못_읽으면_다시_찍어_달라고_한다(client, with_key, use_reader, ai_text):
    use_reader(lambda *_: ai_text)
    res = post(client)
    assert res.status_code == 422 and res.json()["detail"] == "메뉴판을 다시 찍어 주세요"


def test_AI_서버_오류는_502(client, with_key, use_reader):
    def down(*_):
        raise menu_decode.AIUnavailable()

    use_reader(down)
    res = post(client)
    assert res.status_code == 502 and "잠시 뒤 다시" in res.json()["detail"]


def test_base64가_아니면_422(client, with_key, use_reader):
    use_reader(lambda *_: pytest.fail("사진이 틀리면 AI 를 부르지 않아야 함"))
    res = post(client, image="이건 사진이 아님!!")
    assert res.status_code == 422 and res.json()["detail"] == "사진을 읽을 수 없어요."


def test_너무_큰_사진은_413(client, with_key, use_reader, monkeypatch):
    monkeypatch.setattr(menu_decode, "MAX_IMAGE_BYTES", 5)
    use_reader(lambda *_: pytest.fail("큰 사진은 AI 를 부르지 않아야 함"))
    assert post(client).status_code == 413


def test_모르는_사진_형식은_422(client, with_key, use_reader):
    use_reader(lambda *_: menu_answer(("몸국", None)))
    assert post(client, media_type="image/gif").status_code == 422


# ---------- 계산 ----------
def test_메뉴는_60줄까지만():
    many = menu_answer(*[(f"메뉴{i}", None) for i in range(80)])
    kind, lines = menu_decode.parse_read(many)
    assert kind == "menu" and len(lines) == menu_decode.MAX_ITEMS


def test_빈_가격은_null():
    _, lines = menu_decode.parse_read(menu_answer(("빙떡", "  ")))
    assert lines == [{"original": "빙떡", "price": None, "as_guess": False}]


# ---------- Gemini 부르기(진짜 요청은 보내지 않음) ----------
class FakeModels:
    def __init__(self, sent, answer=None, error=None):
        self.sent, self.answer, self.error = sent, answer, error

    def generate_content(self, **kwargs):
        self.sent.update(kwargs)
        if self.error:
            raise self.error
        return SimpleNamespace(text=self.answer, usage_metadata=None)  # 공통 모듈이 사용량을 셈


def fake_genai(monkeypatch, sent, answer=menu_answer(("몸국", None)), error=None):
    from google import genai

    def client(**kwargs):
        sent["client"] = kwargs
        return SimpleNamespace(models=FakeModels(sent, answer, error))

    monkeypatch.setattr(genai, "Client", client)


def test_Gemini_에게는_사진과_JSON_모양을_준다(monkeypatch):
    sent = {}
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    fake_genai(monkeypatch, sent)
    assert json.loads(menu_decode_ai.ask_gemini_menu(PHOTO, "image/jpeg"))["items"][0]["original"] == "몸국"
    photo, ask = sent["contents"]
    assert photo.inline_data.data == base64.b64decode(PHOTO) and photo.inline_data.mime_type == "image/jpeg"  # 사진이 먼저
    assert isinstance(ask, str)
    assert sent["config"].response_json_schema == menu_decode_ai.READ_SCHEMA
    assert sent["config"].response_mime_type == "application/json"
    assert sent["model"] == settings.gemini_model
    assert sent["client"]["api_key"] == "test-key"  # 키는 서버 설정에서만


def test_Gemini_오류는_AIUnavailable(monkeypatch):
    fake_genai(monkeypatch, {}, error=RuntimeError("429 RESOURCE_EXHAUSTED"))
    with pytest.raises(menu_decode.AIUnavailable):
        menu_decode_ai.ask_gemini_menu(PHOTO, "image/jpeg")


# ---------- 가상 모드 (MENU_DECODE_MOCK=1, 비용 0원) ----------
@pytest.fixture
def mock_mode(monkeypatch):
    """가상 모드 켜기. 차례는 테스트마다 처음(1번째)부터."""
    monkeypatch.setattr(settings, "menu_decode_mock", True)
    monkeypatch.setattr(menu_decode.ask_mock, "calls", 0)


def test_가상_모드는_메뉴판_음식_관계없음을_차례로(client, mock_mode):
    first, second, third, fourth = post(client), post(client), post(client), post(client)
    assert first.status_code == 200 and first.json()["mode"] == "mock" and first.json()["kind"] == "menu"
    assert statuses(first.json()) == [
        ("몸국", "matched"), ("궤기국수", "matched"), ("돔베고기 (중)", "matched"),
        ("전복밥", "confirm"), ("한라산 짜장면", "unknown"),
    ]
    assert second.json()["kind"] == "food" and statuses(second.json()) == [("국수 한 그릇 — 고기국수 같음", "confirm")]
    assert second.json()["items"][0]["candidates"][0]["id"] == "gogi-guksu"
    assert third.status_code == 422 and third.json()["detail"] == "메뉴판을 다시 찍어 주세요"
    assert fourth.json()["kind"] == "menu"  # 다시 처음부터


def test_가상_모드도_사진은_검사하고_차례를_쓰지_않는다(client, mock_mode):
    assert post(client, image="이건 사진이 아님!!").status_code == 422
    assert post(client).json()["kind"] == "menu"  # 틀린 사진은 차례에 들지 않아 다음은 여전히 1번째


def test_가상_모드는_정한_시간만큼_기다린다():
    waited = []
    reader = menu_decode.MockReader(sleep=waited.append)
    reader(PHOTO, "image/jpeg", delay=1.5)
    reader(PHOTO, "image/jpeg")  # delay 0 이면 기다리지 않음
    assert waited == [1.5]


def test_가상_모드면_진짜_AI_대신_가짜_AI를_쓴다(mock_mode, monkeypatch):
    monkeypatch.setattr(settings, "menu_decode_mock_delay", 2.0)
    reader = get_menu_reader()
    assert reader.func is menu_decode.ask_mock and reader.keywords == {"delay": 2.0}


def test_가상_모드가_꺼져_있으면_Gemini를_쓴다():
    assert get_menu_reader() is menu_decode_ai.ask_gemini_menu


@pytest.mark.parametrize("raw, expected", [("", 1.5), ("3", 3.0), ("abc", 1.5), ("-1", 0.0), ("99", 10.0)])
def test_기다리는_시간_설정은_0에서_10초(monkeypatch, raw, expected):
    from config import _seconds
    monkeypatch.setenv("MENU_DECODE_MOCK_DELAY", raw)
    assert _seconds("MENU_DECODE_MOCK_DELAY", 1.5) == expected
