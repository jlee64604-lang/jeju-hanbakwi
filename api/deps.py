"""주소(라우터)들이 함께 쓰는 "주입할 것"들. (의존성 주입)

FastAPI 의 Depends(...) 에 넣는 함수입니다. 주소는 "무엇이 필요한지"만 적고,
실제로 무엇을 줄지는 여기서 정합니다. 그래서 테스트에서는 가짜로 바꿔 끼울 수 있습니다.

  DB           → repo.get_repo
  로그인 확인  → auth.get_current_user
  날씨         → 아래 get_weather_service
  AI 에게 묻기 → 아래 get_ai_asker · get_key_checker · get_tamra_oracle_asker · get_menu_reader
  AI 기능의 문 → 아래 guard_ai (AI 신탁 · 메뉴판 읽기가 함께 지나는 로그인 · 출처 · 봇 확인 · 1분 제한)
"""

from dataclasses import dataclass
from datetime import datetime
from functools import partial
from typing import Annotated

from fastapi import Depends, Header, Request

from auth import get_active_user
from config import settings
from repo import get_repo
from schemas import User
from services import ai_guard, menu_decode, menu_decode_ai, oracle_chat_ai, plan_ai, tamra_dialect_ai, tamra_oracle_ai, weather

# 사용자 개인 Gemini 키의 모양(영문 · 숫자 · _ · - · . 20~200자). 맞는 키인지는 Gemini 가 판단합니다.
USER_KEY_PATTERN = r"^[A-Za-z0-9_.\-]{20,200}$"


def get_weather_service():
    """날씨를 가져오는 함수를 돌려줍니다. (테스트에서는 가짜 날씨 함수로 바꿉니다)"""
    return weather.get_weather


def get_ai_asker():
    """AI 에게 일정을 묻는 함수를 돌려줍니다. (테스트에서는 가짜 AI 로 바꿉니다)"""
    return plan_ai.ask_gemini


def get_key_checker():
    """AI 키가 쓸 수 있는 키인지 확인하는 함수를 돌려줍니다. (테스트에서는 가짜로 바꿉니다)"""
    return plan_ai.check_gemini_key


def get_tamra_oracle_asker():
    """AI 신탁 플래너가 AI 에게 묻는 함수를 돌려줍니다. (테스트에서는 가짜 AI 로 바꿉니다)"""
    return tamra_oracle_ai.ask_gemini_oracle


def get_oracle_chat_understander():
    """STEP 4 1단계(문장 → 조건 JSON)에서 AI 에게 묻는 함수. 가상 모드(ORACLE_CHAT_MOCK=1)면 낱말로 알아듣는 가짜.
    (테스트에서는 가짜 AI 로 바꿉니다)"""
    if settings.oracle_chat_mock:
        return oracle_chat_ai.mock_understand
    return oracle_chat_ai.ask_gemini_understand


def get_oracle_chat_recommender():
    """STEP 4 2단계(조건 + 타무라 후보 → 일정)에서 AI 에게 묻는 함수. 가상 모드면 후보를 순서대로 채우는 가짜."""
    if settings.oracle_chat_mock:
        return oracle_chat_ai.mock_recommend
    return oracle_chat_ai.ask_gemini_recommend


def get_menu_reader():
    """메뉴판 사진을 읽는 함수(Gemini)를 돌려줍니다. 가상 모드(MENU_DECODE_MOCK=1)면 AI 를 부르지 않는 샘플 함수.
    (테스트에서는 가짜 AI 로 바꿉니다)"""
    if settings.menu_decode_mock:
        return partial(menu_decode.ask_mock, delay=settings.menu_decode_mock_delay)
    return menu_decode_ai.ask_gemini_menu


def get_dialect_translator():
    """제주 말을 번역하는 함수(Gemini). 가상 모드(DIALECT_TRANSLATE_MOCK=1)면 AI 를 부르지 않는 함수. (테스트에서는 가짜로 바꿉니다)"""
    if settings.dialect_translate_mock:
        return partial(tamra_dialect_ai.ask_mock, delay=settings.dialect_translate_mock_delay)
    return tamra_dialect_ai.ask_gemini_translate


def get_dialect_listener():
    """말 소리를 듣고 번역하는 함수(Gemini). 가상 모드(DIALECT_TRANSLATE_MOCK=1)면 소리를 듣지 않는 함수. (테스트에서는 가짜로 바꿉니다)"""
    if settings.dialect_translate_mock:
        return partial(tamra_dialect_ai.ask_mock_listen, delay=settings.dialect_translate_mock_delay)
    return tamra_dialect_ai.ask_gemini_listen


@dataclass
class AiTicket:
    """AI 기능의 문을 통과한 요청 — 누가(user) · 어떤 키로(user_key, 없으면 서버 공통 키) · 언제(now)."""
    user: User
    user_key: str | None
    now: datetime

    @property
    def free(self) -> bool:
        """서버 공통 키로 부르는가(그러면 무료 횟수를 검사 · 차감)."""
        return not self.user_key


def client_ip(request: Request) -> str | None:
    """요청한 사람의 IP. Vercel 은 앞단에서 X-Forwarded-For 첫 칸에 적어 줍니다."""
    forwarded = request.headers.get("x-forwarded-for", "")
    if forwarded:
        return forwarded.split(",")[0].strip() or None
    return request.client.host if request.client else None


def guard_ai(
    request: Request,
    user: User = Depends(get_active_user),  # 로그인(없으면 401) · 이용 정지(403)
    repo=Depends(get_repo),
    user_key: Annotated[str | None, Header(alias="X-Gemini-Key", pattern=USER_KEY_PATTERN)] = None,
    turnstile: Annotated[str | None, Header(alias="X-Turnstile-Token", max_length=4096)] = None,
) -> AiTicket:
    """AI 신탁 · 메뉴판 읽기가 Gemini 를 부르기 전에 함께 지나는 문. 막히면 ai_guard.AiLimitError(code · retry_after).
    무료 횟수는 서버 공통 키를 쓸 때만 각 주소가 ai_guard.check_quota 로 검사하고, 성공한 뒤 consume 으로 차감합니다."""
    origin = request.headers.get("origin")
    ip = client_ip(request)
    ai_guard.check_origin(origin)
    ai_guard.verify_turnstile(turnstile, ip, origin)
    now = ai_guard.now_utc()
    ai_guard.check_rate(repo, user.id, ip, now)
    return AiTicket(user=user, user_key=user_key, now=now)
