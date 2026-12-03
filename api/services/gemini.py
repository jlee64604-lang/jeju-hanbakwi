"""Gemini 를 부르는 공통 모듈 — 메뉴판 읽기(메뉴 디코더) · AI 신탁 플래너(챗봇)가 함께 씁니다.

왜 따로 두나: 기능마다 클라이언트 만들기 · 설정 · 시간 제한 · 사용량 세기 · 오류 처리를 따로 쓰면
고칠 곳이 여러 군데가 되고 기능마다 조금씩 달라집니다. 여기 한 곳에서 같은 규칙으로 부릅니다.

- 공통 키는 서버 설정(GEMINI_API_KEY)에서만 읽습니다. 화면으로는 절대 보내지 않습니다.
- 사용자 개인 키(api_key)를 주면 그 키로 부릅니다. 이 요청에만 쓰고 저장 · 출력하지 않습니다(오류 글에도 넣지 않음).
- 무료 횟수 · 1분 제한 · 봇 확인 같은 이용 규칙은 services/ai_guard.py 가 정하고, 두 기능이 같은 규칙을 씁니다.
- 답은 늘 JSON 글로 받습니다(schema 를 주면 그 모양으로 고정). 모양 검사는 부르는 쪽이 한 번 더 합니다.
- 기본 모델이 몰려서(503) · 늦어서(504) · 한도 초과(429)로 못 답하면 대체 모델들(GEMINI_FALLBACK_MODEL)에 차례로 묻습니다.
- 어떤 실패든(키 · 무료 한도 · AI 서버 · 시간 초과) GeminiError 하나로 바꿔 올립니다. 그때까지 쓴 양(usage)을 담습니다.
- 사진 · 글은 이 요청에만 쓰고 저장하지도, 로그에 남기지도 않습니다.
- AI 일정 짜기(services/plan_ai.py)는 도구를 여러 번 주고받는 구조라 따로 두고, 토큰 세기(add_tokens)만 함께 씁니다.
"""

import base64
import logging

from config import settings

log = logging.getLogger(__name__)

AI_TIMEOUT_MS = 20_000  # 한 번 묻는 데 기다리는 최대 시간(ms). 배포 서버(Vercel) 함수 시간 안에 끝나게


class GeminiError(Exception):
    """Gemini 를 부르지 못함. usage 에 그때까지 쓴 양(사용량 기록용)을 담습니다."""

    def __init__(self, usage: dict):
        super().__init__("Gemini 를 부르지 못했습니다.")
        self.usage = usage


def empty_usage() -> dict:
    """사용량 기록 한 줄의 빈 모양(ai_usage 표의 칸과 같음)."""
    return {"ai_calls": 0, "tokens_in": 0, "tokens_out": 0, "tokens_total": 0}


def add_tokens(used: dict, meta) -> None:
    """AI 응답 한 번이 알려 준 토큰 수를 더합니다. (생각하는 데 쓴 토큰은 출력에 넣습니다)"""
    used["ai_calls"] += 1
    if meta is None:
        return
    used["tokens_in"] += meta.prompt_token_count or 0
    used["tokens_out"] += (meta.candidates_token_count or 0) + (meta.thoughts_token_count or 0)
    used["tokens_total"] += meta.total_token_count or 0


def image_part(image_b64: str, media_type: str):
    """base64 사진 → Gemini 에게 줄 사진 조각. (사진은 글보다 먼저 넣는 것이 잘 읽힙니다)"""
    from google.genai import types

    return types.Part.from_bytes(data=base64.b64decode(image_b64), mime_type=media_type)


def ask_json(
    *,
    system: str,
    contents,
    schema: dict | None = None,
    temperature: float = 0.7,
    thinking: str = "low",
    timeout_ms: int = AI_TIMEOUT_MS,
    api_key: str | None = None,
) -> tuple[str, dict]:
    """Gemini 에게 한 번 묻고 (JSON 글, 사용량)을 돌려줍니다.

    system      지켜야 할 규칙(시스템 지시)
    contents    물을 것 — 글 하나, 또는 [사진 조각, 글] 처럼 여러 개
    schema      답의 JSON 모양(주면 그 모양으로만 답함)
    temperature 0 이면 매번 같은 답(옮겨 적기), 높을수록 글이 다양해짐(신탁 글)
    thinking    생각하는 깊이(low · medium · high). 낮을수록 빠르고 쌈
    api_key     사용자 개인 키(없으면 서버 공통 키). 이 요청에만 씀
    """
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=api_key or settings.gemini_api_key, http_options=types.HttpOptions(timeout=timeout_ms))
    config = types.GenerateContentConfig(
        system_instruction=system,
        response_mime_type="application/json",
        response_json_schema=schema,
        temperature=temperature,
        thinking_config=types.ThinkingConfig(thinking_level=thinking),
    )
    used = empty_usage()
    for model in models_to_try():
        try:
            response = client.models.generate_content(model=model, contents=contents, config=config)
            break
        except Exception as error:  # 키 · 무료 한도(429) · AI 서버 · 시간 초과 — 부르는 쪽은 하나로 받아 처리
            if is_busy(error):
                # 모델 이름만 남깁니다(오류 글은 남기지 않음 — 키가 섞일 수 있어서).
                log.warning("Gemini 모델 %s 이 답하지 못함(%s) — 다음 모델로", model, getattr(error, "code", "?"))
                continue
            # 원래 오류는 붙이지 않습니다(from None). 오류 글에 키가 섞여 로그에 남는 일을 막으려고.
            raise GeminiError(used) from None
    else:
        raise GeminiError(used)
    add_tokens(used, response.usage_metadata)
    return response.text or "", used


def models_to_try() -> list[str]:
    """기본 모델 → 대체 모델들(쉼표로 여럿) 순서. 빈 칸 · 겹치는 이름은 뺍니다."""
    models = [settings.gemini_model]
    for name in settings.gemini_fallback_model.split(","):
        name = name.strip()
        if name and name not in models:
            models.append(name)
    return models


def is_busy(error: Exception) -> bool:
    """다른 모델로 다시 물어볼 만한 실패인지.
    - 5xx: Google 쪽이 바쁨(503 몰림 · 504 시간 초과 · 500)
    - 429: 그 모델의 무료 한도 초과 — 한도는 모델마다 따로라 다른 모델은 될 수 있음
    키가 틀림(400 · 403) · 모델 이름 틀림(404)은 다른 모델로 물어도 같거나 설정 문제라 다시 묻지 않습니다."""
    from google.genai import errors

    return isinstance(error, errors.ServerError) or (isinstance(error, errors.ClientError) and error.code == 429)
