"""메뉴판 사진 읽기의 AI 부분 — Anthropic Claude(비전)에게 사진을 한 번 보여 주고 묻습니다.

- 키는 서버 환경변수 ANTHROPIC_API_KEY 에서만 읽습니다(config.settings). 화면으로는 절대 보내지 않습니다.
- 답은 JSON 모양(output_config.format)으로만 받게 하고, 모양 검사는 services/menu_decode.parse_items 가 한 번 더 합니다.
- 사진은 이 요청에만 쓰고 저장하지도, 로그에 남기지도 않습니다.
"""

import anthropic

from config import settings
from services.menu_decode import AIUnavailable, NotAMenu

TIMEOUT_SECONDS = 50  # 배포 서버(Vercel)의 함수 시간 안에 끝나게

SYSTEM_PROMPT = """너는 식당 메뉴판 사진에서 메뉴 이름과 가격을 옮겨 적는 도구다.
규칙:
- 사진에 실제로 적힌 메뉴 이름과 가격만 옮긴다. 번역하거나 설명을 붙이거나 메뉴를 지어내지 않는다.
- original 에는 메뉴판에 적힌 글자 그대로(한글이면 한글) 쓴다. 가격도 적힌 모양 그대로(예: "10,000원", "12.0").
- 가격이 안 보이는 메뉴는 price 를 null 로 둔다.
- 사진이 메뉴판이 아니거나 글자를 읽을 수 없으면 items 를 빈 배열로 둔다."""

# AI 답의 모양. 서버는 이 모양만 받습니다.
MENU_SCHEMA = {
    "type": "object",
    "properties": {
        "items": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "original": {"type": "string"},
                    "price": {"anyOf": [{"type": "string"}, {"type": "null"}]},
                },
                "required": ["original", "price"],
                "additionalProperties": False,
            },
        }
    },
    "required": ["items"],
    "additionalProperties": False,
}


def ask_claude_menu(image_b64: str, media_type: str) -> str:
    """Claude 에게 사진을 보여 주고 메뉴 JSON 글을 돌려받습니다. 거절이면 NotAMenu."""
    client = anthropic.Anthropic(api_key=settings.anthropic_api_key, timeout=TIMEOUT_SECONDS, max_retries=1)
    try:
        response = _ask(client, image_b64, media_type)
    except anthropic.BadRequestError:
        raise NotAMenu() from None  # 사진을 AI 가 받지 못함(깨진 사진 등)
    except anthropic.APIError as error:  # 연결 · 시간 초과 · 키 · 한도 · AI 서버 오류
        raise AIUnavailable() from error
    if response.stop_reason in ("refusal", "max_tokens"):
        raise NotAMenu()  # 거절 · 답이 잘림 → "다시 찍어 주세요"
    return next((block.text for block in response.content if block.type == "text"), "")


def _ask(client: anthropic.Anthropic, image_b64: str, media_type: str):
    return client.beta.messages.create(
        model=settings.anthropic_model,
        max_tokens=8000,
        system=SYSTEM_PROMPT,
        # 글자 옮겨 적기라 깊이 생각할 일이 적어 effort 를 낮춰 빠르고 싸게.
        output_config={"effort": "low", "format": {"type": "json_schema", "schema": MENU_SCHEMA}},
        # 안전 검사로 거절되면 같은 요청을 다른 모델로 한 번 더(서버 쪽 대체 모델).
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",
        messages=[{
            "role": "user",
            "content": [
                {"type": "image", "source": {"type": "base64", "media_type": media_type, "data": image_b64}},
                {"type": "text", "text": "이 메뉴판의 메뉴 이름과 가격을 옮겨 적어 주세요."},
            ],
        }],
    )
