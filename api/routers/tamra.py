"""TAMRA JEJU 샘플 주소: 신화 · 전통주 · 향토음식 · 장소. 누구나 볼 수 있습니다. (모양 바꾸기는 services/tamra.py)

POST /tamra/oracle(AI 신탁 플래너) · /oracle-rule(STEP 4 없이) · /oracle-chat(STEP 4 문장)은 받아 넘기고 돌려주기만 합니다. 짜는 일은 services/tamra_oracle.py 가 합니다.
POST /tamra/menu-decode(메뉴판 사진 읽기)도 같습니다. 읽는 일은 services/menu_decode.py · menu_decode_ai.py(Gemini),
사전 비교(성공 · 확인 필요 · 실패)는 services/menu_match.py 가 합니다.
"""

import re
import time
from functools import partial
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Request

from config import settings
from auth import get_current_user
from deps import AiTicket, get_dialect_listener, get_dialect_translator, get_menu_reader, get_oracle_chat_recommender, get_oracle_chat_understander, get_tamra_oracle_asker, guard_ai
from repo import get_repo
from schemas import AiQuota, BreweryCourse, DialectListened, DialectListenRequest, DialectTranslateRequest, DialectTranslation, MenuDecodeRequest, MenuDecodeResult, OracleChatReply, OracleChatRequest, TamraItem, TamraList, TamraBreweryList, TamraBoard, TamraDialect, TamraDialectTravel, TamraOracle, TamraOracleRequest, User
from services import ai_guard, brewery_course, brewery_course_edit, gemini, menu_decode, oracle_chat_ai, tamra, tamra_board, tamra_breweries, tamra_dialect, tamra_dialect_ai, tamra_oracle, tamra_spots, brewery_nearby
from services.photos import with_photo_address, with_photo_addresses

router = APIRouter(prefix="/tamra", tags=["TAMRA JEJU"])


@router.get("/items", response_model=TamraList)
def list_items(
    request: Request,
    category: Literal["myth", "spirit", "food", "place"] | None = None,
    course: Literal["seolmundae", "yeongdeung", "jacheongbi"] | None = None,
    weather: Literal["rain", "wind", "clear"] | None = None,
    repo=Depends(get_repo),
):
    rows = repo.list_tamra_items(category=category, course=course, weather=weather)
    # 샘플 뒤에 관리자 탭의 여행지(관광지 · 음식점)를 아카이브 모양으로 붙입니다(services/tamra_spots.py).
    spots = with_photo_addresses(repo.list_by_categories(tamra_spots.SPOT_CATEGORIES), request)
    sample_names = [row["name"]["ko"] for row in repo.list_tamra_items()]   # 샘플과 이름이 같은 여행지는 빼려고(거르기 전 전체)
    items = tamra_spots.archive_items([tamra.from_row(row) for row in rows], spots, category=category, course=course,
                                      weather=weather, sample_names=sample_names,
                                      translations=tamra_spots.load_translations(repo))
    return {"notice": tamra.NOTICE, "total": len(items), "items": items}


@router.get("/items/{item_id}", response_model=TamraItem)
def get_item(item_id: str, request: Request, repo=Depends(get_repo)):
    number = tamra_spots.spot_id(item_id)
    if number is not None:   # spot-번호: 여행지 한 곳(숨긴 곳 · 편의 시설은 없음으로)
        spot = repo.get_spot(number)
        if spot is None or spot.get("category") not in tamra_spots.SPOT_CATEGORIES:
            raise HTTPException(status_code=404, detail="TAMRA 항목을 찾을 수 없습니다.")
        return tamra_spots.from_spot(with_photo_address(spot, request), tamra_spots.load_translations(repo).get(number))
    row = repo.get_tamra_item(item_id)
    if row is None:
        raise HTTPException(status_code=404, detail="TAMRA 항목을 찾을 수 없습니다.")
    return tamra.from_row(row)


@router.get("/dialect", response_model=TamraDialect)
def get_dialect(repo=Depends(get_repo)):
    """제주어 사전. DB 표(없으면 파일)를 읽어 돌려주기만 합니다."""
    return tamra_dialect.load(repo)


@router.get("/dialect/travel", response_model=TamraDialectTravel)
def get_dialect_travel():
    """여행 제주어 추천. 파일을 읽어 돌려주기만 합니다."""
    return tamra_dialect.load_travel()


@router.get("/board", response_model=TamraBoard, response_model_by_alias=True)
def get_board():
    """술길 보드 장소 20곳(가칭). 파일을 읽어 돌려주기만 합니다."""
    return tamra_board.board_response()


@router.get("/breweries", response_model=TamraBreweryList)
def list_breweries(repo=Depends(get_repo)):
    """술길 양조장 · 와이너리 · 브루어리. 누구나 볼 수 있습니다. 손 조사 근처 목록 뒤에 DB 관광지를 거리순으로 덧붙입니다."""
    return brewery_nearby.attach(brewery_course_edit.apply_all(tamra_breweries.load(), repo), repo)


@router.get("/breweries/{brewery_id}/course", response_model=BreweryCourse)
def brewery_day_course(brewery_id: str, day: str, tour: str | None = None, at: str | None = None, repo=Depends(get_repo)):
    """투어(또는 방문) 시각에 맞춘 하루 코스. day 는 mon … sun, at 은 "HH:MM". 누구나 볼 수 있습니다."""
    if day not in brewery_course.DAYS:
        raise HTTPException(status_code=422, detail="day 는 mon, tue, wed, thu, fri, sat, sun 중 하나여야 합니다.")
    if at is not None and not re.fullmatch(r"([01]\d|2[0-3]):[0-5]\d", at):
        raise HTTPException(status_code=422, detail="at 은 HH:MM 모양이어야 합니다.")
    brewery = next((b for b in brewery_course_edit.apply_all(tamra_breweries.load(), repo)["breweries"] if b["id"] == brewery_id), None)
    if brewery is None:
        raise HTTPException(status_code=404, detail="그런 양조장이 없습니다.")
    return brewery_course.build(brewery, day, tour, at)


@router.get("/ai-quota", response_model=AiQuota)
def ai_quota(user: User = Depends(get_current_user), repo=Depends(get_repo)):
    """오늘 남은 무료 AI 이용 횟수(AI 신탁 · 메뉴판 읽기 합산)."""
    return ai_guard.quota_status(repo, user.id, ai_guard.now_utc())


@router.post("/oracle", response_model=TamraOracle)
def oracle(body: TamraOracleRequest, ticket: AiTicket = Depends(guard_ai), repo=Depends(get_repo),
           ask_ai=Depends(get_tamra_oracle_asker)):
    started = time.monotonic()
    server_ai = ticket.free and bool(settings.gemini_api_key)   # 서버 공통 키로 AI 를 부르는가
    if server_ai:
        ai_guard.check_quota(repo, ticket.user.id, ticket.now)   # 오늘 무료 횟수를 다 썼으면 429
    ask = partial(ask_ai, api_key=ticket.user_key) if ticket.user_key else ask_ai
    try:
        result = tamra_oracle.make_oracle(
            body, repo, ask_ai=ask, has_key=bool(ticket.user_key or settings.gemini_api_key),
            key_source="user" if ticket.user_key else "server",
        )
    except tamra_oracle.NothingToPlan:
        raise HTTPException(status_code=422, detail="일정에 넣을 수 있는 곳(전통주 · 음식 · 장소)이 없어요.") from None
    if server_ai and result["mode"] == "ai":   # AI 가 성공했을 때만 차감(실패해 규칙으로 넘어가면 차감 안 함)
        ai_guard.consume(repo, ticket.user.id, ticket.now)
    tamra_oracle.record_usage(repo, result, int((time.monotonic() - started) * 1000), user_id=ticket.user.id)
    return result


@router.post("/oracle-rule", response_model=TamraOracle)
def oracle_rule(body: TamraOracleRequest, repo=Depends(get_repo)):
    """STEP 4 가 빈 신탁 — STEP 1~3 규칙 결과만. AI 를 부르지 않으므로 로그인 · 차감이 없습니다."""
    if body.item_ids or not body.scene:
        raise HTTPException(status_code=422, detail="flavor · scene · pace 를 모두 골라 주세요.")
    started = time.monotonic()
    result = tamra_oracle.make_oracle(body.model_copy(update={"note": ""}), repo)   # AI 없이 규칙 방식만
    tamra_oracle.record_usage(repo, result, int((time.monotonic() - started) * 1000))
    return result


@router.post("/oracle-chat", response_model=OracleChatReply)
def oracle_chat(body: OracleChatRequest, ticket: AiTicket = Depends(guard_ai), repo=Depends(get_repo),
                understander=Depends(get_oracle_chat_understander), recommender=Depends(get_oracle_chat_recommender)):
    """STEP 4 자유 문장이 있는 신탁. 일은 services/oracle_chat_ai.plan · services/oracle_chat 이 합니다."""
    mock = settings.oracle_chat_mock
    if not mock and ticket.free and not settings.gemini_api_key:
        raise HTTPException(status_code=503, detail="AI 신탁이 아직 준비되지 않았어요.")
    if ticket.free:
        ai_guard.check_quota(repo, ticket.user.id, ticket.now)   # 오늘 무료 횟수를 다 썼으면 429
    if ticket.user_key and not mock:
        understander = partial(understander, api_key=ticket.user_key)
        recommender = partial(recommender, api_key=ticket.user_key)
    try:
        result = oracle_chat_ai.plan(body, repo, understander, recommender,
                                     mode="mock" if mock else "ai", debug=settings.oracle_chat_debug)
    except (gemini.GeminiError, oracle_chat_ai.BrokenAnswer):
        raise HTTPException(status_code=502, detail="AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.") from None
    if ticket.free and result["charged"]:   # 코스가 나왔을 때만 차감(되묻기 · 주제 밖 · 못 찾음은 차감 안 함)
        ai_guard.consume(repo, ticket.user.id, ticket.now)
    return result


@router.post("/dialect/translate", response_model=DialectTranslation)
def translate_dialect(body: DialectTranslateRequest, ticket: AiTicket = Depends(guard_ai), repo=Depends(get_repo),
                      translate=Depends(get_dialect_translator)):
    # 입력 글은 이 요청 안에서만 쓰고 저장 · 로그하지 않습니다.
    mock = settings.dialect_translate_mock
    if not mock and ticket.free and not settings.gemini_api_key:
        raise HTTPException(status_code=503, detail="제주어 번역이 아직 준비되지 않았어요.")
    if ticket.free:
        ai_guard.check_quota(repo, ticket.user.id, ticket.now)   # 오늘 무료 횟수를 다 썼으면 429
    asker = partial(translate, api_key=ticket.user_key) if ticket.user_key else translate
    try:
        with tamra_dialect_ai.with_items(tamra_dialect.load(repo)["items"]):   # 관리자가 고친 DB 사전이 근거
            result = {"mode": "mock" if mock else "ai", **tamra_dialect_ai.translate(body.text, asker)}
    except tamra_dialect_ai.AIUnavailable:
        raise HTTPException(status_code=502, detail="AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.") from None
    if ticket.free:   # 성공했을 때만 차감
        ai_guard.consume(repo, ticket.user.id, ticket.now)
    return result


@router.post("/dialect/listen", response_model=DialectListened)
def listen_dialect(body: DialectListenRequest, ticket: AiTicket = Depends(guard_ai), repo=Depends(get_repo),
                   listener=Depends(get_dialect_listener)):
    # 소리(body.audio)는 이 요청 안에서만 쓰고 저장 · 로그하지 않습니다.
    mock = settings.dialect_translate_mock
    if not mock and ticket.free and not settings.gemini_api_key:
        raise HTTPException(status_code=503, detail="제주어 번역이 아직 준비되지 않았어요.")
    if ticket.free:
        ai_guard.check_quota(repo, ticket.user.id, ticket.now)
    asker = partial(listener, api_key=ticket.user_key) if ticket.user_key else listener
    try:
        with tamra_dialect_ai.with_items(tamra_dialect.load(repo)["items"]):
            result = {"mode": "mock" if mock else "ai", **tamra_dialect_ai.listen(body.audio, body.media_type, asker)}
    except tamra_dialect_ai.BadAudio:
        raise HTTPException(status_code=422, detail="소리를 읽을 수 없어요.") from None
    except tamra_dialect_ai.AudioTooLarge:
        raise HTTPException(status_code=413, detail="소리가 너무 길어요. 30초 이하로 말해 주세요.") from None
    except tamra_dialect_ai.NothingHeard:
        raise HTTPException(status_code=422, detail="말소리를 알아듣지 못했어요. 다시 말해 주세요.") from None
    except tamra_dialect_ai.AIUnavailable:
        raise HTTPException(status_code=502, detail="AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.") from None
    if ticket.free:   # 성공했을 때만 차감
        ai_guard.consume(repo, ticket.user.id, ticket.now)
    return result


@router.post("/menu-decode", response_model=MenuDecodeResult)
def decode_menu(body: MenuDecodeRequest, ticket: AiTicket = Depends(guard_ai), repo=Depends(get_repo),
                read_menu=Depends(get_menu_reader)):
    # 사진(body.image)은 이 요청 안에서만 쓰고 저장 · 로그하지 않습니다.
    mock = settings.menu_decode_mock
    if not mock and ticket.free and not settings.gemini_api_key:
        raise HTTPException(status_code=503, detail="메뉴판 해독이 아직 준비되지 않았어요.")
    if ticket.free:
        ai_guard.check_quota(repo, ticket.user.id, ticket.now)   # 오늘 무료 횟수를 다 썼으면 429
    reader = partial(read_menu, api_key=ticket.user_key) if ticket.user_key else read_menu
    try:
        result = {"mode": "mock" if mock else "ai", **menu_decode.decode_menu(body.image, body.media_type, reader)}
        if ticket.free:   # 성공했을 때만 차감(가상 모드의 성공도 — 횟수 흐름을 시험하려고)
            ai_guard.consume(repo, ticket.user.id, ticket.now)
        return result
    except menu_decode.BadImage:
        raise HTTPException(status_code=422, detail="사진을 읽을 수 없어요.") from None
    except menu_decode.ImageTooLarge:
        raise HTTPException(status_code=413, detail="사진이 너무 커요. 4MB 이하로 줄여 주세요.") from None
    except menu_decode.NotAMenu:
        raise HTTPException(status_code=422, detail="메뉴판을 다시 찍어 주세요") from None
    except menu_decode.AIUnavailable:
        raise HTTPException(status_code=502, detail="AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.") from None
