"""메뉴판 사진 읽기(POST /tamra/menu-decode). 진짜 AI 는 부르지 않고 가짜 AI 로 바꿔 끼웁니다."""

import base64
import json
from types import SimpleNamespace

import anthropic
import httpx
import pytest

import main
from config import settings
from deps import get_menu_reader
from services import menu_decode, menu_decode_ai

PHOTO = base64.b64encode(b"\xff\xd8\xff fake jpeg bytes").decode()  # 내용은 상관없고 base64 이기만 하면 됨


def answer(items) -> str:
    return json.dumps({"items": items}, ensure_ascii=False)


@pytest.fixture
def with_key(monkeypatch):
    monkeypatch.setattr(settings, "anthropic_api_key", "test-key")


@pytest.fixture
def use_reader():
    """가짜 AI 를 끼우는 도우미. 테스트가 끝나면 원래대로."""
    def put(fake):
        main.app.dependency_overrides[get_menu_reader] = lambda: fake
    yield put
    main.app.dependency_overrides.pop(get_menu_reader, None)


def post(client, image=PHOTO, media_type="image/jpeg"):
    return client.post("/tamra/menu-decode", json={"image": image, "media_type": media_type})


# ---------- 주소 ----------
def test_키가_없으면_503(client, use_reader):
    use_reader(lambda *_: answer([{"original": "몸국", "price": "10,000원"}]))
    res = post(client)
    assert res.status_code == 503 and res.json()["detail"] == "메뉴판 해독이 아직 준비되지 않았어요."


def test_메뉴_이름과_가격을_돌려준다(client, with_key, use_reader):
    seen = {}

    def fake(image_b64, media_type):
        seen.update(image=image_b64, media_type=media_type)
        return answer([{"original": " 몸국 ", "price": "10,000원"}, {"original": "고기국수", "price": None}])

    use_reader(fake)
    res = post(client)
    assert res.status_code == 200
    assert res.json() == {"mode": "ai", "items": [{"original": "몸국", "price": "10,000원"}, {"original": "고기국수", "price": None}]}
    assert seen == {"image": PHOTO, "media_type": "image/jpeg"}  # 받은 사진을 그대로 AI 에게 넘김


@pytest.mark.parametrize("ai_text", [
    answer([]),                                   # 메뉴판이 아님 → AI 가 빈 목록
    answer([{"original": "  ", "price": None}]),  # 이름이 빈 줄만
    "메뉴판이 아닙니다",                            # JSON 이 아님
    json.dumps({"menu": []}),                     # 모양이 틀림
    answer([{"original": "몸국", "price": 10000}]),  # 가격이 글자가 아님
])
def test_못_읽으면_다시_찍어_달라고_한다(client, with_key, use_reader, ai_text):
    use_reader(lambda *_: ai_text)
    res = post(client)
    assert res.status_code == 422 and res.json()["detail"] == "메뉴판을 다시 찍어 주세요"


def test_AI가_거절하면_다시_찍어_달라고_한다(client, with_key, use_reader):
    def refuse(*_):
        raise menu_decode.NotAMenu()

    use_reader(refuse)
    assert post(client).json()["detail"] == "메뉴판을 다시 찍어 주세요"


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
    use_reader(lambda *_: answer([{"original": "몸국", "price": None}]))
    assert post(client, media_type="image/gif").status_code == 422


# ---------- 계산 ----------
def test_메뉴는_60개까지만():
    many = answer([{"original": f"메뉴{i}", "price": None} for i in range(80)])
    assert len(menu_decode.parse_items(many)) == menu_decode.MAX_ITEMS


def test_빈_가격은_null():
    assert menu_decode.parse_items(answer([{"original": "빙떡", "price": "  "}])) == [{"original": "빙떡", "price": None}]


# ---------- AI 부르기(진짜 요청은 보내지 않음) ----------
def fake_response(stop_reason="end_turn", text=answer([{"original": "몸국", "price": None}])):
    return SimpleNamespace(stop_reason=stop_reason, content=[SimpleNamespace(type="text", text=text)])


def test_AI_요청은_사진을_먼저_JSON_모양으로_묻는다(monkeypatch):
    sent = {}

    class FakeMessages:
        def create(self, **kwargs):
            sent.update(kwargs)
            return fake_response()

    class FakeClient:
        def __init__(self, **kwargs):
            sent["client"] = kwargs
            self.beta = SimpleNamespace(messages=FakeMessages())

    monkeypatch.setattr(settings, "anthropic_api_key", "test-key")
    monkeypatch.setattr(menu_decode_ai.anthropic, "Anthropic", FakeClient)
    assert json.loads(menu_decode_ai.ask_claude_menu(PHOTO, "image/jpeg"))["items"][0]["original"] == "몸국"
    content = sent["messages"][0]["content"]
    assert content[0]["type"] == "image" and content[0]["source"]["data"] == PHOTO  # 사진이 글보다 먼저
    assert sent["output_config"]["format"]["schema"] == menu_decode_ai.MENU_SCHEMA
    assert sent["client"]["api_key"] == "test-key"  # 키는 서버 설정에서만


@pytest.mark.parametrize("stop_reason", ["refusal", "max_tokens"])
def test_AI가_거절하거나_답이_잘리면_NotAMenu(monkeypatch, stop_reason):
    monkeypatch.setattr(menu_decode_ai, "_ask", lambda *_: fake_response(stop_reason=stop_reason))
    with pytest.raises(menu_decode.NotAMenu):
        menu_decode_ai.ask_claude_menu(PHOTO, "image/jpeg")


def test_AI_연결_오류는_AIUnavailable(monkeypatch):
    def broken(*_):
        raise anthropic.APIConnectionError(request=httpx.Request("POST", "https://api.anthropic.com/v1/messages"))

    monkeypatch.setattr(menu_decode_ai, "_ask", broken)
    with pytest.raises(menu_decode.AIUnavailable):
        menu_decode_ai.ask_claude_menu(PHOTO, "image/jpeg")


# ---------- 가상 모드 (MENU_DECODE_MOCK=1, 비용 0원) ----------
@pytest.fixture
def mock_mode(monkeypatch):
    """가상 모드 켜기. 차례는 테스트마다 처음(1번째)부터."""
    monkeypatch.setattr(settings, "menu_decode_mock", True)
    monkeypatch.setattr(menu_decode.ask_mock, "calls", 0)


def test_가상_모드는_키_없이_성공과_실패를_차례로_준다(client, mock_mode):
    first, second, third = post(client), post(client), post(client)
    assert first.status_code == 200 and first.json()["mode"] == "mock"
    assert [i["original"] for i in first.json()["items"]] == ["몸국", "고기국수", "돔베고기 (중)", "빙떡"]
    assert first.json()["items"][-1] == {"original": "빙떡", "price": None}
    assert second.status_code == 422 and second.json()["detail"] == "메뉴판을 다시 찍어 주세요"
    assert third.status_code == 200


def test_가상_모드도_사진은_검사하고_차례를_쓰지_않는다(client, mock_mode):
    assert post(client, image="이건 사진이 아님!!").status_code == 422
    assert post(client).status_code == 200  # 틀린 사진은 차례에 들지 않아 다음은 여전히 1번째(성공)


def test_가상_모드는_정한_시간만큼_기다린다():
    waited = []
    reader = menu_decode.MockReader(sleep=waited.append)
    reader(PHOTO, "image/jpeg", delay=1.5)
    with pytest.raises(menu_decode.NotAMenu):
        reader(PHOTO, "image/jpeg", delay=1.5)
    reader(PHOTO, "image/jpeg")  # delay 0 이면 기다리지 않음
    assert waited == [1.5, 1.5]


def test_가상_모드면_진짜_AI_대신_가짜_AI를_쓴다(mock_mode, monkeypatch):
    from deps import get_menu_reader
    monkeypatch.setattr(settings, "menu_decode_mock_delay", 2.0)
    reader = get_menu_reader()
    assert reader.func is menu_decode.ask_mock and reader.keywords == {"delay": 2.0}


def test_가상_모드가_꺼져_있으면_진짜_AI를_쓴다():
    from deps import get_menu_reader
    assert get_menu_reader() is menu_decode_ai.ask_claude_menu


@pytest.mark.parametrize("raw, expected", [("", 1.5), ("3", 3.0), ("abc", 1.5), ("-1", 0.0), ("99", 10.0)])
def test_기다리는_시간_설정은_0에서_10초(monkeypatch, raw, expected):
    from config import _seconds
    monkeypatch.setenv("MENU_DECODE_MOCK_DELAY", raw)
    assert _seconds("MENU_DECODE_MOCK_DELAY", 1.5) == expected
