"""메뉴판 사진 읽기의 AI 부분 — Google Gemini(무료 키)에게 사진을 한 번 보여 주고 묻습니다.

- 키는 서버 환경변수 GEMINI_API_KEY 에서만 읽습니다(config.settings). 화면으로는 절대 보내지 않습니다.
- 답은 JSON 모양(READ_SCHEMA)으로만 받게 하고, 모양 검사는 services/menu_decode.parse_read 가 한 번 더 합니다.
- 메뉴가 사전에 있는지는 AI 에게 묻지 않습니다. AI 는 읽기만 하고, 비교는 서버(services/menu_match.py)가 합니다.
- 사진은 이 요청에만 쓰고 저장하지도, 로그에 남기지도 않습니다.
"""

import base64

from config import settings
from services.menu_decode import AIUnavailable

TIMEOUT_MS = 30_000  # 배포 서버(Vercel)의 함수 시간 안에 끝나게

SYSTEM_PROMPT = """너는 사진을 보고 식당 메뉴를 옮겨 적는 도구다.
1. kind: 사진이 식당 메뉴판(메뉴 이름이 적힌 판 · 종이 · 화면)이면 "menu", 글자 없이 음식만 찍혔으면 "food", 그 밖은 "other".
2. kind 가 menu 면 items 에 메뉴 이름과 가격을 사진에 적힌 그대로 옮긴다. 번역하거나 설명을 붙이거나 지어내지 않는다.
   가격이 안 보이면 price 는 null.
3. kind 가 food 면 food_guess 에 사진 속 음식의 한국어 이름 하나를 쓴다(예: "고기국수"). 모르면 빈 글자.
4. 글자를 읽을 수 없거나 확신이 없으면 지어내지 말고 items 를 비운다."""

# AI 답의 모양. 서버는 이 모양만 받습니다.
READ_SCHEMA = {
    "type": "object",
    "properties": {
        "kind": {"type": "string", "enum": ["menu", "food", "other"]},
        "items": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {"original": {"type": "string"}, "price": {"type": ["string", "null"]}},
                "required": ["original", "price"],
            },
        },
        "food_guess": {"type": "string"},
    },
    "required": ["kind", "items", "food_guess"],
}


def ask_gemini_menu(image_b64: str, media_type: str) -> str:
    """Gemini 에게 사진을 보여 주고 읽은 결과(JSON 글)를 돌려받습니다. 연결 · 키 · 한도 문제는 AIUnavailable."""
    from google import genai
    from google.genai import types

    client = genai.Client(api_key=settings.gemini_api_key, http_options=types.HttpOptions(timeout=TIMEOUT_MS))
    config = types.GenerateContentConfig(
        system_instruction=SYSTEM_PROMPT,
        response_mime_type="application/json",
        response_json_schema=READ_SCHEMA,
        temperature=0,  # 옮겨 적기라 매번 같은 답이 나오게
        thinking_config=types.ThinkingConfig(thinking_level="low"),  # 글자 읽기라 깊이 생각할 일이 적음(빠르고 쌈)
    )
    photo = types.Part.from_bytes(data=base64.b64decode(image_b64), mime_type=media_type)
    try:
        response = client.models.generate_content(
            model=settings.gemini_model, contents=[photo, "이 사진을 규칙대로 옮겨 적어 주세요."], config=config,
        )
    except Exception as error:  # 키 · 무료 한도(429) · AI 서버 · 시간 초과 — 어떤 실패든 화면은 "잠시 뒤 다시"(502)
        raise AIUnavailable() from error
    return response.text or ""
