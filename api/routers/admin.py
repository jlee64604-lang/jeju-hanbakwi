"""관리자만 쓰는 주소: 사용자 목록 · 이용 정지, 여행지 목록 · 추가 · 수정 · 숨김, AI 명령으로 여행지 고치기,
TAMRA 아카이브 항목 추가 · 수정 · 숨김.

모든 주소에 get_admin_user 를 붙입니다(아래 router 의 dependencies).
관리자인지는 서버가 정합니다 — 환경변수 ADMIN_EMAILS 에 적힌 이메일로 로그인한 사람만 통과합니다.
화면에서 관리자 메뉴를 숨기는 것은 편의일 뿐이고, 막는 일은 여기서 합니다.

지우는 주소는 일부러 만들지 않았습니다. 사용자는 정지하고 여행지는 숨깁니다. 둘 다 되돌릴 수 있습니다.
"""

import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, Request

from auth import get_admin_user
from constants import AREAS, CATEGORIES, PLACE_CATEGORIES, THEMES
from repo import get_repo
from schemas import (
    AdminArchiveItem, AdminArchivePage, AdminBreweryCourse, AdminBreweryCourseList, BreweryCourseEdit, ArchiveCreate, ArchivePatch, AdminSpot, AdminSpotPage, AdminUser, AdminUserPage, AdminUserPatch, AiApplyRequest, AiApplyResult, AiCommand,
    AdminDialectItem, AdminDialectPage, AiEditPage, AiProposalPage, AiTranslateCommand, AiUndoResult, DialectCreate, DialectPatch, SpotCreate, SpotPatch, UsageReport, User,
)
from services import admin_ai, admin_translate, brewery_course_edit, tamra_admin, tamra_breweries, tamra_dialect_admin, usage
from services.paging import cut_page
from services.photos import with_photo_address, with_photo_addresses

router = APIRouter(prefix="/admin", tags=["관리자"], dependencies=[Depends(get_admin_user)])


# ---------------------------------------------------------------- 사용자

@router.get("/users", response_model=AdminUserPage)
def list_users(
    q: str | None = Query(default=None, max_length=50, description="이메일 일부"),
    cursor: int | None = Query(default=None, ge=0),
    size: int = Query(default=20, ge=1, le=50),
    repo=Depends(get_repo),
):
    rows = repo.list_users(q=q, before_no=cursor, size=size + 1)
    items, next_cursor = cut_page(rows, size, lambda row: row["no"])
    return {"items": items, "next_cursor": next_cursor}


@router.patch("/users/{user_id}", response_model=AdminUser)
def set_suspended(
    user_id: uuid.UUID,
    body: AdminUserPatch,
    admin: User = Depends(get_admin_user),
    repo=Depends(get_repo),
):
    # 관리자가 자기 자신을 정지하면 풀어 줄 사람이 없을 수 있어 막습니다.
    if body.suspended and str(user_id) == admin.id:
        raise HTTPException(status_code=400, detail="자기 자신은 정지할 수 없습니다.")
    row = repo.set_suspended(str(user_id), body.suspended)
    if row is None:
        raise HTTPException(status_code=404, detail="사용자를 찾을 수 없습니다.")
    return row


# ---------------------------------------------------------------- 여행지

def check_choices(category: str | None, area: str | None, theme_tags: list[str] | None) -> None:
    """정해 둔 선택지(constants.py) 밖의 값이 들어오면 422. 화면의 필터와 어긋나지 않게 합니다."""
    if category is not None and category not in CATEGORIES + PLACE_CATEGORIES:
        raise HTTPException(status_code=422, detail="분류는 정해 둔 목록에서만 고를 수 있습니다.")
    if area is not None and area not in AREAS:
        raise HTTPException(status_code=422, detail="지역은 정해 둔 목록에서만 고를 수 있습니다.")
    if theme_tags is not None and any(tag not in THEMES for tag in theme_tags):
        raise HTTPException(status_code=422, detail="테마는 정해 둔 목록에서만 고를 수 있습니다.")


@router.get("/spots", response_model=AdminSpotPage)
def list_spots(
    request: Request,
    q: str | None = Query(default=None, max_length=50),
    hidden: bool | None = Query(default=None, description="true = 숨긴 곳만, false = 보이는 곳만"),
    cursor: int | None = Query(default=None, ge=0),
    size: int = Query(default=20, ge=1, le=50),
    repo=Depends(get_repo),
):
    rows, total = repo.list_spots(q=q, after_id=cursor, size=size + 1, include_hidden=True, hidden=hidden)
    items, next_cursor = cut_page(rows, size, lambda spot: spot["id"])
    return {"items": with_photo_addresses(items, request), "next_cursor": next_cursor, "total": total}


@router.post("/spots", response_model=AdminSpot, status_code=201)
def add_spot(body: SpotCreate, request: Request, repo=Depends(get_repo)):
    check_choices(body.category, body.area, body.theme_tags)
    row = body.model_dump()
    # 관리자가 손으로 넣은 곳은 source 를 admin 으로 적어, 받아 온 데이터(sample · tourapi)와 구분합니다.
    row.update({"source": "admin", "source_id": uuid.uuid4().hex})
    return with_photo_address(repo.add_spot(row), request)


@router.patch("/spots/{spot_id}", response_model=AdminSpot)
def update_spot(spot_id: int, body: SpotPatch, request: Request, repo=Depends(get_repo)):
    changes = body.model_dump(exclude_unset=True)   # 보낸 칸만
    if not changes:
        raise HTTPException(status_code=400, detail="고칠 내용이 없습니다.")
    if any(value is None for value in changes.values()):
        raise HTTPException(status_code=422, detail="빈 값(null)으로는 고칠 수 없습니다.")
    check_choices(changes.get("category"), changes.get("area"), changes.get("theme_tags"))
    # 출처를 빈 글자로 보냈으면 "출처 없음"(null)으로 저장합니다. 화면은 null 이면 출처 줄을 그리지 않습니다.
    for key in ("image_credit", "image_source_url"):
        if changes.get(key) == "":
            changes[key] = None
    row = repo.update_spot(spot_id, changes)
    if row is None:
        raise HTTPException(status_code=404, detail="관광지를 찾을 수 없습니다.")
    return with_photo_address(row, request)

# ---------------------------------------------------------------- AI 사용량

@router.get("/ai-usage", response_model=UsageReport)
def ai_usage(days: int = Query(default=30, ge=1, le=90), repo=Depends(get_repo)):
    """전체 사용량: 기간 합계 · 오늘 · 날짜별 · 사용자별(토큰을 많이 쓴 순)."""
    rows = usage.read_usage(repo, days)
    user_ids = sorted({row["user_id"] for row in rows if row["user_id"]})
    return usage.report(rows, days, emails=repo.profile_emails(user_ids))


# ---------------------------------------------------------------- AI 명령 (미리보기 → 승인 → 저장 → 되돌리기)

@router.post("/ai/propose", response_model=AiProposalPage)
def ai_propose(
    body: AiCommand,
    admin: User = Depends(get_admin_user),
    ask=Depends(admin_ai.get_asker),
    repo=Depends(get_repo),
):
    """AI 수정안만 돌려줍니다. DB 는 바꾸지 않습니다."""
    if body.category is not None and body.category not in admin_ai.ALL_CATEGORIES:
        raise HTTPException(status_code=422, detail="분류는 정해 둔 목록에서만 고를 수 있습니다.")
    if ask is None:
        raise HTTPException(status_code=503, detail="AI 명령이 아직 준비되지 않았어요(서버에 AI 키가 없음).")
    try:
        return admin_ai.propose(repo, ask, body.command, body.category, admin.id)
    except admin_ai.AdminAIError:
        raise HTTPException(status_code=502, detail="AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.") from None


@router.post("/ai/translate/propose", response_model=AiProposalPage)
def ai_translate_propose(
    body: AiTranslateCommand,
    admin: User = Depends(get_admin_user),
    ask=Depends(admin_translate.get_asker),
    repo=Depends(get_repo),
):
    """번역이 아직 없는 여행지(한 번에 30곳)의 이름 · 한 줄 요약 번역 제안만 돌려줍니다. DB 는 바꾸지 않습니다(저장은 /ai/apply)."""
    if ask is None:
        raise HTTPException(status_code=503, detail="AI 번역이 아직 준비되지 않았어요(서버에 AI 키가 없음).")
    try:
        return admin_translate.propose(repo, ask, body.lang, admin.id)
    except admin_ai.AdminAIError:
        raise HTTPException(status_code=502, detail="AI 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.") from None


@router.post("/ai/apply", response_model=AiApplyResult)
def ai_apply(body: AiApplyRequest, admin: User = Depends(get_admin_user), repo=Depends(get_repo)):
    """관리자가 고른 줄만 저장합니다. 그사이 값이 바뀐 줄은 conflicts 로 돌려줍니다."""
    try:
        return admin_ai.apply(repo, admin, body.command, [c.model_dump() for c in body.changes])
    except admin_ai.BadChange as error:
        raise HTTPException(status_code=422, detail=str(error)) from None


@router.get("/ai/edits", response_model=AiEditPage)
def ai_edits(size: int = Query(default=20, ge=1, le=50), repo=Depends(get_repo)):
    return {"items": repo.list_ai_edits(size)}


@router.post("/ai/edits/{edit_id}/undo", response_model=AiUndoResult)
def ai_undo(edit_id: int, repo=Depends(get_repo)):
    try:
        return admin_ai.undo(repo, edit_id)
    except admin_ai.EditNotFound:
        raise HTTPException(status_code=404, detail="기록을 찾을 수 없습니다.") from None
    except admin_ai.AlreadyUndone:
        raise HTTPException(status_code=409, detail="이미 되돌린 기록입니다.") from None


# ---------------------------------------------------------------- TAMRA 아카이브 항목 (신화 · 전통주 · 향토음식 · 장소)

# null 로 지울 수 있는 칸. 나머지 칸에 null 을 보내면 422 입니다.
ARCHIVE_NULLABLE = {"location", "image"}


@router.get("/archive", response_model=AdminArchivePage)
def list_archive(
    hidden: bool | None = Query(default=None, description="true = 숨긴 것만, false = 보이는 것만"),
    repo=Depends(get_repo),
):
    rows = repo.list_tamra_items(include_hidden=True, hidden=hidden)
    return {"items": [tamra_admin.to_admin(row) for row in rows], "total": len(rows)}


@router.post("/archive", response_model=AdminArchiveItem, status_code=201)
def add_archive_item(body: ArchiveCreate, repo=Depends(get_repo)):
    rows = repo.list_tamra_items(include_hidden=True)
    return tamra_admin.to_admin(repo.add_tamra_item(tamra_admin.new_row(body.model_dump(), rows)))


@router.patch("/archive/{item_id}", response_model=AdminArchiveItem)
def update_archive_item(item_id: str, body: ArchivePatch, repo=Depends(get_repo)):
    changes = body.model_dump(exclude_unset=True)   # 보낸 칸만
    if not changes:
        raise HTTPException(status_code=400, detail="고칠 내용이 없습니다.")
    if any(value is None and key not in ARCHIVE_NULLABLE for key, value in changes.items()):
        raise HTTPException(status_code=422, detail="빈 값(null)으로는 고칠 수 없습니다.")
    current = repo.get_tamra_item(item_id, include_hidden=True)
    if current is None:
        raise HTTPException(status_code=404, detail="아카이브 항목을 찾을 수 없습니다.")
    rows = repo.list_tamra_items(include_hidden=True)
    row = repo.update_tamra_item(item_id, tamra_admin.patch_changes(changes, current, rows))
    return tamra_admin.to_admin(row)


# ---------------------------------------------------------------- TAMRA 제주어 사전 (낱말 추가 · 수정 · 숨김, 지우기 없음)

@router.get("/dialect", response_model=AdminDialectPage)
def list_dialect(
    hidden: bool | None = Query(default=None, description="true = 숨긴 것만, false = 보이는 것만"),
    repo=Depends(get_repo),
):
    rows = repo.list_dialect(include_hidden=True, hidden=hidden)
    return {"items": [tamra_dialect_admin.to_admin(row) for row in rows], "total": len(rows)}


@router.post("/dialect", response_model=AdminDialectItem, status_code=201)
def add_dialect(body: DialectCreate, repo=Depends(get_repo)):
    rows = repo.list_dialect(include_hidden=True)
    return tamra_dialect_admin.to_admin(repo.add_dialect(tamra_dialect_admin.new_row(body.model_dump(), rows)))


@router.patch("/dialect/{word_id}", response_model=AdminDialectItem)
def update_dialect(word_id: str, body: DialectPatch, repo=Depends(get_repo)):
    changes = body.model_dump(exclude_unset=True)   # 보낸 칸만
    if not changes:
        raise HTTPException(status_code=400, detail="고칠 내용이 없습니다.")
    if any(value is None for value in changes.values()):
        raise HTTPException(status_code=422, detail="빈 값(null)으로는 고칠 수 없습니다.")
    row = repo.update_dialect(word_id, changes)
    if row is None:
        raise HTTPException(status_code=404, detail="제주어 낱말을 찾을 수 없습니다.")
    return tamra_dialect_admin.to_admin(row)


# ---------------------------------------------------------------- 양조장 하루 코스 숫자 칸

def _course_row(brewery: dict, edited: bool) -> dict:
    return {"brewery_id": brewery["id"], "name": brewery["name"], "edited": edited, "course": brewery_course_edit.view(brewery)}


def _find_brewery(brewery_id: str) -> dict:
    brewery = next((b for b in tamra_breweries.load()["breweries"] if b["id"] == brewery_id), None)
    if brewery is None:
        raise HTTPException(status_code=404, detail="그런 양조장이 없습니다.")
    return brewery


@router.get("/breweries/course", response_model=AdminBreweryCourseList)
def list_brewery_course(repo=Depends(get_repo)):
    found = brewery_course_edit.overrides(repo)
    items = [_course_row(brewery_course_edit.apply(b, found.get(b["id"])), b["id"] in found) for b in tamra_breweries.load()["breweries"]]
    return {"items": items, "total": len(items)}


@router.put("/breweries/{brewery_id}/course", response_model=AdminBreweryCourse)
def save_brewery_course(brewery_id: str, body: BreweryCourseEdit, repo=Depends(get_repo)):
    brewery = _find_brewery(brewery_id)
    course = body.model_dump(exclude_unset=True)
    bad = brewery_course_edit.unknown_keys(brewery, course)
    if bad:
        raise HTTPException(status_code=422, detail="이 양조장에 없는 항목입니다: " + ", ".join(bad))
    repo.set_brewery_course(brewery_id, course)
    return _course_row(brewery_course_edit.apply(brewery, course), True)


@router.delete("/breweries/{brewery_id}/course", response_model=AdminBreweryCourse)
def reset_brewery_course(brewery_id: str, repo=Depends(get_repo)):
    """덮어쓴 값을 지워 JSON 원본 값으로 되돌립니다(원본 글은 지워지지 않음)."""
    brewery = _find_brewery(brewery_id)
    repo.delete_brewery_course(brewery_id)
    return _course_row(brewery, False)
