"""Gemini 공통 모듈(services/gemini.py) — 진짜 Gemini 는 부르지 않고 가짜 클라이언트로 확인합니다.
메뉴 디코더와 AI 신탁 플래너가 이 모듈 하나로 부르는지도 확인합니다."""

import base64
from types import SimpleNamespace

import pytest

from config import settings
from services import gemini, menu_decode, menu_decode_ai, tamra_oracle_ai

PHOTO = base64.b64encode(b"\xff\xd8\xff fake").decode()


def fake_client(monkeypatch, sent, text='{"ok": true}', error=None, meta=None):
    """google.genai.Client 를 가짜로 바꿉니다. 보낸 것은 sent 에 모읍니다."""
    from google import genai

    class Models:
        def generate_content(self, **kwargs):
            sent.update(kwargs)
            if error:
                raise error
            return SimpleNamespace(text=text, usage_metadata=meta)

    def client(**kwargs):
        sent["client"] = kwargs
        return SimpleNamespace(models=Models())

    monkeypatch.setattr(genai, "Client", client)


META = SimpleNamespace(prompt_token_count=100, candidates_token_count=20, thoughts_token_count=5, total_token_count=125)


# ---------- 공통 모듈 ----------
def test_한_번_묻고_글과_사용량을_준다(monkeypatch):
    sent = {}
    monkeypatch.setattr(settings, "gemini_api_key", "test-key")
    fake_client(monkeypatch, sent, meta=META)
    text, used = gemini.ask_json(system="규칙", contents="질문", schema={"type": "object"}, temperature=0, timeout_ms=1234)
    assert text == '{"ok": true}'
    assert used == {"ai_calls": 1, "tokens_in": 100, "tokens_out": 25, "tokens_total": 125}  # 생각한 토큰은 출력에
    cfg = sent["config"]
    assert cfg.system_instruction == "규칙" and cfg.response_mime_type == "application/json"
    assert cfg.response_json_schema == {"type": "object"} and cfg.temperature == 0
    assert sent["contents"] == "질문" and sent["model"] == settings.gemini_model
    assert sent["client"]["api_key"] == "test-key"  # 키는 서버 설정에서만
    assert sent["client"]["http_options"].timeout == 1234


def test_실패는_GeminiError_하나로(monkeypatch):
    fake_client(monkeypatch, {}, error=RuntimeError("429 RESOURCE_EXHAUSTED"))
    with pytest.raises(gemini.GeminiError) as caught:
        gemini.ask_json(system="규칙", contents="질문")
    assert caught.value.usage == gemini.empty_usage()  # 사용량 기록용(그때까지 쓴 양)
    assert caught.value.__cause__ is None  # 원래 오류(키가 섞일 수 있음)를 붙이지 않음


def busy_then_ok(monkeypatch, tried, error):
    """처음 부른 모델은 error 로 실패, 그다음 모델은 성공하는 가짜 클라이언트."""
    from google import genai

    class Models:
        def generate_content(self, **kwargs):
            tried.append(kwargs["model"])
            if len(tried) == 1:
                raise error
            return SimpleNamespace(text='{"ok": 2}', usage_metadata=None)

    monkeypatch.setattr(genai, "Client", lambda **kw: SimpleNamespace(models=Models()))


def server_error(code):
    from google.genai import errors

    return errors.ServerError(code, {"error": {"code": code, "message": "busy", "status": "UNAVAILABLE"}})


@pytest.mark.parametrize("code", [503, 504])
def test_기본_모델이_바쁘면_대체_모델로(monkeypatch, code):
    tried = []
    monkeypatch.setattr(settings, "gemini_model", "main-model")
    monkeypatch.setattr(settings, "gemini_fallback_model", "lite-model")
    busy_then_ok(monkeypatch, tried, server_error(code))
    text, used = gemini.ask_json(system="규칙", contents="질문")
    assert tried == ["main-model", "lite-model"] and text == '{"ok": 2}' and used["ai_calls"] == 1


def client_error(code):
    from google.genai import errors

    return errors.ClientError(code, {"error": {"code": code, "message": "x", "status": "X"}})


def test_무료_한도_429도_대체_모델로(monkeypatch):
    tried = []
    monkeypatch.setattr(settings, "gemini_fallback_model", "lite-model")
    busy_then_ok(monkeypatch, tried, client_error(429))   # 한도는 모델마다 따로라 다른 모델은 될 수 있음
    assert gemini.ask_json(system="규칙", contents="질문")[0] == '{"ok": 2}' and len(tried) == 2


@pytest.mark.parametrize("code", [400, 403, 404])
def test_키_오류_모델_이름_오류는_다시_묻지_않는다(monkeypatch, code):
    tried = []
    monkeypatch.setattr(settings, "gemini_fallback_model", "lite-model")
    busy_then_ok(monkeypatch, tried, client_error(code))
    with pytest.raises(gemini.GeminiError):
        gemini.ask_json(system="규칙", contents="질문")
    assert len(tried) == 1


def test_대체_모델_여럿을_차례로(monkeypatch):
    from google import genai

    tried = []

    class Models:
        def generate_content(self, **kwargs):
            tried.append(kwargs["model"])
            if kwargs["model"] != "lite-b":
                raise server_error(503)
            return SimpleNamespace(text='{"ok": 3}', usage_metadata=None)

    monkeypatch.setattr(genai, "Client", lambda **kw: SimpleNamespace(models=Models()))
    monkeypatch.setattr(settings, "gemini_model", "main-model")
    monkeypatch.setattr(settings, "gemini_fallback_model", "lite-a, lite-b")
    assert gemini.ask_json(system="규칙", contents="질문")[0] == '{"ok": 3}'
    assert tried == ["main-model", "lite-a", "lite-b"]


def test_대체_모델도_바쁘면_GeminiError(monkeypatch):
    sent = {}
    monkeypatch.setattr(settings, "gemini_fallback_model", "lite-model")
    fake_client(monkeypatch, sent, error=server_error(503))
    with pytest.raises(gemini.GeminiError):
        gemini.ask_json(system="규칙", contents="질문")
    assert sent["model"] == "lite-model"  # 마지막으로 대체 모델까지 물어봄


def test_대체_모델이_비었거나_같으면_기본_하나만(monkeypatch):
    monkeypatch.setattr(settings, "gemini_model", "main-model")
    monkeypatch.setattr(settings, "gemini_fallback_model", "")
    assert gemini.models_to_try() == ["main-model"]
    monkeypatch.setattr(settings, "gemini_fallback_model", "main-model")
    assert gemini.models_to_try() == ["main-model"]
    monkeypatch.setattr(settings, "gemini_fallback_model", " a , ,main-model, b ,a")   # 빈 칸 · 겹침은 뺌
    assert gemini.models_to_try() == ["main-model", "a", "b"]


def test_빈_답은_빈_글(monkeypatch):
    fake_client(monkeypatch, {}, text=None)
    assert gemini.ask_json(system="규칙", contents="질문")[0] == ""


def test_사진_조각():
    part = gemini.image_part(PHOTO, "image/png")
    assert part.inline_data.data == base64.b64decode(PHOTO) and part.inline_data.mime_type == "image/png"


# ---------- 두 기능이 공통 모듈을 씀 ----------
def test_메뉴_디코더는_공통_모듈로_사진을_묻는다(monkeypatch):
    calls = []
    monkeypatch.setattr(gemini, "ask_json", lambda **kw: calls.append(kw) or ('{"kind": "other"}', gemini.empty_usage()))
    assert menu_decode_ai.ask_gemini_menu(PHOTO, "image/jpeg") == '{"kind": "other"}'
    kw = calls[0]
    assert kw["schema"] == menu_decode_ai.READ_SCHEMA and kw["temperature"] == 0
    assert kw["contents"][0].inline_data.mime_type == "image/jpeg"  # 사진이 먼저


def test_메뉴_디코더는_Gemini_실패를_AIUnavailable로(monkeypatch):
    def fail(**_):
        raise gemini.GeminiError(gemini.empty_usage())

    monkeypatch.setattr(gemini, "ask_json", fail)
    with pytest.raises(menu_decode.AIUnavailable):
        menu_decode_ai.ask_gemini_menu(PHOTO, "image/jpeg")


def test_AI_신탁_플래너는_공통_모듈로_글과_사용량을_받는다(monkeypatch):
    calls = []
    monkeypatch.setattr(gemini, "ask_json", lambda **kw: calls.append(kw) or ("신탁", {"ai_calls": 1}))
    assert tamra_oracle_ai.ask_gemini_oracle("프롬프트") == ("신탁", {"ai_calls": 1})
    assert calls[0]["contents"] == "프롬프트" and calls[0]["system"] == tamra_oracle_ai.SYSTEM_PROMPT
    assert calls[0]["temperature"] == 0.7


def test_AI_신탁_플래너는_실패해도_사용량을_남긴다(monkeypatch):
    """AiOracle 은 오류의 usage 를 읽어 기록하고 규칙 방식으로 넘깁니다(그 동작이 그대로인지)."""
    def fail(**_):
        raise gemini.GeminiError({"ai_calls": 0, "tokens_in": 0, "tokens_out": 0, "tokens_total": 0})

    monkeypatch.setattr(gemini, "ask_json", fail)
    with pytest.raises(gemini.GeminiError) as caught:
        tamra_oracle_ai.ask_gemini_oracle("프롬프트")
    assert caught.value.usage["ai_calls"] == 0
