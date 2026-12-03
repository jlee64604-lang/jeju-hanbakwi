"""메뉴판 사진 읽기의 계산 부분. → POST /tamra/menu-decode

AI 에게 묻는 일은 services/menu_decode_ai.py 가 하고, 여기서는 그 앞뒤만 합니다.
  사진 검사(base64 · 크기) → AI 에게 묻기(주입받은 함수) → AI 답 검사(형식 · 빈 이름 · 개수)
DB · 네트워크를 직접 부르지 않으므로 AI 없이 테스트할 수 있습니다.
사진은 이 함수 안에서만 쓰고 어디에도 저장하지 않습니다.
"""

import base64
import binascii
import json

from pydantic import ValidationError

from schemas import MenuDecodeResult

MAX_IMAGE_BYTES = 4 * 1024 * 1024  # Vercel 요청 크기(4.5MB) 안에 들게
MAX_ITEMS = 60                     # 메뉴판 한 장에 이보다 많으면 잘라 냄(화면이 너무 길어지지 않게)

# 가상 모드(MENU_DECODE_MOCK=1)에서 AI 대신 돌려줄 답. 진짜 AI 답과 같은 JSON 글이라 검사도 똑같이 거칩니다.
MOCK_ANSWER = json.dumps({"items": [
    {"original": "몸국", "price": "10,000원"},
    {"original": "고기국수", "price": "9,000원"},
    {"original": "돔베고기 (중)", "price": "25,000원"},
    {"original": "빙떡", "price": None},
]}, ensure_ascii=False)


class BadImage(Exception):
    """base64 가 아니거나 빈 사진."""


class ImageTooLarge(Exception):
    """4MB 를 넘는 사진."""


class AIUnavailable(Exception):
    """AI 서버 오류 · 시간 초과 · 키 문제. 사용자는 잠시 뒤 다시 시도."""


class NotAMenu(Exception):
    """메뉴판이 아니거나 글자를 읽지 못함. AI 가 빈 목록 · 형식이 틀린 답 · 거절을 준 경우."""


def check_image(image_b64: str) -> int:
    """사진이 base64 로 읽히고 크기가 맞는지 봅니다. 사진 크기(바이트)를 돌려줍니다."""
    try:
        raw = base64.b64decode(image_b64, validate=True)
    except (binascii.Error, ValueError):
        raise BadImage() from None
    if not raw:
        raise BadImage()
    if len(raw) > MAX_IMAGE_BYTES:
        raise ImageTooLarge()
    return len(raw)


def parse_items(text: str) -> list[dict]:
    """AI 의 글(JSON) → 검사를 통과한 메뉴 목록. 모양이 틀리거나 남는 것이 없으면 NotAMenu."""
    try:
        result = MenuDecodeResult.model_validate(json.loads(text))
    except (json.JSONDecodeError, ValidationError, TypeError):
        raise NotAMenu() from None
    items = []
    for item in result.items:
        name = item.original.strip()
        if not name:
            continue  # 이름이 빈 줄은 버림
        price = (item.price or "").strip() or None
        items.append({"original": name, "price": price})
    if not items:
        raise NotAMenu()
    return items[:MAX_ITEMS]


def ask_mock(image_b64: str, media_type: str) -> str:
    """가상 모드의 '가짜 AI'. 사진을 보지 않고 늘 같은 샘플 메뉴를 돌려줍니다(비용 0원)."""
    return MOCK_ANSWER


def decode_menu(image_b64: str, media_type: str, ask) -> dict:
    """사진 → {"items": [...]}. ask(image_b64, media_type) 는 AI 의 글(JSON)을 돌려주거나 NotAMenu 를 냅니다."""
    check_image(image_b64)
    return {"items": parse_items(ask(image_b64, media_type))}
