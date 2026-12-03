"""메뉴판 사진 읽기의 AI 부분 — Google Gemini(무료 키)에게 사진을 한 번 보여 주고 묻습니다.

- Gemini 를 부르는 일은 공통 모듈(services/gemini.py)이 합니다. 여기는 무엇을 · 어떤 모양으로 물을지만 적습니다.
- 답은 JSON 모양(READ_SCHEMA)으로만 받게 하고, 모양 검사는 services/menu_decode.parse_read 가 한 번 더 합니다.
- 메뉴가 사전에 있는지는 AI 에게 묻지 않습니다. AI 는 읽기만 하고, 비교는 서버(services/menu_match.py)가 합니다.
- 사진은 이 요청에만 쓰고 저장하지도, 로그에 남기지도 않습니다.
"""

from services import gemini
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


def ask_gemini_menu(image_b64: str, media_type: str, api_key: str | None = None) -> str:
    """Gemini 에게 사진을 보여 주고 읽은 결과(JSON 글)를 돌려받습니다. 연결 · 키 · 한도 문제는 AIUnavailable.
    api_key 는 사용자 개인 키(없으면 서버 공통 키)."""
    try:
        text, _usage = gemini.ask_json(
            system=SYSTEM_PROMPT,
            contents=[gemini.image_part(image_b64, media_type), "이 사진을 규칙대로 옮겨 적어 주세요."],  # 사진이 먼저
            schema=READ_SCHEMA,
            temperature=0,  # 옮겨 적기라 매번 같은 답이 나오게
            timeout_ms=TIMEOUT_MS,
            api_key=api_key,
        )
    except gemini.GeminiError as error:
        raise AIUnavailable() from error
    return text
