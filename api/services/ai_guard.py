"""AI 기능(AI 신탁 플래너 · 메뉴판 읽기)이 함께 지키는 규칙 — 무료 횟수 · 1분 제한 · 봇 확인 · 요청 출처.

두 기능 모두 Gemini 를 부르기 전에 같은 문(deps.guard_ai)을 지나고, 성공한 뒤에만 consume() 으로 1회를 차감합니다.
규칙의 숫자는 아래 상수에서만 바꿉니다. 화면(웹 · 앱)은 숫자를 따로 갖지 않고 GET /tamra/ai-quota 로 받습니다.

저장하는 것(개인정보 최소): 사용자 id · 날짜 · 쓴 횟수, 1분 제한용 기록(사용자 id 또는 되돌릴 수 없게 바꾼 IP · 시각, 10분 뒤 지움).
질문 글 · 사진 · 개인 키는 저장하지도, 로그에 남기지도 않습니다.
"""

import hashlib
import logging
import re
from datetime import datetime, timedelta, timezone

import httpx

from config import settings

log = logging.getLogger("ai_guard")

# ── 규칙의 숫자: 여기만 바꾸면 됩니다 ──
FREE_DAILY_LIMIT = 5      # 로그인한 사용자 1명당 하루 무료 이용 횟수(두 기능 합산)
USER_PER_MINUTE = 5       # 사용자 1명이 1분에 부를 수 있는 횟수(개인 키 사용 중에도)
IP_PER_MINUTE = 10        # 같은 IP 에서 1분에 부를 수 있는 횟수
MAX_CHAT_CHARS = 500      # AI 신탁 자유 입력(note) 글자 수

KST = timezone(timedelta(hours=9))   # 무료 횟수는 한국 시간 자정에 다시 채웁니다
WINDOW_SECONDS = 60                  # 1분 제한의 창
FORGET_SECONDS = 600                 # 1분 제한 기록은 10분이 지나면 지웁니다
TURNSTILE_VERIFY_URL = "https://challenges.cloudflare.com/turnstile/v0/siteverify"
LOCAL_ORIGIN = re.compile(r"http://(localhost|127\.0\.0\.1|10\.0\.2\.2)(:\d+)?$")  # main.py 의 CORS 와 같은 규칙


class AiLimitError(Exception):
    """AI 기능을 지금 쓸 수 없음. 화면이 다음 행동을 고를 수 있게 code 와 retry_after(초)를 담습니다."""

    def __init__(self, status: int, code: str, message: str, retry_after: int | None = None):
        super().__init__(message)
        self.status, self.code, self.message, self.retry_after = status, code, message, retry_after


# ---------- 날짜 ----------
def now_utc() -> datetime:
    return datetime.now(timezone.utc)


def today_kst(now: datetime) -> str:
    """무료 횟수를 세는 날짜(한국 날짜)."""
    return now.astimezone(KST).date().isoformat()


def resets_at(now: datetime) -> datetime:
    """다음 한국 자정(무료 횟수가 다시 채워지는 때)."""
    local = now.astimezone(KST)
    return (local + timedelta(days=1)).replace(hour=0, minute=0, second=0, microsecond=0)


# ---------- 요청 출처 · 봇 확인 ----------
def check_origin(origin: str | None) -> None:
    """브라우저 요청은 우리 사이트 주소에서 온 것만. Origin 이 없으면(앱 등) 로그인 · 1분 제한으로만 막습니다."""
    if origin is None:
        return
    if origin in settings.allowed_origins or LOCAL_ORIGIN.match(origin):
        return
    raise AiLimitError(403, "bad_origin", "허용되지 않은 곳에서 온 요청이에요.")


def _siteverify(secret: str, token: str, ip: str | None) -> dict:
    """Cloudflare 에 토큰이 맞는지 묻습니다. (테스트에서는 가짜로 바꿉니다)"""
    data = {"secret": secret, "response": token}
    if ip:
        data["remoteip"] = ip
    return httpx.post(TURNSTILE_VERIFY_URL, data=data, timeout=10).json()


def verify_turnstile(token: str | None, ip: str | None, origin: str | None) -> None:
    """브라우저 요청은 Turnstile(무료 봇 확인)을 통과해야 합니다.
    서버에 비밀 키가 없으면 건너뛰고(로컬 개발), Origin 이 없는 앱 요청도 건너뜁니다(앱에는 Turnstile 이 없음)."""
    if not settings.turnstile_secret_key or origin is None:
        return
    if not token:
        raise AiLimitError(403, "bot_check_failed", "사람인지 확인이 필요해요. 확인 상자를 다시 눌러 주세요.")
    try:
        ok = bool(_siteverify(settings.turnstile_secret_key, token, ip).get("success"))
    except Exception as error:  # Cloudflare 에 닿지 못하면 막아 둡니다(봇이 그 틈을 쓰지 못하게)
        log.warning("Turnstile 확인 실패: %s", error)
        ok = False
    if not ok:
        raise AiLimitError(403, "bot_check_failed", "사람인지 확인하지 못했어요. 확인 상자를 다시 눌러 주세요.")


# ---------- 1분 제한 ----------
def ip_bucket(ip: str) -> str:
    """IP 를 그대로 적지 않고 되돌릴 수 없게 바꾼 값으로(개인정보 최소)."""
    digest = hashlib.sha256(f"{settings.rate_limit_salt}:{ip}".encode()).hexdigest()[:32]
    return f"ip:{digest}"


def check_rate(repo, user_id: str, ip: str | None, now: datetime) -> None:
    """사용자별 · IP 별 1분 제한. 넘으면 1분 뒤 다시 시도하라고 알려 줍니다."""
    now_iso = now.isoformat()
    window = (now - timedelta(seconds=WINDOW_SECONDS)).isoformat()
    forget = (now - timedelta(seconds=FORGET_SECONDS)).isoformat()
    checks = [(f"user:{user_id}", USER_PER_MINUTE)]
    if ip:
        checks.append((ip_bucket(ip), IP_PER_MINUTE))
    for bucket, limit in checks:
        if repo.rate_hit(bucket, now_iso, window, forget) > limit:
            raise AiLimitError(429, "rate_limited", "요청이 너무 잦아요. 1분쯤 뒤에 다시 시도해 주세요.", WINDOW_SECONDS)


# ---------- 하루 무료 횟수 ----------
def quota_status(repo, user_id: str, now: datetime) -> dict:
    """오늘 무료 이용 현황(화면의 "무료 이용 2/5회 남음")."""
    used = repo.get_ai_quota(user_id, today_kst(now))
    return {
        "limit": FREE_DAILY_LIMIT,
        "used": used,
        "remaining": max(0, FREE_DAILY_LIMIT - used),
        "resets_at": resets_at(now).isoformat(),
    }


def check_quota(repo, user_id: str, now: datetime) -> None:
    """서버 공통 키로 부를 때만 검사합니다(개인 키는 횟수와 상관없음)."""
    if repo.get_ai_quota(user_id, today_kst(now)) >= FREE_DAILY_LIMIT:
        wait = int((resets_at(now) - now).total_seconds())
        raise AiLimitError(
            429, "quota_exhausted",
            f"오늘 무료 이용 {FREE_DAILY_LIMIT}회를 모두 썼어요. 내 Gemini API 키로 계속 이용하거나 내일 다시 와 주세요.",
            wait,
        )


def consume(repo, user_id: str, now: datetime) -> None:
    """AI 가 성공한 뒤에만 1회 차감합니다. 적지 못해도 결과는 그대로 돌려줍니다(사용자 탓이 아니므로)."""
    try:
        repo.add_ai_quota(user_id, today_kst(now))
    except Exception as error:
        log.warning("무료 횟수 기록 실패(결과는 그대로 돌려줍니다): %s", error)
