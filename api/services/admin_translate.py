"""관리자 AI 번역 제안 — 번역이 아직 없는 여행지의 이름 · 한 줄 요약을 영어 / 중국어(번체)로 번역해 "제안"합니다.

DB 는 바꾸지 않습니다. 저장은 관리자가 고른 줄만 기존 POST /admin/ai/apply 가, 되돌리기는 기존 undo 가 맡습니다
(칸 이름은 "title.en" · "one_liner.zh" 처럼 "칸.언어"). 규칙은 services/admin_ai.py 의 clean_value 가 지킵니다.
"""

import json
from datetime import datetime, timezone

from services import admin_ai, gemini, tamra_spots
from services.admin_ai import AdminAIError

MAX_SPOTS = 30       # 한 번에 번역시킬 여행지 수(토큰 · 시간 제한). 더 있으면 다시 눌러 이어서
TIMEOUT_MS = 60_000
LANG_NAMES = {"en": "영어(English)", "zh": "중국어 번체(繁體中文, 대만 통용 표기)"}

SYSTEM_PROMPT = """너는 제주 여행지 이름과 한 줄 요약을 번역하는 번역가다.
1. 이름(title)은 공식 영어 표기나 널리 쓰는 로마자를 쓴다(예: 성산일출봉 → Seongsan Ilchulbong). 번체는 대만에서 통용되는 표기를 쓰고, 모르면 한자 뜻풀이 + 발음을 병기하지 말고 가장 흔한 표기 하나만 쓴다.
2. 한 줄 요약(one_liner)은 한국어 요약에 있는 사실만 옮긴다. 없는 사실을 더하지 않는다. 120자 이하.
3. 번역에 한글을 남기지 않는다. 고유명사도 로마자나 한자로 바꾼다.
4. spot_id 는 주어진 목록의 id 만 쓴다. 번역이 필요 없는 칸(원문이 비어 있음)은 빈 글자로 둔다."""

ANSWER_SCHEMA = {
    "type": "object",
    "properties": {
        "summary": {"type": "string"},
        "translations": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {"spot_id": {"type": "integer"}, "title": {"type": "string"}, "one_liner": {"type": "string"}},
                "required": ["spot_id", "title", "one_liner"],
            },
        },
    },
    "required": ["summary", "translations"],
}


def ask_gemini(prompt: str) -> tuple[str, dict]:
    """서버 공통 키로 Gemini 에게 묻습니다. 테스트에서는 get_asker 를 가짜로 바꿔 끼웁니다."""
    return gemini.ask_json(system=SYSTEM_PROMPT, contents=prompt, schema=ANSWER_SCHEMA, temperature=0.2, timeout_ms=TIMEOUT_MS)


def get_asker():
    """FastAPI 의존성. 키가 없으면 None — 라우터가 503 으로 바꿉니다."""
    from config import settings

    return ask_gemini if settings.gemini_api_key else None


def pending_spots(repo, lang: str, translations: dict) -> list[dict]:
    """이 언어 번역이 아직 비어 있는(이름이나 요약 중 하나라도) 보이는 여행지. 아카이브에 나오는 분류만, 번호 순."""
    out = []
    for spot in repo.list_by_categories(tamra_spots.SPOT_CATEGORIES):   # 숨긴 곳 제외, 번호 순
        have = translations.get(spot["id"], {}).get(lang, {})
        if not have.get("title") or (tamra_spots.summary_of(spot) and not have.get("one_liner")):
            out.append(spot)
    return out


def build_prompt(lang: str, spots: list[dict]) -> str:
    rows = [{"id": s["id"], "title": s.get("title", ""), "category": s.get("category", ""), "area": s.get("area", ""),
             "summary_ko": tamra_spots.summary_of(s)} for s in spots]
    lines = "\n".join(json.dumps(row, ensure_ascii=False) for row in rows)
    return f"번역할 언어: {LANG_NAMES[lang]}\n\n여행지 목록(한 줄에 한 곳, JSON):\n{lines}"


def parse_translations(text: str, lang: str, spots: list[dict], translations: dict) -> tuple[str, list[dict], int]:
    """AI 답 → (요약, 검사를 통과한 수정안, 버린 줄 수). 규칙을 어기거나(한글 남음 · 길이) 지금 값과 같은 줄은 버립니다."""
    try:
        data = json.loads(text)
    except (TypeError, ValueError):
        raise AdminAIError() from None
    if not isinstance(data, dict):
        raise AdminAIError()
    by_id = {s["id"]: s for s in spots}
    seen: set[int] = set()
    proposals, wanted = [], 0
    for item in data.get("translations") or []:
        if not isinstance(item, dict):
            continue
        spot = by_id.get(item.get("spot_id"))
        if spot is None or spot["id"] in seen:
            continue
        seen.add(spot["id"])
        for name in ("title", "one_liner"):
            if name == "one_liner" and not tamra_spots.summary_of(spot):
                continue   # 원문 요약이 없으면 번역할 것도 없음
            wanted += 1
            field = f"{name}.{lang}"
            try:
                after = admin_ai.clean_value(field, item.get(name))
            except admin_ai.BadChange:
                continue
            before = admin_ai.current_value(spot, field, translations)
            if after == before:
                continue
            proposals.append({"spot_id": spot["id"], "title": spot.get("title", ""), "field": field,
                              "before": before, "after": after, "reason": "번역"})
    return str(data.get("summary") or ""), proposals, max(wanted - len(proposals), 0)


def propose(repo, ask, lang: str, user_id: str) -> dict:
    translations = tamra_spots.load_translations(repo)
    spots = pending_spots(repo, lang, translations)[:MAX_SPOTS]
    if not spots:
        return {"summary": "번역할 여행지가 없습니다(모두 번역됨).", "checked": 0, "proposals": [], "dropped": 0}
    started = datetime.now(timezone.utc)
    used = gemini.empty_usage()
    try:
        text, used = ask(build_prompt(lang, spots))
        summary, proposals, dropped = parse_translations(text, lang, spots, translations)
    except gemini.GeminiError as error:
        used = error.usage
        raise AdminAIError() from None
    finally:
        admin_ai.record_usage(repo, user_id, used, started)
    return {"summary": summary, "checked": len(spots), "proposals": proposals, "dropped": dropped}
