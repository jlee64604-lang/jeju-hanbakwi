"""메뉴판 사진 읽기의 계산 부분. → POST /tamra/menu-decode

AI 에게 묻는 일은 services/menu_decode_ai.py(Gemini) 가 하고, 여기서는 그 앞뒤만 합니다.
  사진 검사(base64 · 크기) → AI 에게 묻기(주입받은 함수) → AI 답 검사(사진 종류 · 형식 · 빈 이름 · 개수)
  → 줄마다 메뉴 사전과 비교(services/menu_match.py) → 성공 · 확인 필요 · 실패
DB · 네트워크를 직접 부르지 않으므로 AI 없이 테스트할 수 있습니다.
사진은 이 함수 안에서만 쓰고 어디에도 저장하지 않습니다.
"""

import base64
import binascii
import json
import threading
import time

from typing import Literal

from pydantic import BaseModel, ValidationError

from services.menu_match import match_line

MAX_IMAGE_BYTES = 4 * 1024 * 1024  # Vercel 요청 크기(4.5MB) 안에 들게
MAX_ITEMS = 60                     # 메뉴판 한 장에 이보다 많으면 잘라 냄(화면이 너무 길어지지 않게)

# 가상 모드(MENU_DECODE_MOCK=1)에서 AI 대신 차례로 돌려줄 세 장면. 진짜 AI 답과 같은 JSON 글이라
# 검사 · 사전 비교도 똑같이 거칩니다(그래서 3가지 결과가 진짜 계산으로 나옴).
MOCK_ANSWERS = [
    json.dumps({"kind": "menu", "food_guess": "", "items": [   # 1. 메뉴판: 성공 · 확인 필요 · 실패가 함께
        {"original": "몸국", "price": "10,000원"},              # 사전 이름 → 성공
        {"original": "궤기국수", "price": "9,000원"},           # 별칭 → 성공
        {"original": "돔베고기 (중)", "price": "25,000원"},     # 괄호 → 성공
        {"original": "전복밥", "price": "15,000원"},            # 중간 유사도 → 확인 필요(전복죽 · 전복구이)
        {"original": "한라산 짜장면", "price": "8,000원"},      # 사전에 없음 → 실패
    ]}, ensure_ascii=False),
    json.dumps({"kind": "food", "food_guess": "국수 한 그릇 — 고기국수 같음", "items": []}, ensure_ascii=False),  # 2. 음식 사진
    json.dumps({"kind": "other", "food_guess": "", "items": []}, ensure_ascii=False),   # 3. 관계없는 사진 → 422
]


class _AiLine(BaseModel):
    original: str
    price: str | None = None


class _AiRead(BaseModel):
    """AI 가 돌려줘야 하는 모양(menu_decode_ai.READ_SCHEMA 와 같음)."""
    kind: Literal["menu", "food", "other"]
    items: list[_AiLine] = []
    food_guess: str | None = None


class BadImage(Exception):
    """base64 가 아니거나 빈 사진."""


class ImageTooLarge(Exception):
    """4MB 를 넘는 사진."""


class AIUnavailable(Exception):
    """AI 서버 오류 · 시간 초과 · 키 문제. 사용자는 잠시 뒤 다시 시도."""


class NotAMenu(Exception):
    """메뉴판 · 음식 사진이 아니거나 메뉴를 하나도 읽지 못함(형식이 틀린 AI 답 포함). 화면: 메뉴판을 다시 찍어 주세요."""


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


def parse_read(text: str) -> tuple[str, list[dict]]:
    """AI 의 글(JSON) → (사진 종류, 비교할 줄들). 줄은 {"original", "price", "as_guess"}.
    관계없는 사진 · 모양이 틀린 답 · 남는 줄이 없으면 NotAMenu."""
    try:
        read = _AiRead.model_validate(json.loads(text))
    except (json.JSONDecodeError, ValidationError, TypeError):
        raise NotAMenu() from None
    if read.kind == "menu":
        lines = []
        for item in read.items:
            name = item.original.strip()
            if name:  # 이름이 빈 줄은 버림
                lines.append({"original": name, "price": (item.price or "").strip() or None, "as_guess": False})
        lines = lines[:MAX_ITEMS]
    elif read.kind == "food":
        guess = (read.food_guess or "").strip()
        lines = [{"original": guess, "price": None, "as_guess": True}] if guess else []  # 추측이라 확인 필요로
    else:
        lines = []
    if not lines:
        raise NotAMenu()
    return read.kind, lines


class MockReader:
    """가상 모드의 '가짜 AI'(비용 0원). 사진은 보지 않고, 실제처럼 겪어 보도록
    부를 때마다 메뉴판 → 음식 사진 → 관계없는 사진 … 차례로 답하고, 답하기 전에 delay 초 기다립니다(AI 가 읽는 시간 흉내).
    차례는 이 서버가 켜져 있는 동안 셉니다. 여러 요청이 동시에 와도 차례가 꼬이지 않게 잠급니다."""

    def __init__(self, sleep=time.sleep):
        self.calls = 0
        self._lock = threading.Lock()
        self._sleep = sleep

    def __call__(self, image_b64: str, media_type: str, delay: float = 0.0, api_key: str | None = None) -> str:
        with self._lock:
            self.calls += 1
            turn = self.calls
        if delay > 0:
            self._sleep(delay)
        return MOCK_ANSWERS[(turn - 1) % len(MOCK_ANSWERS)]


ask_mock = MockReader()


def decode_menu(image_b64: str, media_type: str, ask) -> dict:
    """사진 → {"kind", "items": [줄마다 사전 비교 결과]}.
    ask(image_b64, media_type) 는 AI 의 글(JSON)을 돌려주거나 NotAMenu · AIUnavailable 을 냅니다."""
    check_image(image_b64)
    kind, lines = parse_read(ask(image_b64, media_type))
    items = [
        {"original": line["original"], "price": line["price"], **match_line(line["original"], as_guess=line["as_guess"])}
        for line in lines
    ]
    return {"kind": kind, "items": items}
