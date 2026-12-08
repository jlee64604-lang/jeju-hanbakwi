"""관리자 AI 명령 — 관리자가 글로 명령하면 Gemini 가 여행지 수정안을 내고, 관리자가 고른 줄만 저장합니다.

흐름: propose(미리보기, DB 안 바꿈) → 관리자 승인 → apply(저장 + 기록) → 필요하면 undo(되돌리기).

왜 이렇게 나눴나:
- AI 는 틀릴 수 있습니다. 그래서 AI 의 답은 "제안"일 뿐이고, DB 에는 사람이 고른 줄만 들어갑니다.
- AI 가 바꿀 수 있는 칸(EDITABLE)과 값(선택지 · 길이)은 서버가 정하고 검사합니다. AI 가 규칙을 어기면 그 줄을 버립니다.
- before(지금 값)는 AI 가 아니라 서버가 DB 에서 읽습니다. 저장 · 되돌리기 때 지금 값과 다르면 덮어쓰지 않습니다.
"""

import json
import logging
import re
from datetime import datetime, timezone

from constants import AREAS, CATEGORIES, FOOD_CATEGORIES, PLACE_CATEGORIES, THEMES
from services import gemini, tamra_spots

log = logging.getLogger(__name__)

EDITABLE = ("one_liner", "category", "area", "theme_tags", "indoor")
# 번역 칸("칸.언어"). AI 명령(propose)은 위 다섯 칸만 내고, 이 칸들은 번역 제안(admin_translate)만 냅니다.
# 저장 · 되돌리기는 같은 흐름(apply · undo)을 쓰려고 여기서 함께 검사합니다.
TRANSLATION_FIELDS = ("title.en", "title.zh", "one_liner.en", "one_liner.zh")
TITLE_MAX = 80
_HANGUL = re.compile("[\u1100-\u11ff\u3130-\u318f\uac00-\ud7a3]")
ALL_CATEGORIES = CATEGORIES + PLACE_CATEGORIES + FOOD_CATEGORIES
MAX_SPOTS = 150          # 한 번에 AI 에게 보여 줄 여행지 수(토큰 · 시간 제한)
MAX_PROPOSALS = 100
ONE_LINER_MAX = 120
OVERVIEW_PREVIEW = 200   # 소개는 앞부분만 보여 줍니다(요약 · 분류 판단용)
TIMEOUT_MS = 30_000


class AdminAIError(Exception):
    """AI 를 부르지 못함(키 없음 · AI 서버 문제)."""


class BadChange(ValueError):
    """규칙을 어긴 수정(허용하지 않은 칸 · 선택지 밖 · 길이 초과)."""


SYSTEM_PROMPT = f"""너는 제주 여행지 데이터를 정리하는 도우미다. 관리자의 명령에 맞는 수정안만 낸다.
1. 고칠 수 있는 칸은 아래 다섯 개뿐이다. 다른 칸은 제안하지 않는다.
   - one_liner: 한 줄 요약. 한국어 {ONE_LINER_MAX}자 이하. 이름 · 분류 · 주소 · 소개에 있는 사실만 쓴다. 없는 사실을 지어내지 않는다.
   - category: {", ".join(ALL_CATEGORIES)} 중 하나
   - area: {", ".join(AREAS)} 중 하나 (주소를 보고 판단)
   - theme_tags: {", ".join(THEMES)} 중 0~5개를 쉼표로 이어서
   - indoor: 실내면 "true", 실외면 "false"
2. after 는 언제나 글자로 쓴다. theme_tags 는 "바다,사진", indoor 는 "true" 처럼.
3. 명령과 관계없는 곳, 지금 값이 이미 맞는 곳, 확신이 없는 곳은 제안하지 않는다.
4. spot_id 는 주어진 목록의 id 만 쓴다. reason 에는 왜 바꾸는지 한 문장으로 쓴다.
5. summary 에는 무엇을 몇 곳 제안했는지 한국어 한두 문장으로 쓴다. 제안할 것이 없으면 그 이유를 쓴다."""

ANSWER_SCHEMA = {
    "type": "object",
    "properties": {
        "summary": {"type": "string"},
        "proposals": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "spot_id": {"type": "integer"},
                    "field": {"type": "string", "enum": list(EDITABLE)},
                    "after": {"type": "string"},
                    "reason": {"type": "string"},
                },
                "required": ["spot_id", "field", "after", "reason"],
            },
        },
    },
    "required": ["summary", "proposals"],
}


# ---------------------------------------------------------------- AI 부르기

def ask_gemini(prompt: str) -> tuple[str, dict]:
    """서버 공통 키로 Gemini 에게 묻습니다. 테스트에서는 get_asker 를 가짜로 바꿔 끼웁니다."""
    return gemini.ask_json(system=SYSTEM_PROMPT, contents=prompt, schema=ANSWER_SCHEMA,
                           temperature=0.2, timeout_ms=TIMEOUT_MS)


def get_asker():
    """FastAPI 의존성. 키가 없으면 None — 라우터가 503 으로 바꿉니다."""
    from config import settings

    return ask_gemini if settings.gemini_api_key else None


def build_prompt(command: str, spots: list[dict]) -> str:
    rows = [
        {
            "id": s["id"], "title": s.get("title", ""), "category": s.get("category", ""), "area": s.get("area", ""),
            "address": s.get("address", ""), "one_liner": s.get("one_liner", ""), "theme_tags": s.get("theme_tags") or [],
            "indoor": bool(s.get("indoor")), "overview": (s.get("overview") or "")[:OVERVIEW_PREVIEW],
        }
        for s in spots
    ]
    lines = "\n".join(json.dumps(row, ensure_ascii=False) for row in rows)
    return f"관리자 명령: {command}\n\n여행지 목록(한 줄에 한 곳, JSON):\n{lines}"


# ---------------------------------------------------------------- 값 검사

def clean_value(field: str, value):
    """한 칸의 새 값을 검사해 저장할 모양으로 바꿉니다. AI 답(글자)과 화면이 보낸 값(목록 · 참거짓) 모두 받습니다."""
    if field == "one_liner":
        if not isinstance(value, str) or not value.strip() or len(value.strip()) > ONE_LINER_MAX:
            raise BadChange("한 줄 요약은 1~120자 글자여야 합니다.")
        return value.strip()
    if field == "category":
        if value not in ALL_CATEGORIES:
            raise BadChange("분류는 정해 둔 목록에서만 고를 수 있습니다.")
        return value
    if field == "area":
        if value not in AREAS:
            raise BadChange("지역은 정해 둔 목록에서만 고를 수 있습니다.")
        return value
    if field == "theme_tags":
        tags = [t.strip() for t in value.split(",")] if isinstance(value, str) else value
        if not isinstance(tags, list) or any(not isinstance(t, str) for t in tags):
            raise BadChange("테마는 글자 목록이어야 합니다.")
        tags = list(dict.fromkeys(t for t in tags if t))   # 빈 칸 · 겹침 빼기(순서 유지)
        if len(tags) > 5 or any(t not in THEMES for t in tags):
            raise BadChange("테마는 정해 둔 목록에서 5개까지 고를 수 있습니다.")
        return tags
    if field == "indoor":
        if isinstance(value, bool):
            return value
        if value in ("true", "false"):
            return value == "true"
        raise BadChange("실내 여부는 true · false 만 받습니다.")
    if field in TRANSLATION_FIELDS:
        limit = TITLE_MAX if field.startswith("title.") else ONE_LINER_MAX
        if not isinstance(value, str) or not value.strip() or len(value.strip()) > limit:
            raise BadChange(f"번역은 1~{limit}자 글자여야 합니다.")
        if _HANGUL.search(value):
            raise BadChange("번역에 한글이 남아 있습니다.")
        return value.strip()
    raise BadChange("AI 가 바꿀 수 없는 칸입니다.")


def current_value(spot: dict, field: str, translations: dict | None = None):
    """DB 의 지금 값. 비어 있는 칸(None)은 비교하기 쉽게 빈 값으로 맞춥니다.
    번역 칸("title.en" 등)은 translations({여행지 번호: {언어: {title, one_liner}}})에서 읽고, 없으면 빈 값."""
    if field in TRANSLATION_FIELDS:
        name, lang = field.split(".")
        return ((translations or {}).get(spot["id"], {}).get(lang, {}).get(name)) or ""
    value = spot.get(field)
    if field == "theme_tags":
        return list(value or [])
    if field == "indoor":
        return bool(value)
    return value or ""


# ---------------------------------------------------------------- 미리보기

def parse_proposals(text: str, spots: list[dict]) -> tuple[str, list[dict], int]:
    """AI 답(JSON 글) → (요약, 검사를 통과한 수정안, 버린 줄 수). 규칙을 어긴 줄 · 지금 값과 같은 줄은 버립니다.
    버린 줄 수를 돌려주는 까닭: AI 요약이 "3곳 고침"이라 해도 실제 수정안이 0줄일 수 있어, 화면이 그 차이를 알려 주려고."""
    try:
        data = json.loads(text)
    except (TypeError, ValueError):
        raise AdminAIError() from None
    if not isinstance(data, dict):
        raise AdminAIError()
    by_id = {s["id"]: s for s in spots}
    seen: set[tuple[int, str]] = set()
    proposals = []
    items = data.get("proposals") or []
    for item in items:
        if not isinstance(item, dict):
            continue
        spot = by_id.get(item.get("spot_id"))
        field = item.get("field")
        if spot is None or field not in EDITABLE or (spot["id"], field) in seen:
            continue
        try:
            after = clean_value(field, item.get("after"))
        except BadChange:
            continue
        before = current_value(spot, field)
        if after == before:
            continue
        seen.add((spot["id"], field))
        proposals.append({"spot_id": spot["id"], "title": spot.get("title", ""), "field": field,
                          "before": before, "after": after, "reason": str(item.get("reason") or "")[:200]})
        if len(proposals) >= MAX_PROPOSALS:
            break
    return str(data.get("summary") or ""), proposals, max(len(items) - len(proposals), 0)


def propose(repo, ask, command: str, category: str | None, user_id: str) -> dict:
    spots, _ = repo.list_spots(category=category, include_hidden=True, hidden=False, size=MAX_SPOTS)
    if not spots:
        return {"summary": "대상 여행지가 없습니다.", "checked": 0, "proposals": [], "dropped": 0}
    started = datetime.now(timezone.utc)
    used = gemini.empty_usage()
    try:
        text, used = ask(build_prompt(command, spots))
        summary, proposals, dropped = parse_proposals(text, spots)
    except gemini.GeminiError as error:
        used = error.usage
        raise AdminAIError() from None
    finally:
        record_usage(repo, user_id, used, started)
    return {"summary": summary, "checked": len(spots), "proposals": proposals, "dropped": dropped}


def record_usage(repo, user_id: str, used: dict, started: datetime) -> None:
    """다른 AI 기능과 같은 ai_usage 표에 한 줄. 명령 글은 적지 않습니다. 적지 못해도 결과는 그대로 돌려줍니다."""
    duration_ms = int((datetime.now(timezone.utc) - started).total_seconds() * 1000)
    row = {"user_id": user_id, "mode": "ai", "key_source": "server", "days": 0, "duration_ms": duration_ms, **used}
    try:
        repo.add_ai_usage(row)
    except Exception as error:
        log.warning("AI 사용량 기록 실패(결과는 그대로 돌려줍니다): %s", error)


# ---------------------------------------------------------------- 저장 · 되돌리기

def check_lines(repo, lines: list[dict], value_now: str) -> tuple[list[dict], list[dict]]:
    """각 줄의 DB 값이 line[value_now] 와 같은지 봅니다. → (바꿀 줄, 충돌한 줄). 아직 아무것도 쓰지 않습니다.
    저장(before 와 같아야 함)과 되돌리기(after 와 같아야 함)가 같은 규칙을 씁니다."""
    ready, conflicts = [], []
    translations = None
    if any(line["field"] in TRANSLATION_FIELDS for line in lines):
        translations = tamra_spots.load_translations(repo)   # 한 번만 읽음
    for line in lines:
        spot = repo.get_spot(line["spot_id"], include_hidden=True)
        line = {**line, "title": spot.get("title", "") if spot else line.get("title", "")}
        if spot is None or current_value(spot, line["field"], translations) != line[value_now]:
            conflicts.append(line)
        else:
            ready.append(line)
    return ready, conflicts


def write_lines(repo, lines: list[dict], value_new: str) -> None:
    """각 줄의 칸을 line[value_new] 로 씁니다. 한 곳은 한 번에 고칩니다."""
    changes_by_spot: dict[int, dict] = {}
    translation_rows: dict[tuple[int, str], dict] = {}
    for line in lines:
        if line["field"] in TRANSLATION_FIELDS:
            name, lang = line["field"].split(".")
            translation_rows.setdefault((line["spot_id"], lang), {"spot_id": line["spot_id"], "lang": lang})[name] = line[value_new]
        else:
            changes_by_spot.setdefault(line["spot_id"], {})[line["field"]] = line[value_new]
    for spot_id, changes in changes_by_spot.items():
        repo.update_spot(spot_id, changes)
    if translation_rows:
        repo.upsert_spot_translations(list(translation_rows.values()))   # 칸을 되돌릴 땐 빈 글자 → 한국어로 보임


def apply(repo, admin, command: str, changes: list[dict]) -> dict:
    """관리자가 고른 줄만 저장하고, 되돌릴 수 있게 기록을 남깁니다. 값이 규칙에 어긋나면 BadChange.
    기록을 먼저 남기고 나서 고칩니다. 기록이 실패하면 아무것도 바뀌지 않아, 되돌릴 수 없는 수정이 생기지 않습니다."""
    lines, seen = [], set()
    for change in changes:
        key = (change["spot_id"], change["field"])
        if key in seen:
            raise BadChange("같은 곳의 같은 칸이 두 번 들어 있습니다.")
        seen.add(key)
        lines.append({"spot_id": change["spot_id"], "field": change["field"],
                      "before": change["before"], "after": clean_value(change["field"], change["after"])})
    applied, conflicts = check_lines(repo, lines, "before")
    edit_id = None
    if applied:
        edit = repo.add_ai_edit({"admin_id": admin.id, "admin_email": admin.email, "command": command, "changes": applied})
        edit_id = edit["id"]
        write_lines(repo, applied, "after")
    return {"edit_id": edit_id, "applied": applied, "conflicts": conflicts}


class EditNotFound(Exception):
    pass


class AlreadyUndone(Exception):
    pass


def undo(repo, edit_id: int) -> dict:
    """저장한 묶음을 원래 값으로. 그 뒤에 또 고친 칸은 건드리지 않습니다."""
    edit = repo.get_ai_edit(edit_id)
    if edit is None:
        raise EditNotFound()
    if edit.get("undone_at"):
        raise AlreadyUndone()
    restored, conflicts = check_lines(repo, edit["changes"], "after")
    write_lines(repo, restored, "before")
    repo.mark_ai_edit_undone(edit_id, datetime.now(timezone.utc).isoformat())
    return {"edit_id": edit_id, "restored": restored, "conflicts": conflicts}
