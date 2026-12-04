"""환경변수(.env)를 한 곳에서 읽습니다.

비밀 값은 코드에 적지 않고 api/.env 파일에 둡니다. (.env 는 git 에 올라가지 않습니다)
처음에는 .env.example 을 .env 로 복사해서 값을 채우세요.
"""

import os
from pathlib import Path

from dotenv import load_dotenv

# 어디서 실행하든 api/.env 를 읽도록 이 파일 위치를 기준으로 찾습니다.
load_dotenv(Path(__file__).parent / ".env")


def _env(name: str, default: str = "") -> str:
    return os.getenv(name, default).strip()


def _seconds(name: str, default: float) -> float:
    """초 단위 값(0 ~ 10). 비었거나 숫자가 아니면 기본값 — 값을 잘못 넣어도 서버가 멈추지 않게."""
    try:
        value = float(_env(name) or default)
    except ValueError:
        return default
    return min(10.0, max(0.0, value))


class Settings:
    # Supabase (DB + 로그인 확인)
    supabase_url = _env("SUPABASE_URL").rstrip("/")
    supabase_service_role_key = _env("SUPABASE_SERVICE_ROLE_KEY")

    # AI (없으면 규칙으로 일정을 짭니다)
    gemini_api_key = _env("GEMINI_API_KEY")
    gemini_model = _env("GEMINI_MODEL", "gemini-3.8-flash")
    # 기본 모델이 몰려서(503) · 늦어서(504) · 한도 초과(429)로 답을 못 줄 때 차례로 물어볼 가벼운 모델들(쉼표로 구분).
    # 비우면 다시 묻지 않습니다.
    gemini_fallback_model = _env("GEMINI_FALLBACK_MODEL", "gemini-3.5-flash-lite,gemini-3.1-flash-lite")

    # 메뉴판 사진 읽기(POST /tamra/menu-decode)도 위의 Gemini 키 · 모델을 씁니다. 키가 없으면 그 기능만 503.
    # 1 이면 메뉴판 읽기를 가상 모드로(AI 를 부르지 않고 샘플 메뉴, 비용 0원). 테스트용.
    menu_decode_mock = _env("MENU_DECODE_MOCK").lower() in ("1", "true", "yes")
    # 가상 모드에서 답하기 전에 기다리는 초(AI 가 읽는 시간 흉내). 0 ~ 10, 기본 1.5
    menu_decode_mock_delay = _seconds("MENU_DECODE_MOCK_DELAY", 1.5)

    # 제주어 글자 번역(POST /tamra/dialect/translate)도 위의 Gemini 키 · 모델을 씁니다. 1 이면 가상 모드(사전 낱말로 대강, 비용 0원).
    dialect_translate_mock = _env("DIALECT_TRANSLATE_MOCK").lower() in ("1", "true", "yes")
    dialect_translate_mock_delay = _seconds("DIALECT_TRANSLATE_MOCK_DELAY", 1.0)

    # AI 신탁 채팅(POST /tamra/oracle-chat). 1 이면 Gemini 대신 낱말로 대강 알아듣는 가짜(테스트용, 비용 0원).
    oracle_chat_mock = _env("ORACLE_CHAT_MOCK").lower() in ("1", "true", "yes")
    # 1 이면 응답에 debug(1단계 조건 JSON · AI 원본 답)를 붙여 화면의 개발용 확인 칸에 보입니다.
    # 로컬 개발에서만 켭니다. 배포 서버에는 넣지 않습니다(넣지 않으면 꺼짐).
    oracle_chat_debug = _env("ORACLE_CHAT_DEBUG").lower() in ("1", "true", "yes")

    # AI 기능 남용 방지 — Cloudflare Turnstile(무료 봇 확인)의 비밀 키. 비워 두면 확인을 건너뜁니다(로컬 개발용).
    turnstile_secret_key = _env("TURNSTILE_SECRET_KEY")
    # 1분 제한에 IP 를 그대로 적지 않고 되돌릴 수 없게 바꿀(해시) 때 섞는 값. 아무 긴 글자면 됩니다.
    rate_limit_salt = _env("RATE_LIMIT_SALT", "jeju-hanbakwi")

    # 한국관광공사 TourAPI (데이터 가져오기 도구에서만 씁니다)
    tour_api_key = _env("TOUR_API_KEY")
    tour_api_base = _env("TOUR_API_BASE", "https://apis.data.go.kr/B551011/KorService2").rstrip("/")

    # 이 서버의 공개 주소. 보통은 비워 둡니다(요청이 들어온 주소를 그대로 씀).
    # 배포 후 사진 주소가 http 로 잘못 나올 때만 "https://내서버.vercel.app" 처럼 넣습니다.
    public_api_url = _env("PUBLIC_API_URL").rstrip("/")

    # 이 서버를 불러도 되는 화면 주소들(쉼표로 구분). 배포한 웹·앱 주소를 여기에 추가합니다.
    allowed_origins = [o.strip() for o in _env("ALLOWED_ORIGINS", "http://localhost:3000").split(",") if o.strip()]

    # 관리자 이메일(쉼표로 구분). 이 이메일로 구글 로그인한 사람만 /admin 주소를 쓸 수 있습니다.
    # 비밀 값은 아니지만 서버에만 둡니다(화면이 "나는 관리자"라고 우기지 못하게 서버가 판단).
    admin_emails = [e.strip().lower() for e in _env("ADMIN_EMAILS").split(",") if e.strip()]


settings = Settings()
